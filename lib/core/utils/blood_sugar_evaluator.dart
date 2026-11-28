import '../constants/app_constants.dart';

enum BloodSugarLevel { severeLow, low, inRange, elevated, severeHigh }

class BloodSugarEvaluation {
  const BloodSugarEvaluation({
    required this.valueMmol,
    required this.level,
    required this.headline,
    required this.guidance,
    required this.requiresEmergencyAction,
  });

  final double valueMmol;
  final BloodSugarLevel level;
  final String headline;
  final String guidance;
  final bool requiresEmergencyAction;
}

/// Safe, non-diagnostic blood sugar threshold evaluator.
/// Never diagnoses or recommends medication dose changes.
class BloodSugarEvaluator {
  const BloodSugarEvaluator._();

  static double toMmol(double value, String unit) {
    if (unit == 'mg/dL') {
      return value / AppConstants.mmolToMgDlFactor;
    }
    return value;
  }

  static double fromMmol(double valueMmol, String unit) {
    if (unit == 'mg/dL') {
      return valueMmol * AppConstants.mmolToMgDlFactor;
    }
    return valueMmol;
  }

  static BloodSugarEvaluation evaluate({
    required double valueMmol,
    required String context, // fasting | before_meal | after_meal | bedtime | random
    required String language,
    double lowThresholdMmol = AppConstants.lowMmol,
    double highThresholdMmol = AppConstants.highPostMealMmol,
  }) {
    final isSw = language == 'sw';

    if (valueMmol < AppConstants.severeLowMmol) {
      return BloodSugarEvaluation(
        valueMmol: valueMmol,
        level: BloodSugarLevel.severeLow,
        headline: isSw ? 'Sukari iko chini sana' : 'Very low reading',
        guidance: isSw
            ? 'Chukua sukari ya haraka mara moja (kama juisi au kijiko cha asali) na utafute msaada wa kliniki au dharura.'
            : 'Take fast-acting sugar right away (such as fruit juice or glucose) and seek urgent medical help.',
        requiresEmergencyAction: true,
      );
    }

    if (valueMmol < lowThresholdMmol) {
      return BloodSugarEvaluation(
        valueMmol: valueMmol,
        level: BloodSugarLevel.low,
        headline: isSw ? 'Kipimo kinaonekana kuwa chini' : 'Reading looks low',
        guidance: isSw
            ? 'Pata chakula kidogo chenye sukari na upime tena baada ya dakika 15. Fikiria kuwasiliana na kliniki yako.'
            : 'Consider having a small fast-acting carbohydrate snack, recheck in 15 minutes, and contact your clinic if needed.',
        requiresEmergencyAction: false,
      );
    }

    if (valueMmol >= AppConstants.severeHighMmol) {
      return BloodSugarEvaluation(
        valueMmol: valueMmol,
        level: BloodSugarLevel.severeHigh,
        headline: isSw ? 'Sukari iko juu sana' : 'Very high reading',
        guidance: isSw
            ? 'Kunywa maji kwa wingi na uwasiliane na kliniki yako au huduma za dharura leo. Usibadilishe dozi bila ushauri wa daktari.'
            : 'Stay hydrated and contact your clinic or urgent care promptly. Do not change medication doses without clinician advice.',
        requiresEmergencyAction: true,
      );
    }

    final contextHigh = context == 'fasting' || context == 'before_meal'
        ? AppConstants.highFastingMmol
        : highThresholdMmol;

    if (valueMmol > contextHigh) {
      return BloodSugarEvaluation(
        valueMmol: valueMmol,
        level: BloodSugarLevel.elevated,
        headline: isSw ? 'Kipimo kinaonekana kuwa juu' : 'This looks high',
        guidance: isSw
            ? 'Fikiria kuwasiliana na kliniki yako kwa ushauri. Endelea na mpango wako kama ulivyoagizwa.'
            : 'Consider contacting your clinic for guidance. Continue your prescribed plan unless advised otherwise.',
        requiresEmergencyAction: false,
      );
    }

    return BloodSugarEvaluation(
      valueMmol: valueMmol,
      level: BloodSugarLevel.inRange,
      headline: isSw ? 'Kipimo kiko vizuri' : 'Within your target range',
      guidance: isSw
          ? 'Hongera kwa kuendelea kupima. Kila hatua ndogo inalinda afya yako.'
          : 'Great job checking in today. Steady tracking helps you and your clinician.',
      requiresEmergencyAction: false,
    );
  }
}
