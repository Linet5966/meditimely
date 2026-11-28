import 'package:flutter_test/flutter_test.dart';
import 'package:timely_meditimely/features/auth/domain/user_profile.dart';
import 'package:timely_meditimely/features/helper/application/helper_controller.dart';
import 'package:timely_meditimely/features/helper/domain/helper_models.dart';

void main() {
  group('HelperStateMapper', () {
    test('maps doseTaken to celebrate and missed/snoozed to concerned', () {
      expect(
        HelperStateMapper.mapEvent(HelperAppEvent.doseTaken),
        HelperAnimationState.celebrate,
      );
      expect(
        HelperStateMapper.mapEvent(HelperAppEvent.doseMissed),
        HelperAnimationState.concerned,
      );
      expect(
        HelperStateMapper.mapEvent(HelperAppEvent.doseSnoozed),
        HelperAnimationState.concerned,
      );
    });

    test('maps appOpened during night hours to sleep state', () {
      expect(
        HelperStateMapper.mapEvent(
          HelperAppEvent.appOpened,
          now: DateTime(2026, 11, 26, 23, 0),
        ),
        HelperAnimationState.sleep,
      );
    });

    test('maps appOpened in pregnancy mode to pregnancy state during day', () {
      expect(
        HelperStateMapper.mapEvent(
          HelperAppEvent.appOpened,
          condition: ConditionProfile.pregnancy,
          now: DateTime(2026, 11, 26, 9, 0),
        ),
        HelperAnimationState.pregnancy,
      );
    });

    test('parses backend n8n animation cues safely', () {
      expect(
        HelperAnimationState.fromBackendCue('celebrate'),
        HelperAnimationState.celebrate,
      );
      expect(
        HelperAnimationState.fromBackendCue('unknown_value'),
        HelperAnimationState.idle,
      );
    });
  });
}
