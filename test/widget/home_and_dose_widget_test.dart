import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:timely_meditimely/core/theme/app_theme.dart';
import 'package:timely_meditimely/features/helper/domain/helper_models.dart';
import 'package:timely_meditimely/features/helper/presentation/helper_avatar.dart';
import 'package:timely_meditimely/features/helper/presentation/helper_speech_bubble.dart';

void main() {
  testWidgets('HelperAvatar exposes semantic label and responds to taps', (
    tester,
  ) async {
    var tapped = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: HelperAvatar(
            state: HelperAnimationState.celebrate,
            helperName: 'Nuru',
            reduceMotion: true,
            onTap: () => tapped = true,
          ),
        ),
      ),
    );

    expect(
      find.bySemanticsLabel('Nuru: Celebrating your completed dose'),
      findsOneWidget,
    );
    await tester.tap(find.byType(HelperAvatar));
    expect(tapped, isTrue);
  });

  testWidgets('HelperSpeechBubble renders full text immediately when reduceMotion is true', (
    tester,
  ) async {
    const message = 'Good morning, Amina. You matter.';
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: const Scaffold(
          body: HelperSpeechBubble(
            text: message,
            reduceMotion: true,
          ),
        ),
      ),
    );

    expect(find.text(message), findsOneWidget);
  });
}
