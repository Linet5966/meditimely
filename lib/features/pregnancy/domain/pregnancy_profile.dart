import 'package:freezed_annotation/freezed_annotation.dart';

part 'pregnancy_profile.freezed.dart';
part 'pregnancy_profile.g.dart';

@freezed
abstract class PregnancySnapshot with _$PregnancySnapshot {
  const factory PregnancySnapshot({
    required DateTime dueDate,
    required int gestationalWeek,
    required int trimester,
    required int daysUntilDue,
    required String weeklyTipEn,
    required String weeklyTipSw,
  }) = _PregnancySnapshot;

  const PregnancySnapshot._();

  factory PregnancySnapshot.fromJson(Map<String, dynamic> json) =>
      _$PregnancySnapshotFromJson(json);

  String tip(String lang) => lang == 'sw' ? weeklyTipSw : weeklyTipEn;

  /// Computes gestational week (1–42) from estimated due date (280 days total).
  static PregnancySnapshot fromDueDate(DateTime dueDate, {DateTime? now}) {
    final today = now ?? DateTime.now();
    final daysRemaining =
        dueDate.difference(DateTime(today.year, today.month, today.day)).inDays;
    final daysElapsed = (280 - daysRemaining).clamp(0, 294);
    final week = ((daysElapsed / 7).floor() + 1).clamp(1, 42);
    final trimester = week <= 13 ? 1 : (week <= 27 ? 2 : 3);
    final tipPair = _weeklyTipFor(week);

    return PregnancySnapshot(
      dueDate: dueDate,
      gestationalWeek: week,
      trimester: trimester,
      daysUntilDue: daysRemaining < 0 ? 0 : daysRemaining,
      weeklyTipEn: tipPair.en,
      weeklyTipSw: tipPair.sw,
    );
  }

  static ({String en, String sw}) _weeklyTipFor(int week) {
    if (week <= 12) {
      return (
        en: 'Week $week: Baby’s tiny heart and major organs are forming. Rest when you can and keep taking your folic acid.',
        sw: 'Wiki ya $week: Moyo mdogo wa mtoto na viungo muhimu vinaanza kuumbika. Pumzika unapoweza na uendelee na folic acid.',
      );
    }
    if (week <= 20) {
      return (
        en: 'Week $week: Baby is growing fast and starting gentle movements. Stay hydrated and keep up with your iron tablets.',
        sw: 'Wiki ya $week: Mtoto anakua haraka na anaanza kusogea taratibu. Kunywa maji ya kutosha na tumia vidonge vyako vya chuma.',
      );
    }
    if (week <= 28) {
      return (
        en: 'Week $week: Baby can now hear familiar voices—speaking or humming softly is wonderful bonding!',
        sw: 'Wiki ya $week: Mtoto sasa anaweza kusikia sauti za karibu—kuzungumza au kuimba kwa upole ni faraja nzuri!',
      );
    }
    if (week <= 36) {
      return (
        en: 'Week $week: Baby is practicing breathing and gaining healthy weight. Keep your ANC visit notes handy.',
        sw: 'Wiki ya $week: Mtoto anajizoeza kupumua na kuongeza uzito mzuri. Weka karibu kadi yako ya kliniki ya ANC.',
      );
    }
    return (
      en: 'Week $week: You are in the home stretch! Pack your clinic bag, rest gently, and celebrate how far you’ve come.',
      sw: 'Wiki ya $week: Umefika hatua za mwisho! Andaa begi lako la kliniki, pumzika vyema, na jivunie safari yako.',
    );
  }
}
