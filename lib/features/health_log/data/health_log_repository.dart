import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/database/app_database.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/services/sync_service.dart';
import '../domain/blood_sugar_reading.dart';

class HealthLogRepository {
  HealthLogRepository({
    required AppDatabase db,
    required SyncService syncService,
    required NotificationService notifications,
  })  : _db = db,
        _sync = syncService,
        _notifications = notifications;

  final AppDatabase _db;
  final SyncService _sync;
  final NotificationService _notifications;
  final _uuid = const Uuid();

  Stream<List<BloodSugarReading>> watchReadings(String clerkUserId) {
    return (_db.select(_db.localBloodSugarReadings)
          ..where((t) => t.clerkUserId.equals(clerkUserId))
          ..orderBy([(t) => OrderingTerm.desc(t.recordedAt)])
          ..limit(60))
        .watch()
        .map(
          (rows) => rows
              .map(
                (r) => BloodSugarReading(
                  id: r.id,
                  clerkUserId: r.clerkUserId,
                  valueMmol: r.valueMmol,
                  context: SugarContext.fromCode(r.context),
                  notes: r.notes,
                  recordedAt: r.recordedAt,
                ),
              )
              .toList(),
        );
  }

  Future<void> logReading({
    required String clerkUserId,
    required double valueMmol,
    required SugarContext context,
    String? notes,
  }) async {
    final id = _uuid.v4();
    final now = DateTime.now();

    await _db.into(_db.localBloodSugarReadings).insert(
          LocalBloodSugarReadingsCompanion(
            id: Value(id),
            clerkUserId: Value(clerkUserId),
            valueMmol: Value(valueMmol),
            context: Value(context.code),
            notes: Value(notes),
            recordedAt: Value(now),
          ),
        );

    await _sync.enqueue(
      clerkUserId: clerkUserId,
      entityTable: '/blood-sugar-review',
      entityId: id,
      operation: 'webhook',
      payload: {
        'id': id,
        'value_mmol': valueMmol,
        'context': context.code,
        'notes': notes,
        'recorded_at': now.toIso8601String(),
      },
    );
  }

  Future<void> scheduleSugarTestReminder({
    required SugarContext context,
    required DateTime when,
    required bool discreetMode,
    required String language,
  }) async {
    final isSw = language == 'sw';
    final title = discreetMode
        ? (isSw
            ? AppConstants.discreetNotificationTitleSw
            : AppConstants.discreetNotificationTitleEn)
        : (isSw ? 'Kumbusho la Kipimo' : 'Blood Sugar Check-in');

    final body = discreetMode
        ? (isSw
            ? AppConstants.discreetNotificationBodySw
            : AppConstants.discreetNotificationBodyEn)
        : (isSw
            ? 'Ni wakati wa kupima sukari (${context.label(language)}).'
            : 'Time for your ${context.label(language).toLowerCase()} blood sugar check.');

    await _notifications.scheduleOneOff(
      notificationId: context.index + 5000,
      channelId: AppConstants.sugarChannelId,
      channelName: AppConstants.sugarChannelName,
      title: title,
      body: body,
      when: when,
      discreetMode: discreetMode,
      payload: 'sugar:${context.code}',
    );
  }
}

final healthLogRepositoryProvider = Provider<HealthLogRepository>((ref) {
  return HealthLogRepository(
    db: ref.watch(appDatabaseProvider),
    syncService: ref.watch(syncServiceProvider),
    notifications: ref.watch(notificationServiceProvider),
  );
});

final bloodSugarStreamProvider =
    StreamProvider<List<BloodSugarReading>>((ref) {
  final userId = ref.watch(activeUserIdProvider);
  if (userId == null) return const Stream.empty();
  return ref.watch(healthLogRepositoryProvider).watchReadings(userId);
});
