/// Core safety thresholds, discreet mode strings, and notification IDs.
class AppConstants {
  const AppConstants._();

  // Notification channels
  static const String medChannelId = 'meditimely_med_reminders';
  static const String medChannelName = 'Medication Reminders';
  static const String sugarChannelId = 'meditimely_sugar_reminders';
  static const String sugarChannelName = 'Blood Sugar Check Reminders';
  static const String apptChannelId = 'meditimely_appointments';
  static const String apptChannelName = 'Clinic & Refill Reminders';
  static const String affirmationChannelId = 'meditimely_affirmations';
  static const String affirmationChannelName = 'Daily Affirmations';

  // Discreet mode safe strings (never expose condition or medication name)
  static const String discreetNotificationTitleEn = 'Daily Routine';
  static const String discreetNotificationBodyEn = 'Time for your routine.';
  static const String discreetNotificationTitleSw = 'Ratiba ya Kila Siku';
  static const String discreetNotificationBodySw =
      'Ni wakati wa ratiba yako.';

  // Default blood sugar thresholds in mmol/L (converted to mg/dL via * 18.0182)
  static const double severeLowMmol = 3.0; // ~54 mg/dL
  static const double lowMmol = 3.9; // ~70 mg/dL
  static const double highFastingMmol = 7.0; // ~126 mg/dL
  static const double highPostMealMmol = 10.0; // ~180 mg/dL
  static const double severeHighMmol = 13.9; // ~250 mg/dL

  static const double mmolToMgDlFactor = 18.0182;

  // Refill warning thresholds (days remaining)
  static const int refillUrgentDays = 3;
  static const int refillWarnDays = 7;

  // Snooze duration
  static const Duration defaultSnoozeDuration = Duration(minutes: 10);

  // Escalation window
  static const Duration missedDoseFollowUpDelay = Duration(minutes: 30);
  static const Duration caregiverEscalationDelay = Duration(minutes: 60);

  // Emergency numbers (East Africa & international guidance)
  static const String kenyaEmergencyNumber = '999 / 112';
  static const String kenyaRedCross = '1199';
}
