import 'package:drift/drift.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/app_config.dart';
import '../../../core/database/app_database.dart';
import '../../../core/network/api_client.dart';
import '../../../core/security/app_lock_service.dart';
import '../../../core/services/notification_service.dart';
import '../domain/user_profile.dart';

/// Manages local + Supabase profile persistence, Clerk safe metadata sync,
/// and complete "Delete my data" / account wipe.
class AuthRepository {
  AuthRepository({
    required AppDatabase db,
    required ApiClient apiClient,
    required AppLockService lockService,
    required NotificationService notificationService,
    FlutterSecureStorage? secureStorage,
    SupabaseClient? supabase,
  })  : _db = db,
        _apiClient = apiClient,
        _lockService = lockService,
        _notifications = notificationService,
        _storage = secureStorage ?? const FlutterSecureStorage(),
        _supabase = supabase;

  final AppDatabase _db;
  final ApiClient _apiClient;
  final AppLockService _lockService;
  final NotificationService _notifications;
  final FlutterSecureStorage _storage;
  final SupabaseClient? _supabase;

  static const _activeUserIdKey = 'meditimely_active_user_id';
  static const _demoModeKey = 'meditimely_demo_mode';

  Future<String?> getActiveUserId() => _storage.read(key: _activeUserIdKey);

  Future<void> setActiveUserId(String userId, {bool isDemo = false}) async {
    await _storage.write(key: _activeUserIdKey, value: userId);
    await _storage.write(key: _demoModeKey, value: isDemo.toString());
  }

  Future<bool> isDemoMode() async {
    return (await _storage.read(key: _demoModeKey)) == 'true';
  }

  Future<UserProfile?> loadProfile(String clerkUserId) async {
    final row = await (_db.select(_db.localProfiles)
          ..where((t) => t.clerkUserId.equals(clerkUserId)))
        .getSingleOrNull();
    if (row == null) return null;

    return UserProfile(
      clerkUserId: row.clerkUserId,
      displayName: row.displayName,
      age: row.age,
      language: row.language,
      condition: ConditionProfile.fromCode(row.conditionCode),
      helperName: row.helperName,
      discreetMode: row.discreetMode,
      caregiverConsented: row.caregiverConsented,
      clinicianReportConsented: row.clinicianReportConsented,
      reduceMotion: row.reduceMotion,
      highContrast: row.highContrast,
      soundMuted: row.soundMuted,
      sugarUnit: row.sugarUnit,
      sugarLowThreshold: row.sugarLowThreshold,
      sugarHighThreshold: row.sugarHighThreshold,
      affirmationTimeHhMm: row.affirmationTimeHhMm,
      quietHoursStart: row.quietHoursStart,
      quietHoursEnd: row.quietHoursEnd,
      dueDate: row.dueDate,
      onboardingCompleted: true,
    );
  }

  Stream<UserProfile?> watchProfile(String clerkUserId) {
    return (_db.select(_db.localProfiles)
          ..where((t) => t.clerkUserId.equals(clerkUserId)))
        .watchSingleOrNull()
        .map((row) {
      if (row == null) return null;
      return UserProfile(
        clerkUserId: row.clerkUserId,
        displayName: row.displayName,
        age: row.age,
        language: row.language,
        condition: ConditionProfile.fromCode(row.conditionCode),
        helperName: row.helperName,
        discreetMode: row.discreetMode,
        caregiverConsented: row.caregiverConsented,
        clinicianReportConsented: row.clinicianReportConsented,
        reduceMotion: row.reduceMotion,
        highContrast: row.highContrast,
        soundMuted: row.soundMuted,
        sugarUnit: row.sugarUnit,
        sugarLowThreshold: row.sugarLowThreshold,
        sugarHighThreshold: row.sugarHighThreshold,
        affirmationTimeHhMm: row.affirmationTimeHhMm,
        quietHoursStart: row.quietHoursStart,
        quietHoursEnd: row.quietHoursEnd,
        dueDate: row.dueDate,
        onboardingCompleted: true,
      );
    });
  }

  Future<void> saveProfile(UserProfile profile) async {
    await _db.into(_db.localProfiles).insertOnConflictUpdate(
          LocalProfilesCompanion(
            clerkUserId: Value(profile.clerkUserId),
            displayName: Value(profile.displayName),
            age: Value(profile.age),
            language: Value(profile.language),
            conditionCode: Value(profile.condition.code),
            helperName: Value(profile.helperName),
            discreetMode: Value(profile.discreetMode),
            caregiverConsented: Value(profile.caregiverConsented),
            clinicianReportConsented: Value(profile.clinicianReportConsented),
            reduceMotion: Value(profile.reduceMotion),
            highContrast: Value(profile.highContrast),
            soundMuted: Value(profile.soundMuted),
            sugarUnit: Value(profile.sugarUnit),
            sugarLowThreshold: Value(profile.sugarLowThreshold),
            sugarHighThreshold: Value(profile.sugarHighThreshold),
            affirmationTimeHhMm: Value(profile.affirmationTimeHhMm),
            quietHoursStart: Value(profile.quietHoursStart),
            quietHoursEnd: Value(profile.quietHoursEnd),
            dueDate: Value(profile.dueDate),
            updatedAt: Value(DateTime.now()),
          ),
        );

    if (AppConfig.isSupabaseConfigured && _supabase != null) {
      try {
        await _supabase.from('user_profiles').upsert({
          'clerk_user_id': profile.clerkUserId,
          'display_name': profile.displayName,
          'age': profile.age,
          'language': profile.language,
          // Never expose HIV/ART label in plaintext logs; store normalized code in RLS DB
          'condition_code': profile.condition.code,
          'helper_name': profile.helperName,
          'discreet_mode': profile.discreetMode,
          'caregiver_sharing_consented': profile.caregiverConsented,
          'clinician_report_consented': profile.clinicianReportConsented,
          'sugar_unit': profile.sugarUnit,
          'sugar_low_threshold': profile.sugarLowThreshold,
          'sugar_high_threshold': profile.sugarHighThreshold,
          'affirmation_time_hhmm': profile.affirmationTimeHhMm,
          'quiet_hours_start': profile.quietHoursStart,
          'quiet_hours_end': profile.quietHoursEnd,
          'due_date': profile.dueDate?.toIso8601String(),
        });
      } catch (_) {
        // Offline-first: local profile already persisted.
      }
    }
  }

  /// Wipes all local data, cancels scheduled alarms, clears PIN/biometrics,
  /// and triggers backend cleanup webhook when online.
  Future<void> deleteAllUserData(String clerkUserId) async {
    try {
      await _apiClient.postWebhook('/account-cleanup', {
        'clerk_user_id': clerkUserId,
        'reason': 'user_requested_delete_my_data',
      });
    } catch (_) {
      // Proceed with full local erasure even if offline.
    }

    if (AppConfig.isSupabaseConfigured && _supabase != null) {
      try {
        await _supabase
            .from('user_profiles')
            .delete()
            .eq('clerk_user_id', clerkUserId);
      } catch (_) {}
    }

    await _notifications.cancelAll();
    await _db.wipeUserData(clerkUserId);
    await _lockService.clearAll();
    await _storage.delete(key: _activeUserIdKey);
    await _storage.delete(key: _demoModeKey);
  }

  Future<void> signOutLocalOnly() async {
    await _notifications.cancelAll();
    await _storage.delete(key: _activeUserIdKey);
    await _storage.delete(key: _demoModeKey);
  }
}
