import '../constants/app_constants.dart';

enum RefillAlertLevel { none, sevenDays, threeDays, empty }

class RefillStatus {
  const RefillStatus({
    required this.pillsRemaining,
    required this.pillsPerDay,
    required this.daysRemaining,
    required this.estimatedEmptyDate,
    required this.alertLevel,
  });

  final int pillsRemaining;
  final double pillsPerDay;
  final int daysRemaining;
  final DateTime estimatedEmptyDate;
  final RefillAlertLevel alertLevel;

  String buildAlertMessage({
    required String medicationName,
    required String? facilityName,
    required bool discreetMode,
    required String language,
  }) {
    final isSw = language == 'sw';
    if (discreetMode) {
      return isSw
          ? 'Umebakiwa na siku $daysRemaining za ratiba yako. Ni wakati wa kupanga maandalizi.'
          : 'You have $daysRemaining days of your routine left. Time to plan ahead.';
    }

    final place = (facilityName != null && facilityName.trim().isNotEmpty)
        ? (isSw ? ' katika $facilityName' : ' at $facilityName')
        : '';

    if (alertLevel == RefillAlertLevel.empty) {
      return isSw
          ? 'Dawa yako ya $medicationName imekwisha. Tafadhali panga kuchukua nyingine$place.'
          : 'Your $medicationName supply has run out. Please arrange your refill$place.';
    }

    return isSw
        ? 'Umebakiwa na siku $daysRemaining za dawa ($medicationName). Ni wakati wa kupanga kujaza$place.'
        : 'You have $daysRemaining days of medication left ($medicationName). Time to plan your refill$place.';
  }
}

/// Pure, testable refill calculator for pill-tracked regimens (including HIV/ART).
class RefillCalculator {
  const RefillCalculator._();

  /// Computes daily pill consumption from scheduled times and days/week.
  static double computePillsPerDay({
    required int dosesPerScheduledDay,
    required int pillsPerDose,
    required int activeDaysPerWeek,
  }) {
    if (dosesPerScheduledDay <= 0 ||
        pillsPerDose <= 0 ||
        activeDaysPerWeek <= 0) {
      return 0;
    }
    return (dosesPerScheduledDay * pillsPerDose * activeDaysPerWeek) / 7.0;
  }

  /// Calculates remaining days and alert threshold (7d / 3d / 0d).
  static RefillStatus calculate({
    required int pillsRemaining,
    required double pillsPerDay,
    DateTime? now,
  }) {
    final today = now ?? DateTime.now();
    final safeRemaining = pillsRemaining < 0 ? 0 : pillsRemaining;

    if (safeRemaining == 0) {
      return RefillStatus(
        pillsRemaining: 0,
        pillsPerDay: pillsPerDay,
        daysRemaining: 0,
        estimatedEmptyDate: today,
        alertLevel: RefillAlertLevel.empty,
      );
    }

    if (pillsPerDay <= 0) {
      return RefillStatus(
        pillsRemaining: safeRemaining,
        pillsPerDay: 0,
        daysRemaining: 999,
        estimatedEmptyDate: today.add(const Duration(days: 999)),
        alertLevel: RefillAlertLevel.none,
      );
    }

    final days = (safeRemaining / pillsPerDay).floor();
    final RefillAlertLevel level;
    if (days <= 0) {
      level = RefillAlertLevel.empty;
    } else if (days <= AppConstants.refillUrgentDays) {
      level = RefillAlertLevel.threeDays;
    } else if (days <= AppConstants.refillWarnDays) {
      level = RefillAlertLevel.sevenDays;
    } else {
      level = RefillAlertLevel.none;
    }

    return RefillStatus(
      pillsRemaining: safeRemaining,
      pillsPerDay: pillsPerDay,
      daysRemaining: days,
      estimatedEmptyDate: today.add(Duration(days: days)),
      alertLevel: level,
    );
  }

  /// Decrements remaining pill count safely without going below zero.
  static int decrementOnTaken({
    required int currentPills,
    required int pillsPerDose,
  }) {
    final next = currentPills - (pillsPerDose < 1 ? 1 : pillsPerDose);
    return next < 0 ? 0 : next;
  }
}
