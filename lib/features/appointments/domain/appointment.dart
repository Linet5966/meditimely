import 'package:freezed_annotation/freezed_annotation.dart';

part 'appointment.freezed.dart';
part 'appointment.g.dart';

enum AppointmentCategory {
  clinicVisit('clinic_visit', 'Clinic Visit', 'Ziara ya Kliniki'),
  ancVisit('anc_visit', 'ANC Visit', 'Kliniki ya Wajawazito'),
  labTest('lab_test', 'Lab Test', 'Vipimo vya Maabara'),
  refillPickup('refill_pickup', 'Refill Pickup', 'Kuchukua Dawa');

  const AppointmentCategory(this.code, this.labelEn, this.labelSw);
  final String code;
  final String labelEn;
  final String labelSw;

  String label(String lang) => lang == 'sw' ? labelSw : labelEn;

  static AppointmentCategory fromCode(String code) {
    return AppointmentCategory.values.firstWhere(
      (e) => e.code == code,
      orElse: () => AppointmentCategory.clinicVisit,
    );
  }
}

@freezed
abstract class Appointment with _$Appointment {
  const factory Appointment({
    required String id,
    required String clerkUserId,
    required String title,
    @Default(AppointmentCategory.clinicVisit) AppointmentCategory category,
    String? facilityName,
    required DateTime scheduledAt,
    String? notes,
    @Default(false) bool completed,
    DateTime? completedAt,
  }) = _Appointment;

  factory Appointment.fromJson(Map<String, dynamic> json) =>
      _$AppointmentFromJson(json);
}
