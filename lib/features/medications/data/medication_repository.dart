import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/database/app_database.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/services/sync_service.dart';
import '../../../core/utils/refill_calculator.dart';
import '../../../core/utils/reminder_calculator.dart';
import '../domain/medication.dart';

class MedicationRepository {
  MedicationRepository({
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

  Stream<List<Medication>> watchMedications(String clerkUserId) {
    return (_db.select(_db.localMedications)
          ..where(
            (t) =>
                t.clerkUserId.equals(clerkUserId) & t.isActive.equals(true),
          )
          ..orderBy([(t) => OrderingTerm.asc(t.name)]))
        .watch()
        .map((rows) => rows.map(_mapMed).toList());
  }

  Stream<List<DoseLog>> watchDoseLogs(String clerkUserId, {int days = 14}) {
    final since = DateTime.now().subtract(Duration(days: days));
    return (_db.select(_db.localDoseLogs)
          ..where(
            (t) =>
                t.clerkUserId.equals(clerkUserId) &
                t.scheduledAt.isBiggerOrEqualValue(since),
          )
          ..orderBy([(t) => OrderingTerm.desc(t.actedAt)]))
        .watch()
        .map((rows) => rows.map(_mapLog).toList());
  }

  Future<void> saveMedication(
    Medication med, {
    required bool discreetMode,
    required String language,
  }) async {
    await _db.into(_db.localMedications).insertOnConflictUpdate(
          LocalMedicationsCompanion(
            id: Value(med.id),
            clerkUserId: Value(med.clerkUserId),
            name: Value(med.name),
            dosage: Value(med.dosage),
            form: Value(med.form.code),
            scheduleTimesJson: Value(jsonEncode(med.scheduleTimes)),
            daysOfWeekJson: Value(jsonEncode(med.daysOfWeek)),
            withFood: Value(med.withFood),
            startDate: Value(med.startDate),
            endDate: Value(med.endDate),
            photoPath: Value(med.photoPath),
            trackRefill: Value(med.trackRefill),
            pillsRemaining: Value(med.pillsRemaining),
            pillsPerDose: Value(med.pillsPerDose),
            supplyTotalPills: Value(med.supplyTotalPills),
            clinicOrPharmacy: Value(med.clinicOrPharmacy),
            nextPickupDate: Value(med.nextPickupDate),
            isActive: Value(med.isActive),
            updatedAt: Value(DateTime.now()),
          ),
        );

    await _scheduleLocalReminders(
      med,
      discreetMode: discreetMode,
      language: language,
    );

    await _sync.enqueue(
      clerkUserId: med.clerkUserId,
      entityTable: 'medications',
      entityId: med.id,
      operation: 'upsert',
      payload: {
        'id': med.id,
        'clerk_user_id': med.clerkUserId,
        'name': med.name,
        'dosage': med.dosage,
        'form': med.form.code,
        'schedule_times': med.scheduleTimes,
        'days_of_week': med.daysOfWeek,
        'with_food': med.withFood,
        'start_date': med.startDate.toIso8601String().split('T').first,
        'end_date': med.endDate?.toIso8601String().split('T').first,
        'track_refill': med.trackRefill,
        'pills_remaining': med.pillsRemaining,
        'pills_per_dose': med.pillsPerDose,
        'supply_total_pills': med.supplyTotalPills,
        'clinic_or_pharmacy': med.clinicOrPharmacy,
        'next_pickup_date':
            med.nextPickupDate?.toIso8601String().split('T').first,
        'is_active': med.isActive,
      },
    );
  }

  Future<void> _scheduleLocalReminders(
    Medication med, {
    required bool discreetMode,
    required String language,
  }) async {
    for (var i = 0; i < med.scheduleTimes.length; i++) {
      final parsed = ReminderCalculator.parseHhMm(med.scheduleTimes[i]);
      final notifId = (med.id.hashCode ^ i).abs() % 1000000;
      await _notifications.scheduleDailyMedicationReminder(
        notificationId: notifId,
        medicationId: med.id,
        medicationName: med.name,
        dosage: med.dosage,
        withFood: med.withFood,
        hour: parsed.hour,
        minute: parsed.minute,
        discreetMode: discreetMode,
        language: language,
      );
    }
  }

  /// Logs Taken / Snooze / Skip, auto-decrements pill count on Taken,
  /// schedules local snooze if needed, and notifies `/dose-action` webhook.
  Future<void> logDoseAction({
    required Medication medication,
    required DateTime scheduledAt,
    required DoseStatus status,
    required bool discreetMode,
    required String language,
    String? skipReason,
  }) async {
    final now = DateTime.now();
    final snoozeUntil = status == DoseStatus.snoozed
        ? ReminderCalculator.nextSnoozeTime(now)
        : null;

    final logId = _uuid.v4();
    await _db.into(_db.localDoseLogs).insert(
          LocalDoseLogsCompanion(
            id: Value(logId),
            clerkUserId: Value(medication.clerkUserId),
            medicationId: Value(medication.id),
            scheduledAt: Value(scheduledAt),
            actedAt: Value(now),
            status: Value(status.name),
            skipReason: Value(skipReason),
            snoozeUntil: Value(snoozeUntil),
          ),
        );

    if (status == DoseStatus.taken &&
        medication.trackRefill &&
        medication.pillsRemaining != null) {
      final nextPills = RefillCalculator.decrementOnTaken(
        currentPills: medication.pillsRemaining!,
        pillsPerDose: medication.pillsPerDose,
      );
      await (_db.update(_db.localMedications)
            ..where((t) => t.id.equals(medication.id)))
          .write(
        LocalMedicationsCompanion(
          pillsRemaining: Value(nextPills),
          updatedAt: Value(now),
        ),
      );
    }

    if (status == DoseStatus.snoozed && snoozeUntil != null) {
      final copy = ReminderCalculator.formatNotificationCopy(
        medicationName: medication.name,
        dosage: medication.dosage,
        withFood: medication.withFood,
        discreetMode: discreetMode,
        language: language,
      );
      await _notifications.scheduleOneOff(
        notificationId: logId.hashCode.abs() % 1000000,
        channelId: AppConstants.medChannelId,
        channelName: AppConstants.medChannelName,
        title: copy.title,
        body: copy.body,
        when: snoozeUntil,
        discreetMode: discreetMode,
        payload: 'dose:${medication.id}',
      );
    }

    await _sync.enqueue(
      clerkUserId: medication.clerkUserId,
      entityTable: '/dose-action',
      entityId: logId,
      operation: 'webhook',
      payload: {
        'id': logId,
        'medication_id': medication.id,
        'scheduled_at': scheduledAt.toIso8601String(),
        'acted_at': now.toIso8601String(),
        'action': status.name,
        'skip_reason': skipReason,
        'snooze_until': snoozeUntil?.toIso8601String(),
      },
    );
  }

  /// Manual pill count correction or "Refilled" reset.
  Future<void> updatePillCount({
    required Medication medication,
    required int newPillCount,
    bool isRefillReset = false,
    DateTime? nextPickupDate,
  }) async {
    await (_db.update(_db.localMedications)
          ..where((t) => t.id.equals(medication.id)))
        .write(
      LocalMedicationsCompanion(
        pillsRemaining: Value(newPillCount),
        supplyTotalPills: Value(
          isRefillReset ? newPillCount : medication.supplyTotalPills,
        ),
        nextPickupDate: Value(nextPickupDate ?? medication.nextPickupDate),
        updatedAt: Value(DateTime.now()),
      ),
    );

    if (isRefillReset) {
      await _sync.enqueue(
        clerkUserId: medication.clerkUserId,
        entityTable: '/refill-confirm',
        entityId: medication.id,
        operation: 'webhook',
        payload: {
          'medication_id': medication.id,
          'pills_remaining': newPillCount,
          'next_pickup_date': nextPickupDate?.toIso8601String(),
        },
      );
    }
  }

  Medication _mapMed(LocalMedication row) {
    return Medication(
      id: row.id,
      clerkUserId: row.clerkUserId,
      name: row.name,
      dosage: row.dosage,
      form: MedicationForm.fromCode(row.form),
      scheduleTimes:
          List<String>.from(jsonDecode(row.scheduleTimesJson) as List),
      daysOfWeek: List<int>.from(jsonDecode(row.daysOfWeekJson) as List),
      withFood: row.withFood,
      startDate: row.startDate,
      endDate: row.endDate,
      photoPath: row.photoPath,
      trackRefill: row.trackRefill,
      pillsRemaining: row.pillsRemaining,
      pillsPerDose: row.pillsPerDose,
      supplyTotalPills: row.supplyTotalPills,
      clinicOrPharmacy: row.clinicOrPharmacy,
      nextPickupDate: row.nextPickupDate,
      isActive: row.isActive,
    );
  }

  DoseLog _mapLog(LocalDoseLog row) {
    return DoseLog(
      id: row.id,
      clerkUserId: row.clerkUserId,
      medicationId: row.medicationId,
      scheduledAt: row.scheduledAt,
      actedAt: row.actedAt,
      status: DoseStatus.values.firstWhere(
        (s) => s.name == row.status,
        orElse: () => DoseStatus.taken,
      ),
      skipReason: row.skipReason,
      snoozeUntil: row.snoozeUntil,
    );
  }
}
