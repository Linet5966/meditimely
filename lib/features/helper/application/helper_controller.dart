import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/domain/user_profile.dart';
import '../data/helper_dialogue_bank.dart';
import '../domain/helper_models.dart';

class HelperUiState {
  const HelperUiState({
    this.animationState = HelperAnimationState.wave,
    this.isTalking = false,
    this.moodIntensity = 70,
    this.currentMessage = '',
    this.celebrateBurstCount = 0,
  });

  final HelperAnimationState animationState;
  final bool isTalking;
  final int moodIntensity;
  final String currentMessage;
  final int celebrateBurstCount;

  HelperUiState copyWith({
    HelperAnimationState? animationState,
    bool? isTalking,
    int? moodIntensity,
    String? currentMessage,
    int? celebrateBurstCount,
  }) {
    return HelperUiState(
      animationState: animationState ?? this.animationState,
      isTalking: isTalking ?? this.isTalking,
      moodIntensity: moodIntensity ?? this.moodIntensity,
      currentMessage: currentMessage ?? this.currentMessage,
      celebrateBurstCount: celebrateBurstCount ?? this.celebrateBurstCount,
    );
  }
}

/// Pure event-to-state mapper (also unit tested directly).
class HelperStateMapper {
  const HelperStateMapper._();

  static HelperAnimationState mapEvent(
    HelperAppEvent event, {
    ConditionProfile condition = ConditionProfile.general,
    DateTime? now,
  }) {
    final hour = (now ?? DateTime.now()).hour;
    switch (event) {
      case HelperAppEvent.appOpened:
        if (hour >= 22 || hour < 5) return HelperAnimationState.sleep;
        if (condition == ConditionProfile.pregnancy) {
          return HelperAnimationState.pregnancy;
        }
        return HelperAnimationState.wave;
      case HelperAppEvent.doseTaken:
      case HelperAppEvent.allDosesCompletedToday:
        return HelperAnimationState.celebrate;
      case HelperAppEvent.doseSnoozed:
      case HelperAppEvent.doseSkipped:
      case HelperAppEvent.doseMissed:
        return HelperAnimationState.concerned;
      case HelperAppEvent.clinicReminder:
      case HelperAppEvent.refillReminder:
        return HelperAnimationState.encourage;
      case HelperAppEvent.streakMilestone:
        return HelperAnimationState.proud;
      case HelperAppEvent.breathingExercise:
        return HelperAnimationState.calm;
      case HelperAppEvent.nightQuietHours:
        return HelperAnimationState.sleep;
      case HelperAppEvent.pregnancyCheckIn:
        return HelperAnimationState.pregnancy;
      case HelperAppEvent.chatReplying:
        return HelperAnimationState.talk;
    }
  }
}

class HelperController extends StateNotifier<HelperUiState> {
  HelperController() : super(const HelperUiState());

  void reactToEvent(
    HelperAppEvent event, {
    required String language,
    ConditionProfile condition = ConditionProfile.general,
    String? customMessage,
  }) {
    final nextState = HelperStateMapper.mapEvent(event, condition: condition);
    final message = customMessage ??
        HelperDialogueBank.pickLine(state: nextState, language: language);

    final isCelebrate = nextState == HelperAnimationState.celebrate ||
        nextState == HelperAnimationState.proud;

    state = state.copyWith(
      animationState: nextState,
      isTalking: true,
      moodIntensity: isCelebrate ? 95 : 70,
      currentMessage: message,
      celebrateBurstCount: isCelebrate
          ? state.celebrateBurstCount + 1
          : state.celebrateBurstCount,
    );
  }

  void applyBackendCue(String? cue, {String? reply}) {
    final nextState = HelperAnimationState.fromBackendCue(cue);
    state = state.copyWith(
      animationState: nextState,
      isTalking: reply != null && reply.isNotEmpty,
      currentMessage: reply ?? state.currentMessage,
      celebrateBurstCount: nextState == HelperAnimationState.celebrate
          ? state.celebrateBurstCount + 1
          : state.celebrateBurstCount,
    );
  }

  void showRandomAffirmation({required String language}) {
    final aff = HelperDialogueBank.pickAffirmation(language: language);
    state = state.copyWith(
      animationState: HelperAnimationState.encourage,
      isTalking: true,
      moodIntensity: 85,
      currentMessage: aff,
    );
  }

  void finishTalking() {
    state = state.copyWith(isTalking: false);
  }
}

final helperControllerProvider =
    StateNotifierProvider<HelperController, HelperUiState>(
  (ref) => HelperController(),
);
