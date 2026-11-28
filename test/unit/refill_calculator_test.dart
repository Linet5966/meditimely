import 'package:flutter_test/flutter_test.dart';
import 'package:timely_meditimely/core/utils/refill_calculator.dart';

void main() {
  group('RefillCalculator', () {
    test('computes daily pills accurately for daily regimen', () {
      final perDay = RefillCalculator.computePillsPerDay(
        dosesPerScheduledDay: 2,
        pillsPerDose: 1,
        activeDaysPerWeek: 7,
      );
      expect(perDay, 2.0);
    });

    test('triggers 7-day warning when supply reaches 7 days or less', () {
      final status = RefillCalculator.calculate(
        pillsRemaining: 5,
        pillsPerDay: 1.0,
        now: DateTime(2026, 11, 26),
      );
      expect(status.daysRemaining, 5);
      expect(status.alertLevel, RefillAlertLevel.sevenDays);
      expect(
        status.buildAlertMessage(
          medicationName: 'TLD',
          facilityName: 'Mbagathi Clinic',
          discreetMode: false,
          language: 'en',
        ),
        contains('5 days of medication left'),
      );
    });

    test('triggers 3-day urgent alert and honors discreet mode', () {
      final status = RefillCalculator.calculate(
        pillsRemaining: 3,
        pillsPerDay: 1.0,
      );
      expect(status.alertLevel, RefillAlertLevel.threeDays);
      final discreetCopy = status.buildAlertMessage(
        medicationName: 'ART Tablet',
        facilityName: 'Kenyatta Clinic',
        discreetMode: true,
        language: 'en',
      );
      expect(discreetCopy, isNot(contains('ART')));
      expect(discreetCopy, isNot(contains('medication')));
      expect(discreetCopy, contains('3 days of your routine left'));
    });

    test('triggers empty alert at 0 pills and never decrements below zero', () {
      expect(
          choco install dart-sdk
      RefillCalculator.decrementOnTaken(currentPills: 1, pillsPerDose: 2),
        0,
      );
      final status = RefillCalculator.calculate(
        pillsRemaining: 0,
        pillsPerDay: 1.0,
      );
      expect(status.daysRemaining, 0);
      expect(status.alertLevel, RefillAlertLevel.empty);
    });
  });
}
