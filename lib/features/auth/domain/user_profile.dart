import 'package:freezed_annotation/freezed_annotation.dart';

part 'user_profile.freezed.dart';
part 'user_profile.g.dart';

enum ConditionProfile {
  general('general', 'General Wellness', 'Afya ya Jumla'),
  diabetes('diabetes', 'Diabetes', 'Kisukari'),
  pregnancy('pregnancy', 'Pregnancy', 'Ujauzito'),
  hivArt('hiv_art', 'HIV / ART Care', 'Matibabu ya Kila Siku'),
  hypertension('hypertension', 'Hypertension', 'Shinikizo la Damu'),
  other('other', 'Other Care Plan', 'Mpango Mwingine');

  const ConditionProfile(this.code, this.labelEn, this.labelSw);

  final String code;
  final String labelEn;
  final String labelSw;

  String label(String lang) => lang == 'sw' ? labelSw : labelEn;

  static ConditionProfile fromCode(String code) {
    return ConditionProfile.values.firstWhere(
      (e) => e.code == code,
      orElse: () => ConditionProfile.general,
    );
  }
}

@freezed
abstract class UserProfile with _$UserProfile {
  const factory UserProfile({
    required String clerkUserId,
    required String displayName,
    @Default(28) int age,
    @Default('en') String language,
    @Default(ConditionProfile.general) ConditionProfile condition,
    @Default('Nuru') String helperName,
    @Default(false) bool discreetMode,
    @Default(false) bool caregiverConsented,
    @Default(false) bool clinicianReportConsented,
    @Default(false) bool reduceMotion,
    @Default(false) bool highContrast,
    @Default(false) bool soundMuted,
    @Default('mmol/L') String sugarUnit,
    @Default(3.9) double sugarLowThreshold,
    @Default(10.0) double sugarHighThreshold,
    @Default('08:00') String affirmationTimeHhMm,
    @Default('22:00') String quietHoursStart,
    @Default('06:30') String quietHoursEnd,
    DateTime? dueDate,
    @Default(false) bool onboardingCompleted,
  }) = _UserProfile;

  const UserProfile._();

  factory UserProfile.fromJson(Map<String, dynamic> json) =>
      _$UserProfileFromJson(json);

  /// Safe subset permitted inside Clerk `unsafeMetadata`.
  /// Never includes HIV status, due dates, or sensitive diagnoses.
  Map<String, dynamic> toClerkSafeMetadata() {
    return {
      'displayName': displayName,
      'language': language,
      'helperName': helperName,
      'discreetMode': discreetMode,
      'caregiverConsented': caregiverConsented,
      'onboardingCompleted': onboardingCompleted,
      // Only store coarse, non-sensitive focus if not hiv_art
      'profileFocus':
          condition == ConditionProfile.hivArt ? 'general' : condition.code,
    };
  }
}
