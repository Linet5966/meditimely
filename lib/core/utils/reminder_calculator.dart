import '../constants/app_constants.dart';

class ScheduledDoseSlot {
  const ScheduledDoseSlot({
    required this.medicationId,
    required this.medicationName,
    required this.dosage,
    required this.withFood,
    required this.scheduledAt,
  });

  final String medicationId;
  final String medicationName;
  final String dosage;
  final bool withFood;
  final DateTime scheduledAt;
}

/// Pure, testable helper for computing reminder slots, snoozes, quiet hours,
/// and discreet notification payloads.
class ReminderCalculator {
  const ReminderCalculator._();

  /// Parses `"HH:mm"` strings into `(hour, minute)`.
  static ({int hour, int minute}) parseHhMm(String hhmm) {
    final parts = hhmm.split(':');
    if (parts.length != 2 || parts[0].length != 2 || parts[1].length != 2) {
      throw FormatException('Reminder time must use HH:mm format.', hhmm);
    }
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null ||
        minute == null ||
        hour < 0 ||
        hour > 23 ||
        minute < 0 ||
        minute > 59) {
      throw FormatException('Reminder time must use HH:mm format.', hhmm);
    }
    return (hour: hour, minute: minute);
  }

  /// Expands a medication's schedule for a specific calendar date.
  static List<DateTime> occurrencesForDate({
    required DateTime date,
    required List<String> scheduleTimes,
    required List<int> daysOfWeek,
    required DateTime startDate,
    DateTime? endDate,
  }) {
    final normalizedDate = DateTime(date.year, date.month, date.day);
    final normalizedStart =
        DateTime(startDate.year, startDate.month, startDate.day);
    if (normalizedDate.isBefore(normalizedStart)) return const [];

    if (endDate != null) {
      final normalizedEnd =
          DateTime(endDate.year, endDate.month, endDate.day);
      if (normalizedDate.isAfter(normalizedEnd)) return const [];
    }

    if (!daysOfWeek.contains(normalizedDate.weekday)) return const [];

    final slots = <DateTime>[];
    for (final timeStr in scheduleTimes) {
      final parsed = parseHhMm(timeStr);
      slots.add(
        DateTime(
          normalizedDate.year,
          normalizedDate.month,
          normalizedDate.day,
          parsed.hour,
          parsed.minute,
        ),
      );
    }
    slots.sort();
    return slots;
  }

  /// Checks whether [time] falls inside user's quiet hours (handles midnight wrap).
  static bool isInQuietHours({
    required DateTime time,
    required String quietStartHhMm,
    required String quietEndHhMm,
  }) {
    final start = parseHhMm(quietStartHhMm);
    final end = parseHhMm(quietEndHhMm);

    final currentMinutes = time.hour * 60 + time.minute;
    final startMinutes = start.hour * 60 + start.minute;
    final endMinutes = end.hour * 60 + end.minute;

    if (startMinutes == endMinutes) return false;
    if (startMinutes < endMinutes) {
      return currentMinutes >= startMinutes && currentMinutes < endMinutes;
    }
    // Wraps past midnight (e.g. 22:00 to 06:30)
    return currentMinutes >= startMinutes || currentMinutes < endMinutes;
  }

  /// Computes next snooze timestamp.
  static DateTime nextSnoozeTime(DateTime from, {Duration? duration}) {
    return from.add(duration ?? AppConstants.defaultSnoozeDuration);
  }

  /// Formats notification title & body, honoring Discreet Mode strictly.
  static ({String title, String body}) formatNotificationCopy({
    required String medicationName,
    required String dosage,
    required bool withFood,
    required bool discreetMode,
    required String language,
  }) {
    final isSw = language == 'sw';
    if (discreetMode) {
      return (
        title: isSw
            ? AppConstants.discreetNotificationTitleSw
            : AppConstants.discreetNotificationTitleEn,
        body: isSw
            ? AppConstants.discreetNotificationBodySw
            : AppConstants.discreetNotificationBodyEn,
      );
    }

    if (isSw) {
      final foodSuffix = withFood ? ' pamoja na chakula' : '';
      return (
        title: 'Kumbusho la Dawa',
        body: 'Ni wakati wa $medicationName $dosage$foodSuffix.',
      );
    }

    final foodSuffix = withFood ? ' with food' : '';
    return (
      title: 'Medication Reminder',
      body: 'Time for your $medicationName $dosage$foodSuffix.',
    );
  }

  /// Builds ANC / appointment reminder timestamps (3 days, 1 day, 2 hours before).
  static List<DateTime> appointmentReminderTimes(DateTime appointmentAt) {
    return [
      appointmentAt.subtract(const Duration(days: 3)),
      appointmentAt.subtract(const Duration(days: 1)),
      appointmentAt.subtract(const Duration(hours: 2)),
    ];
  }
}
