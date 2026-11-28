import 'package:freezed_annotation/freezed_annotation.dart';

part 'caregiver.freezed.dart';
part 'caregiver.g.dart';

@freezed
abstract class Caregiver with _$Caregiver {
  const factory Caregiver({
    required String id,
    required String clerkUserId,
    required String name,
    required String relationship,
    String? phone,
    String? email,
    @Default(true) bool consented,
    required DateTime createdAt,
  }) = _Caregiver;

  factory Caregiver.fromJson(Map<String, dynamic> json) =>
      _$CaregiverFromJson(json);
}
