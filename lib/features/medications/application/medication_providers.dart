import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/app_providers.dart';
import '../../../core/utils/refill_calculator.dart';
import '../../../core/utils/reminder_calculator.dart';
import '../data/medication_repository.dart';
import '../domain/medication.dart';

final medicationRepositoryProvider = Provider<MedicationRepository>((ref) {
  return MedicationRepository(
    db: ref.watch(appDatabaseProvider),
    notifications: ref.watch(notificationServiceProvider),
    syncService: ref.watch(syncServiceProvider),
  );
});

final medicationsStreamProvider = StreamProvider<List<Medication>>((ref) {
  final userId = ref.watch(activeUserIdProvider);
  if (userId == null) return const Stream.empty();
  return ref.watch(medicationRepositoryProvider).watchMedications(userId);
});

final doseLogsStreamProvider = StreamProvider<List<DoseLog>>((ref) {
  final userId = ref.watch(activeUserIdProvider);
  if (userId == null) return const Stream.empty();
  return ref.watch(medicationRepositoryProvider).watchDoseLogs(userId);
});

class TodayDoseItem {
  const TodayDoseItem({
    required this.medication,
    required this.scheduledAt,
    this.log,
  });

  final Medication medication;
  final DateTime scheduledAt;
  final DoseLog? log;

  bool get isCompleted => log?.status == DoseStatus.taken;
}

/// Expands today's scheduled doses and pairs each slot with its latest DoseLog.
final todaysDosesProvider = Provider<List<TodayDoseItem>>((ref) {
  final meds = ref.watch(medicationsStreamProvider).valueOrNull ?? const [];
  final logs = ref.watch(doseLogsStreamProvider).valueOrNull ?? const [];
  final now = DateTime.now();

  final items = <TodayDoseItem>[];
  for (final med in meds) {
    final slots = ReminderCalculator.occurrencesForDate(
      date: now,
      scheduleTimes: med.scheduleTimes,
      daysOfWeek: med.daysOfWeek,
      startDate: med.startDate,
      endDate: med.endDate,
    );
    for (final slot in slots) {
      final match = logs.where((l) {
        return l.medicationId == med.id &&
            l.scheduledAt.year == slot.year &&
            l.scheduledAt.month == slot.month &&
            l.scheduledAt.day == slot.day &&
            l.scheduledAt.hour == slot.hour &&
            l.scheduledAt.minute == slot.minute;
      }).firstOrNull;
      items.add(TodayDoseItem(medication: med, scheduledAt: slot, log: match));
    }
  }
  items.sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
  return items;
});

/// Computes daily completion ratio (0.0 to 1.0) for the animated progress ring.
final dailyProgressProvider = Provider<double>((ref) {
  final items = ref.watch(todaysDosesProvider);
  if (items.isEmpty) return 0;
  final done = items.where((i) => i.isCompleted).length;
  return done / items.length;
});

/// Computes consecutive days with at least one Taken dose and no missed/skipped.
final adherenceStreakDaysProvider = Provider<int>((ref) {
  final logs = ref.watch(doseLogsStreamProvider).valueOrNull ?? const [];
  if (logs.isEmpty) return 0;

  var streak = 0;
  final today = DateTime.now();
  for (var d = 0; d < 30; d++) {
    final day = DateTime(today.year, today.month, today.day - d);
    final dayLogs = logs.where(
      (l) =>
          l.scheduledAt.year == day.year &&
          l.scheduledAt.month == day.month &&
          l.scheduledAt.day == day.day,
    );
    if (dayLogs.isEmpty) {
      if (d == 0) continue; // Today may still be in progress
      break;
    }
    final allTaken = dayLogs.every((l) => l.status == DoseStatus.taken);
    if (allTaken) {
      streak++;
    } else {
      break;
    }
  }
  return streak;
});

/// Computes refill warnings (7 days / 3 days / empty) for pill-tracked meds.
final refillAlertsProvider =
    Provider<List<({Medication med, RefillStatus status})>>((ref) {
  final meds = ref.watch(medicationsStreamProvider).valueOrNull ?? const [];
  final alerts = <({Medication med, RefillStatus status})>[];

  for (final med in meds) {
    if (!med.trackRefill || med.pillsRemaining == null) continue;
    final perDay = RefillCalculator.computePillsPerDay(
      dosesPerScheduledDay: med.scheduleTimes.length,
      pillsPerDose: med.pillsPerDose,
      activeDaysPerWeek: med.daysOfWeek.length,
    );
    final status = RefillCalculator.calculate(
      pillsRemaining: med.pillsRemaining!,
      pillsPerDay: perDay,
    );
    alerts.add((med: med, status: status));
  }
  return alerts;
});
