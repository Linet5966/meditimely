import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/database/app_database.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/services/sync_service.dart';
import '../../../core/utils/reminder_calculator.dart';
import '../domain/appointment.dart';

class AppointmentRepository {
  AppointmentRepository({
    required AppDatabase db,
    required NotificationService notifications,
    required SyncService syncService,
  })  : _db = db,
        _notifications = notifications,
        _sync = syncService;

  final AppDatabase _db;
  final NotificationService _notifications;
  final SyncService _sync;
  final _uuid = const Uuid();

  Stream<List<Appointment>> watchAppointments(String clerkUserId) {
    return (_db.select(_db.localAppointments)
          ..where((t) => t.clerkUserId.equals(clerkUserId))
          ..orderBy([(t) => OrderingTerm.asc(t.scheduledAt)]))
        .watch()
        .map(
          (rows) => rows
              .map(
                (r) => Appointment(
                  id: r.id,
                  clerkUserId: r.clerkUserId,
                  title: r.title,
                  category: AppointmentCategory.fromCode(r.category),
                  facilityName: r.facilityName,
                  scheduledAt: r.scheduledAt,
                  notes: r.notes,
                  completed: r.completed,
                  completedAt: r.completedAt,
                ),
              )
              .toList(),
        );
  }

  Future<void> saveAppointment(
    Appointment appt, {
    required bool discreetMode,
    required String language,
  }) async {
    await _db.into(_db.localAppointments).insertOnConflictUpdate(
          LocalAppointmentsCompanion(
            id: Value(appt.id),
            clerkUserId: Value(appt.clerkUserId),
            title: Value(appt.title),
            category: Value(appt.category.code),
            facilityName: Value(appt.facilityName),
            scheduledAt: Value(appt.scheduledAt),
            notes: Value(appt.notes),
            completed: Value(appt.completed),
            completedAt: Value(appt.completedAt),
          ),
        );

    final reminderTimes =
        ReminderCalculator.appointmentReminderTimes(appt.scheduledAt);
    final labels = ['in 3 days', 'tomorrow', 'in 2 hours'];
    for (var i = 0; i < reminderTimes.length; i++) {
      final isSw = language == 'sw';
      await _notifications.scheduleOneOff(
        notificationId: (appt.id.hashCode ^ i).abs() % 1000000,
        channelId: AppConstants.apptChannelId,
        channelName: AppConstants.apptChannelName,
        title: discreetMode
            ? AppConstants.discreetNotificationTitleEn
            : appt.title,
        body: discreetMode
            ? AppConstants.discreetNotificationBodyEn
            : (isSw
                ? 'Kumbusho la miadi yako (${appt.title}).'
                : 'Your ${appt.title} is ${labels[i]}. We’re cheering you on!'),
        when: reminderTimes[i],
        discreetMode: discreetMode,
        payload: 'appt:${appt.id}',
      );
    }

    await _sync.enqueue(
      clerkUserId: appt.clerkUserId,
      entityTable: 'appointments',
      entityId: appt.id,
      operation: 'upsert',
      payload: {
        'id': appt.id,
        'clerk_user_id': appt.clerkUserId,
        'title': appt.title,
        'category': appt.category.code,
        'facility_name': appt.facilityName,
        'scheduled_at': appt.scheduledAt.toIso8601String(),
        'notes': appt.notes,
        'completed': appt.completed,
        'completed_at': appt.completedAt?.toIso8601String(),
      },
    );
  }

  Future<void> markVisitDone(Appointment appt) async {
    final now = DateTime.now();
    await (_db.update(_db.localAppointments)
          ..where((t) => t.id.equals(appt.id)))
        .write(
      LocalAppointmentsCompanion(
        completed: const Value(true),
        completedAt: Value(now),
      ),
    );
  }

  Future<Appointment> createQuickVisit({
    required String clerkUserId,
    required String title,
    required AppointmentCategory category,
    required DateTime scheduledAt,
    String? facilityName,
    required bool discreetMode,
    required String language,
  }) async {
    final appt = Appointment(
      id: _uuid.v4(),
      clerkUserId: clerkUserId,
      title: title,
      category: category,
      facilityName: facilityName,
      scheduledAt: scheduledAt,
    );
    await saveAppointment(
      appt,
      discreetMode: discreetMode,
      language: language,
    );
    return appt;
  }
}

final appointmentRepositoryProvider = Provider<AppointmentRepository>((ref) {
  return AppointmentRepository(
    db: ref.watch(appDatabaseProvider),
    notifications: ref.watch(notificationServiceProvider),
    syncService: ref.watch(syncServiceProvider),
  );
});

final appointmentsStreamProvider = StreamProvider<List<Appointment>>((ref) {
  final userId = ref.watch(activeUserIdProvider);
  if (userId == null) return const Stream.empty();
  return ref.watch(appointmentRepositoryProvider).watchAppointments(userId);
});
