import 'package:flutter_test/flutter_test.dart';
import 'package:timely_meditimely/core/utils/blood_sugar_evaluator.dart';

void main() {
  group('BloodSugarEvaluator', () {
    test('flags severe low reading as emergency with non-diagnostic action', () {
      final eval = BloodSugarEvaluator.evaluate(
        valueMmol: 2.7,
        context: 'fasting',
        language: 'en',
      );
      expect(eval.level, BloodSugarLevel.severeLow);
      expect(eval.requiresEmergencyAction, isTrue);
      expect(eval.guidance, contains('fast-acting sugar'));
    });

    test('flags elevated reading without diagnosing', () {
      final eval = BloodSugarEvaluator.evaluate(
        valueMmol: 11.2,
        context: 'after_meal',
        language: 'en',
      );
      expect(eval.level, BloodSugarLevel.elevated);
      expect(eval.requiresEmergencyAction, isFalse);
      expect(eval.guidance, contains('contacting your clinic'));
    });

    test('converts mg/dL to mmol/L accurately', () {
      final mmol = BloodSugarEvaluator.toMmol(180.0, 'mg/dL');
      expect(mmol, closeTo(10.0, 0.05));
    });
  });
}
