import 'package:flutter_test/flutter_test.dart';
import 'package:timely_meditimely/core/utils/reminder_calculator.dart';

void main() {
  group('ReminderCalculator', () {
    test('rejects malformed or out-of-range reminder times', () {
      for (final value in ['8:05', '24:00', '08:60', 'noon', '']) {
        expect(
          () => ReminderCalculator.parseHhMm(value),
          throwsFormatException,
          reason: value,
        );
      }
    });

    test('expands daily schedule slots in chronological order', () {
      final slots = ReminderCalculator.occurrencesForDate(
        date: DateTime(2026, 11, 26), // Thursday (weekday 4)
        scheduleTimes: ['20:00', '08:00'],
        daysOfWeek: [1, 2, 3, 4, 5, 6, 7],
        startDate: DateTime(2026, 11, 1),
      );
      expect(slots.length, 2);
      expect(slots.first.hour, 8);
      expect(slots.last.hour, 20);
    });

    test('respects endDate and daysOfWeek filter', () {
      final slots = ReminderCalculator.occurrencesForDate(
        date: DateTime(2026, 11, 26), // Thursday = 4
        scheduleTimes: ['08:00'],
        daysOfWeek: [1, 3, 5],
        startDate: DateTime(2026, 11, 1),
      );
      expect(slots, isEmpty);
    });

    test('detects midnight-wrapping quiet hours accurately', () {
      expect(
        ReminderCalculator.isInQuietHours(
          time: DateTime(2026, 11, 26, 23, 15),
          quietStartHhMm: '22:00',
          quietEndHhMm: '06:30',
        ),
        isTrue,
      );
      expect(
        ReminderCalculator.isInQuietHours(
          time: DateTime(2026, 11, 26, 8, 0),
          quietStartHhMm: '22:00',
          quietEndHhMm: '06:30',
        ),
        isFalse,
      );
    });

    test('formats standard and discreet notification copy in EN and SW', () {
      final normal = ReminderCalculator.formatNotificationCopy(
        medicationName: 'Metformin',
        dosage: '500mg',
        withFood: true,
        discreetMode: false,
        language: 'en',
      );
      expect(normal.body, 'Time for your Metformin 500mg with food.');

      final discreetSw = ReminderCalculator.formatNotificationCopy(
        medicationName: 'Tenofovir',
        dosage: '300mg',
        withFood: false,
        discreetMode: true,
        language: 'sw',
      );
      expect(discreetSw.body, 'Ni wakati wa ratiba yako.');
      expect(discreetSw.body, isNot(contains('Tenofovir')));
    });

    test('computes 3d, 1d, and 2h appointment reminders', () {
      final appt = DateTime(2026, 12, 10, 10, 0);
      final reminders = ReminderCalculator.appointmentReminderTimes(appt);
      expect(reminders, [
        DateTime(2026, 12, 7, 10, 0),
        DateTime(2026, 12, 9, 10, 0),
        DateTime(2026, 12, 10, 8, 0),
      ]);
    });
  });
}
