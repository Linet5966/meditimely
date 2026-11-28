import 'dart:convert';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:drift/drift.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../config/app_config.dart';
import '../database/app_database.dart';
import '../network/api_client.dart';

/// Offline-first synchronization queue connecting Drift local SQLite with
/// Supabase (RLS protected via Clerk JWT) and n8n webhooks.
class SyncService {
  SyncService({
    required AppDatabase database,
    required ApiClient apiClient,
    SupabaseClient? supabase,
  })  : _db = database,
        _apiClient = apiClient,
        _supabase = supabase;

  final AppDatabase _db;
  final ApiClient _apiClient;
  final SupabaseClient? _supabase;
  final _uuid = const Uuid();

  Future<void> enqueue({
    required String clerkUserId,
    required String entityTable,
    required String entityId,
    required String operation,
    required Map<String, dynamic> payload,
  }) async {
    await _db.into(_db.syncOutbox).insert(
          SyncOutboxCompanion.insert(
            id: _uuid.v4(),
            clerkUserId: clerkUserId,
            entityTable: entityTable,
            entityId: entityId,
            operation: operation,
            payloadJson: jsonEncode(payload),
          ),
        );
    await flushOutbox(clerkUserId);
  }

  /// Flushes pending local mutations when connectivity is available.
  /// Designed for intermittent connectivity & low-bandwidth environments.
  Future<int> flushOutbox(String clerkUserId) async {
    final connectivity = await Connectivity().checkConnectivity();
    if (connectivity.contains(ConnectivityResult.none)) {
      return 0;
    }

    final pending = await (_db.select(_db.syncOutbox)
          ..where((t) => t.clerkUserId.equals(clerkUserId))
          ..orderBy([(t) => OrderingTerm.asc(t.createdAt)])
          ..limit(25))
        .get();

    var syncedCount = 0;
    for (final item in pending) {
      try {
        final payload = jsonDecode(item.payloadJson) as Map<String, dynamic>;
        if (item.operation == 'webhook') {
          await _apiClient.postWebhook(item.entityTable, payload);
        } else if (AppConfig.isSupabaseConfigured && _supabase != null) {
          if (item.operation == 'upsert') {
            await _supabase.from(item.entityTable).upsert(payload);
          } else if (item.operation == 'delete') {
            await _supabase
                .from(item.entityTable)
                .delete()
                .eq('id', item.entityId);
          }
        }
        await (_db.delete(_db.syncOutbox)
              ..where((t) => t.id.equals(item.id)))
            .go();
        syncedCount++;
      } catch (_) {
        await (_db.update(_db.syncOutbox)..where((t) => t.id.equals(item.id)))
            .write(
          SyncOutboxCompanion(retryCount: Value(item.retryCount + 1)),
        );
      }
    }
    return syncedCount;
  }
}
