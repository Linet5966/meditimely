import 'package:freezed_annotation/freezed_annotation.dart';

part 'helper_models.freezed.dart';
part 'helper_models.g.dart';

/// Ten expressive states matching the Rive State Machine numeric input (`state`).
enum HelperAnimationState {
  idle(0, 'idle', 'Calm and resting with you'),
  wave(1, 'wave', 'Waving hello warmly'),
  celebrate(2, 'celebrate', 'Celebrating your completed dose'),
  concerned(3, 'concerned', 'Offering gentle support after a missed dose'),
  encourage(4, 'encourage', 'Encouraging you for your clinic visit or refill'),
  proud(5, 'proud', 'Proud of your adherence streak'),
  calm(6, 'calm', 'Guiding a calm breathing pause'),
  sleep(7, 'sleep', 'Resting quietly for the night'),
  talk(8, 'talk', 'Speaking with you'),
  pregnancy(9, 'pregnancy', 'Glowing warmly for your pregnancy journey');

  const HelperAnimationState(
    this.riveIndex,
    this.cueKey,
    this.semanticDescription,
  );

  final int riveIndex;
  final String cueKey;
  final String semanticDescription;

  static HelperAnimationState fromBackendCue(String? cue) {
    switch (cue?.toLowerCase().trim()) {
      case 'wave':
        return HelperAnimationState.wave;
      case 'celebrate':
        return HelperAnimationState.celebrate;
      case 'concerned':
        return HelperAnimationState.concerned;
      case 'encourage':
        return HelperAnimationState.encourage;
      case 'proud':
        return HelperAnimationState.proud;
      case 'calm':
        return HelperAnimationState.calm;
      case 'sleep':
        return HelperAnimationState.sleep;
      case 'talk':
        return HelperAnimationState.talk;
      case 'pregnancy':
        return HelperAnimationState.pregnancy;
      default:
        return HelperAnimationState.idle;
    }
  }
}

enum HelperAppEvent {
  appOpened,
  doseTaken,
  allDosesCompletedToday,
  doseSnoozed,
  doseSkipped,
  doseMissed,
  clinicReminder,
  refillReminder,
  streakMilestone,
  breathingExercise,
  nightQuietHours,
  pregnancyCheckIn,
  chatReplying,
}

@freezed
abstract class HelperChatMessage with _$HelperChatMessage {
  const factory HelperChatMessage({
    required String id,
    required bool isUser,
    required String text,
    required DateTime timestamp,
    @Default(HelperAnimationState.idle) HelperAnimationState stateCue,
  }) = _HelperChatMessage;

  factory HelperChatMessage.fromJson(Map<String, dynamic> json) =>
      _$HelperChatMessageFromJson(json);
}
