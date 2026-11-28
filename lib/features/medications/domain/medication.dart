import 'package:freezed_annotation/freezed_annotation.dart';

part 'medication.freezed.dart';
part 'medication.g.dart';

enum MedicationForm {
  pill('pill', 'Pill / Tablet', 'Kidonge'),
  syrup('syrup', 'Syrup / Liquid', 'Dawa ya Maji'),
  injection('injection', 'Injection', 'Sindano');

  const MedicationForm(this.code, this.labelEn, this.labelSw);
  final String code;
  final String labelEn;
  final String labelSw;

  String label(String lang) => lang == 'sw' ? labelSw : labelEn;

  static MedicationForm fromCode(String code) {
    return MedicationForm.values.firstWhere(
      (e) => e.code == code,
      orElse: () => MedicationForm.pill,
    );
  }
}

enum DoseStatus { taken, snoozed, skipped, missed }

@freezed
abstract class Medication with _$Medication {
  const factory Medication({
    required String id,
    required String clerkUserId,
    required String name,
    required String dosage,
    @Default(MedicationForm.pill) MedicationForm form,
    @Default(['08:00']) List<String> scheduleTimes,
    @Default([1, 2, 3, 4, 5, 6, 7]) List<int> daysOfWeek,
    @Default(false) bool withFood,
    required DateTime startDate,
    DateTime? endDate,
    String? photoPath,
    @Default(false) bool trackRefill,
    int? pillsRemaining,
    @Default(1) int pillsPerDose,
    int? supplyTotalPills,
    String? clinicOrPharmacy,
    DateTime? nextPickupDate,
    @Default(true) bool isActive,
  }) = _Medication;

  factory Medication.fromJson(Map<String, dynamic> json) =>
      _$MedicationFromJson(json);
}

@freezed
abstract class DoseLog with _$DoseLog {
  const factory DoseLog({
    required String id,
    required String clerkUserId,
    required String medicationId,
    required DateTime scheduledAt,
    required DateTime actedAt,
    required DoseStatus status,
    String? skipReason,
    DateTime? snoozeUntil,
  }) = _DoseLog;

  factory DoseLog.fromJson(Map<String, dynamic> json) =>
      _$DoseLogFromJson(json);
}
