import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../features/auth/data/auth_repository.dart';
import '../../features/auth/domain/user_profile.dart';
import '../config/app_config.dart';
import '../database/app_database.dart';
import '../network/api_client.dart';
import '../security/app_lock_service.dart';
import '../services/notification_service.dart';
import '../services/sync_service.dart';

/// Singleton Drift database provider.
final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

/// Holds the active Clerk JWT getter registered from the ClerkAuth context.
final clerkJwtGetterProvider =
    StateProvider<Future<String?> Function()>((ref) => () async => null);

/// Active Clerk user ID (`user_...` or `demo_local_user`).
final activeUserIdProvider = StateProvider<String?>((ref) => null);

/// Whether the biometric/PIN lock gate has been unlocked this session.
final appUnlockedProvider = StateProvider<bool>((ref) => false);

final apiClientProvider = Provider<ApiClient>((ref) {
  return ApiClient(
    tokenProvider: () => ref.read(clerkJwtGetterProvider)(),
  );
});

final appLockServiceProvider = Provider<AppLockService>((ref) {
  return AppLockService();
});

final notificationServiceProvider = Provider<NotificationService>((ref) {
  return NotificationService();
});

final supabaseClientProvider = Provider<SupabaseClient?>((ref) {
  if (!AppConfig.isSupabaseConfigured) return null;
  try {
    return Supabase.instance.client;
  } catch (_) {
    return null;
  }
});

final syncServiceProvider = Provider<SyncService>((ref) {
  return SyncService(
    database: ref.watch(appDatabaseProvider),
    apiClient: ref.watch(apiClientProvider),
    supabase: ref.watch(supabaseClientProvider),
  );
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(
    db: ref.watch(appDatabaseProvider),
    apiClient: ref.watch(apiClientProvider),
    lockService: ref.watch(appLockServiceProvider),
    notificationService: ref.watch(notificationServiceProvider),
    supabase: ref.watch(supabaseClientProvider),
  );
});

/// Reactive stream of the current user's local profile.
final userProfileProvider = StreamProvider<UserProfile?>((ref) {
  final userId = ref.watch(activeUserIdProvider);
  if (userId == null) return const Stream.empty();
  return ref.watch(authRepositoryProvider).watchProfile(userId);
});

/// Derived locale, theme mode, and accessibility settings.
final localeProvider = Provider<Locale>((ref) {
  final profile = ref.watch(userProfileProvider).valueOrNull;
  return Locale(profile?.language ?? 'en');
});

final themeModeProvider = StateProvider<ThemeMode>((ref) => ThemeMode.system);
