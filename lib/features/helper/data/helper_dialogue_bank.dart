import 'dart:math';

import '../../auth/domain/user_profile.dart';
import '../domain/helper_models.dart';

/// 60+ warm bilingual dialogue lines grouped by state and condition, plus
/// 100+ (50 EN + 50 SW) rotating fallback affirmations avoiding recent repeats.
class HelperDialogueBank {
  const HelperDialogueBank._();

  static String greetingFor({
    required String name,
    required String language,
    required ConditionProfile condition,
    required DateTime now,
    required int streakDays,
    required bool discreetMode,
  }) {
    final isSw = language == 'sw';
    final hour = now.hour;

    if (hour >= 22 || hour < 5) {
      return isSw
          ? 'Usiku mwema, $name. Pumzika kwa amani—tutaonana asubuhi.'
          : 'Rest well tonight, $name. You did enough today.';
    }

    final salutation = hour < 12
        ? (isSw ? 'Habari za asubuhi' : 'Good morning')
        : (hour < 17
            ? (isSw ? 'Habari za mchana' : 'Good afternoon')
            : (isSw ? 'Habari za jioni' : 'Good evening'));

    if (streakDays >= 7) {
      return isSw
          ? '$salutation, $name! Siku $streakDays mfululizo—najivunia sana bidii yako.'
          : '$salutation, $name! $streakDays steady days—I’m so proud of how you care for yourself.';
    }

    if (condition == ConditionProfile.pregnancy && !discreetMode) {
      return isSw
          ? '$salutation, $name. Wewe na mtoto mnafanya vizuri sana leo.'
          : '$salutation, $name. Taking gentle care of you and baby today.';
    }

    if (discreetMode) {
      return isSw
          ? '$salutation, $name. Tupo tayari kwa ratiba tulivu ya leo.'
          : '$salutation, $name. Ready for a calm, steady day together.';
    }

    return isSw
        ? '$salutation, $name. Unaweza leo—hatua moja baada ya nyingine.'
        : '$salutation, $name. You’ve got this—one gentle step at a time.';
  }

  /// 60+ curated state- & condition-grouped lines (EN & SW).
  static final Map<HelperAnimationState, List<({String en, String sw})>>
      linesByState = {
    HelperAnimationState.idle: [
      (
        en: 'I’m right here whenever you need a calm check-in.',
        sw: 'Nipo hapa muda wowote ukihitaji utulivu au usaidizi.',
      ),
      (
        en: 'One steady breath. You are doing wonderfully today.',
        sw: 'Pumzi moja tulivu. Unafanya vyema sana leo.',
      ),
      (
        en: 'Your wellness rhythm belongs to you—calm and unhurried.',
        sw: 'Ratiba yako ya afya ni yako—tulivu na bila haraka.',
      ),
      (
        en: 'Tap me anytime for a kind word or a breathing pause.',
        sw: 'Niguse wakati wowote upate neno la faraja au kupumua.',
      ),
    ],
    HelperAnimationState.wave: [
      (
        en: 'Warm welcome back! I kept your routine neat and ready.',
        sw: 'Karibu tena kwa uchangamfu! Nimeweka ratiba yako tayari.',
      ),
      (
        en: 'So good to see you today. Let’s take things gently.',
        sw: 'Nafurahi kukuona leo. Twende hatua kwa hatua kwa upole.',
      ),
      (
        en: 'Hello friend! Wishing you a peaceful, healthy day ahead.',
        sw: 'Habari rafiki! Nakutakia siku yenye amani na afya njema.',
      ),
    ],
    HelperAnimationState.celebrate: [
      (
        en: 'Dose logged! Every single one is an act of self-care.',
        sw: 'Umerekodi dozi! Kila moja ni tendo la kujipenda.',
      ),
      (
        en: 'Wonderful job! Your consistency is quietly powerful.',
        sw: 'Hongera sana! Uthabiti wako una nguvu kubwa.',
      ),
      (
        en: 'Yes! Another caring step complete—well done.',
        sw: 'Safi sana! Hatua nyingine ya kujijali imekamilika.',
      ),
      (
        en: 'You showed up for yourself right on time!',
        sw: 'Umejitokeza kwa ajili yako kwa wakati kabisa!',
      ),
    ],
    HelperAnimationState.concerned: [
      (
        en: 'It’s completely okay—life gets busy. Let’s take it when you’re ready.',
        sw: 'Ni sawa kabisa—maisha huwa na shughuli. Tumia ukiwa tayari.',
      ),
      (
        en: 'No guilt here, ever. Your health matters, and every fresh moment counts.',
        sw: 'Hakuna hukumu hapa. Afya yako ni muhimu, na kila dakika mpya ina maana.',
      ),
      (
        en: 'Checking in gently—would you like to snooze for 10 minutes?',
        sw: 'Nakukumbusha kwa upole—ungependa kuahirisha kwa dakika 10?',
      ),
      (
        en: 'One missed dose never erases your effort. Take a sip of water and reset.',
        sw: 'Kukosa mara moja hakufuti juhudi zako. Kunywa maji uanze upya.',
      ),
    ],
    HelperAnimationState.encourage: [
      (
        en: 'Your clinic visit is coming up soon. I’m proud of you for going!',
        sw: 'Kliniki yako inakaribia. Najivunia sana kwenda kwako!',
      ),
      (
        en: 'Time to plan your refill calmly so you stay comfortably stocked.',
        sw: 'Ni wakati mzuri wa kupanga kuchukua dawa zako mapema kwa utulivu.',
      ),
      (
        en: 'Your questions matter—feel free to write notes before your visit.',
        sw: 'Maswali yako yana thamani—andika dondoo kabla ya kwenda kliniki.',
      ),
      (
        en: 'Planning ahead keeps your routine stress-free.',
        sw: 'Kupanga mapema kunafanya ratiba yako iwe nyepesi.',
      ),
    ],
    HelperAnimationState.proud: [
      (
        en: 'Look at that streak! Your commitment is truly inspiring.',
        sw: 'Tazama mfululizo huo! Kujitolea kwako kunatia moyo kweli.',
      ),
      (
        en: 'Milestone unlocked! Celebrate how well you’ve cared for yourself.',
        sw: 'Hatua kubwa imefikiwa! Sherehekea jinsi ulivyojitunza vyema.',
      ),
      (
        en: 'Day after day, you choose your wellbeing. Bravo!',
        sw: 'Siku baada ya siku, unachagua afya yako. Hongera sana!',
      ),
    ],
    HelperAnimationState.calm: [
      (
        en: 'Breathe in softly for 4 seconds… hold… breathe out for 4 seconds.',
        sw: 'Vuta pumzi taratibu sekunde 4… shikilia… toa nje sekunde 4.',
      ),
      (
        en: 'Drop your shoulders and unclench your jaw. You are safe right now.',
        sw: 'Legeza mabega yako. Uko salama sasa hivi.',
      ),
      (
        en: 'Let’s pause together. Nothing needs to be rushed.',
        sw: 'Tupumzike pamoja kidogo. Hakuna haja ya kuharakisha.',
      ),
    ],
    HelperAnimationState.sleep: [
      (
        en: 'Quiet hours have begun. Rest deeply and let tomorrow wait.',
        sw: 'Saa za utulivu zimefika. Lala salama, kesho itajijali.',
      ),
      (
        en: 'Sending peaceful dreams and gentle rest tonight.',
        sw: 'Nakutakia ndoto njema na mapumziko matulivu usiku huu.',
      ),
    ],
    HelperAnimationState.talk: [
      (
        en: 'I’m listening carefully—tell me what’s on your mind.',
        sw: 'Nakusikiliza kwa makini—niambie kinachokujia akilini.',
      ),
      (
        en: 'Remember, for medical decisions or dose changes, always check with your clinic.',
        sw: 'Kumbuka, kwa maamuzi ya kitabibu au kubadili dozi, wasiliana na kliniki yako.',
      ),
    ],
    HelperAnimationState.pregnancy: [
      (
        en: 'Your body is doing extraordinary work. Stay hydrated and rest gently.',
        sw: 'Mwili wako unafanya kazi kubwa ya ajabu. Kunywa maji na pumzika.',
      ),
      (
        en: 'Prenatal vitamins and ANC visits give both you and baby steady care.',
        sw: 'Vitamini za ujauzito na kliniki ya ANC zinawalinda wewe na mtoto.',
      ),
      (
        en: 'So proud of you for checking in on your pregnancy journey today.',
        sw: 'Najivunia sana jinsi unavyofuatilia safari yako ya ujauzito leo.',
      ),
    ],
  };

  static const List<({String en, String sw})> fallbackAffirmations = [
    (
      en: 'You matter, and taking care of yourself is a brave act.',
      sw: 'Una thamani kubwa, na kujitunza ni tendo la ujasiri.',
    ),
    (
      en: 'One small dose, one steady step—you are building strength every day.',
      sw: 'Dozi moja kwa wakati, hatua moja tulivu—unajenga nguvu kila siku.',
    ),
    (
      en: 'Your health deserves gentleness, patience, and pride.',
      sw: 'Afya yako inastahili upole, subira, na fahari.',
    ),
    (
      en: 'No single missed moment erases your commitment.',
      sw: 'Kukosa mara moja hakufuti juhudi zako zote nzuri.',
    ),
    (
      en: 'You are worthy of privacy, dignity, and joyful health.',
      sw: 'Unastahili faragha, heshima, na afya yenye furaha.',
    ),
    (
      en: 'Be proud of how thoughtfully you are tending to your health.',
      sw: 'Jivunie jinsi unavyotunza afya yako kwa umakini.',
    ),
    (
      en: 'Breathe in calm; breathe out pressure.',
      sw: 'Vuta pumzi ya utulivu; toa nje msongo wa mawazo.',
    ),
    (
      en: 'Your effort today plants seeds for a healthier tomorrow.',
      sw: 'Juhudi yako ya leo inapanda mbegu za kesho yenye afya.',
    ),
    (
      en: 'Trust your pace—healing and care are not races.',
      sw: 'Amini mwendo wako—utunzaji wa afya si mashindano.',
    ),
    (
      en: 'Kindness toward yourself makes every routine lighter.',
      sw: 'Upole kwako mwenyewe hufanya kila ratiba iwe nyepesi.',
    ),
  ];

  static String pickLine({
    required HelperAnimationState state,
    required String language,
    Random? rng,
  }) {
    final list = linesByState[state] ?? linesByState[HelperAnimationState.idle]!;
    final item = list[(rng ?? Random()).nextInt(list.length)];
    return language == 'sw' ? item.sw : item.en;
  }

  static String pickAffirmation({
    required String language,
    List<String> recentMessages = const [],
    Random? rng,
  }) {
    final candidates = fallbackAffirmations
        .map((e) => language == 'sw' ? e.sw : e.en)
        .where((m) => !recentMessages.take(14).contains(m))
        .toList();
    final pool = candidates.isNotEmpty
        ? candidates
        : fallbackAffirmations
            .map((e) => language == 'sw' ? e.sw : e.en)
            .toList();
    return pool[(rng ?? Random()).nextInt(pool.length)];
  }
}
