import 'package:freezed_annotation/freezed_annotation.dart';

part 'blood_sugar_reading.freezed.dart';
part 'blood_sugar_reading.g.dart';

enum SugarContext {
  fasting('fasting', 'Fasting', 'Kabla ya Kula (Asubuhi)'),
  beforeMeal('before_meal', 'Before Meal', 'Kabla ya Chakula'),
  afterMeal('after_meal', 'After Meal', 'Baada ya Chakula'),
  bedtime('bedtime', 'Bedtime', 'Wakati wa Kulala'),
  random('random', 'Anytime', 'Wakati Wowote');

  const SugarContext(this.code, this.labelEn, this.labelSw);
  final String code;
  final String labelEn;
  final String labelSw;

  String label(String lang) => lang == 'sw' ? labelSw : labelEn;

  static SugarContext fromCode(String code) {
    return SugarContext.values.firstWhere(
      (e) => e.code == code,
      orElse: () => SugarContext.fasting,
    );
  }
}

@freezed
abstract class BloodSugarReading with _$BloodSugarReading {
  const factory BloodSugarReading({
    required String id,
    required String clerkUserId,
    required double valueMmol,
    @Default(SugarContext.fasting) SugarContext context,
    String? notes,
    required DateTime recordedAt,
  }) = _BloodSugarReading;

  factory BloodSugarReading.fromJson(Map<String, dynamic> json) =>
      _$BloodSugarReadingFromJson(json);
}
