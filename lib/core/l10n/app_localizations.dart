import 'package:flutter/material.dart';

/// Bilingual localization dictionary supporting English (`en`) and Swahili (`sw`).
class AppLocalizations {
  AppLocalizations(this.locale);

  final Locale locale;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations) ??
        AppLocalizations(const Locale('en'));
  }

  bool get isSwahili => locale.languageCode == 'sw';

  String t(String key) {
    final map = isSwahili ? _sw : _en;
    return map[key] ?? _en[key] ?? key;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  static const Map<String, String> _en = {
    'appTitle': 'Timely Meditimely',
    'discreetTitle': 'Daily Routine',
    'navHome': 'Home',
    'navMedicines': 'Medicines',
    'navHealth': 'Health Log',
    'navAppointments': 'Visits',
    'navProfile': 'Profile',
    'welcomeTitle': 'Warm, calm care—right on time.',
    'welcomeSubtitle':
        'Your gentle companion for daily medicines, blood sugar checks, clinic visits, and encouragement.',
    'getStarted': 'Continue with Clerk',
    'offlineDemo': 'Continue Offline Preview',
    'onboardingTitle': 'Let’s personalize your companion',
    'nameLabel': 'Your first name',
    'ageLabel': 'Age',
    'languageLabel': 'Preferred language',
    'conditionLabel': 'Care focus',
    'helperNameLabel': 'Name your personal helper',
    'discreetModeLabel': 'Discreet privacy mode',
    'discreetModeHint':
        'Uses neutral text like "Time for your routine" and hides health terms on the lock screen.',
    'todayProgress': "Today's Rhythm",
    'todaysDoses': "Today's Doses",
    'nextBloodSugar': 'Next Blood Sugar Check',
    'nextClinicVisit': 'Next Clinic Visit',
    'dailyAffirmation': 'Daily Encouragement',
    'taken': 'Taken',
    'snooze': 'Snooze 10m',
    'skip': 'Skip',
    'addMedicine': 'Add Medicine',
    'logBloodSugar': 'Log Blood Sugar',
    'refillTracker': 'Refill Tracker',
    'refilledButton': 'Refilled',
    'daysLeft': 'days left',
    'pregnancyJourney': 'Pregnancy Journey',
    'clinicVisitDone': 'Clinic visit done',
    'caregivers': 'Trusted Caregivers',
    'medicalDisclaimerTitle': 'Supportive Wellness Tool',
    'medicalDisclaimerBody':
        'Timely Meditimely helps you follow the care plan from your clinician. It never diagnoses conditions or changes doses. For urgent symptoms, contact your clinic or emergency services immediately.',
    'unlockApp': 'Unlock Health Companion',
    'enterPin': 'Enter your 4-digit PIN',
    'useBiometric': 'Use Fingerprint / Face ID',
    'askHelper': 'Chat with your helper',
    'emptyDoses': 'All clear for today. Take a calm breath.',
  };

  static const Map<String, String> _sw = {
    'appTitle': 'Timely Meditimely',
    'discreetTitle': 'Ratiba ya Kila Siku',
    'navHome': 'Nyumbani',
    'navMedicines': 'Dawa',
    'navHealth': 'Afya',
    'navAppointments': 'Kliniki',
    'navProfile': 'Wasifu',
    'welcomeTitle': 'Huduma yenye utulivu—kwa wakati.',
    'welcomeSubtitle':
        'Msaidizi wako mpole wa kukumbusha dawa, kupima sukari, kliniki, na kukutia moyo kila siku.',
    'getStarted': 'Endelea na Clerk',
    'offlineDemo': 'Endelea Bila Mtandao',
    'onboardingTitle': 'Tubinafsishe msaidizi wako',
    'nameLabel': 'Jina lako la kwanza',
    'ageLabel': 'Umri',
    'languageLabel': 'Lugha unayopendelea',
    'conditionLabel': 'Lengo lako la huduma',
    'helperNameLabel': 'Mpe msaidizi wako jina',
    'discreetModeLabel': 'Hali ya faragha ya siri',
    'discreetModeHint':
        'Hutumia maneno ya kawaida kama "Ni wakati wa ratiba yako" na kuficha maelezo ya afya kwenye skrini iliyofungwa.',
    'todayProgress': 'Mwenendo wa Leo',
    'todaysDoses': 'Dozi za Leo',
    'nextBloodSugar': 'Kipimo Kijacho cha Sukari',
    'nextClinicVisit': 'Kliniki Ijayo',
    'dailyAffirmation': 'Ujumbe wa Moyo wa Leo',
    'taken': 'Nimetumia',
    'snooze': 'Ahirisha dk 10',
    'skip': 'Ruka',
    'addMedicine': 'Ongeza Dawa',
    'logBloodSugar': 'Rekodi Sukari',
    'refillTracker': 'Ufuatiliaji wa Dawa',
    'refilledButton': 'Nimeongeza Dawa',
    'daysLeft': 'siku zilizobaki',
    'pregnancyJourney': 'Safari ya Ujauzito',
    'clinicVisitDone': 'Nimehudhuria kliniki',
    'caregivers': 'Wasaidizi wa Karibu',
    'medicalDisclaimerTitle': 'Chombo cha Kusaidia Afya',
    'medicalDisclaimerBody':
        'Timely Meditimely inakusaidia kufuata mpango wa daktari wako. Haichunguzi magonjwa wala kubadilisha dozi. Ukijisikia vibaya sana, wasiliana na kliniki au huduma za dharura mara moja.',
    'unlockApp': 'Fungua Mwenza wa Afya',
    'enterPin': 'Weka PIN yako ya tarakimu 4',
    'useBiometric': 'Tumia Alama ya Kidole / Uso',
    'askHelper': 'Zungumza na msaidizi wako',
    'emptyDoses': 'Umekamilisha ratiba ya leo. Pumzika kwa amani.',
  };
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) =>
      locale.languageCode == 'en' || locale.languageCode == 'sw';

  @override
  Future<AppLocalizations> load(Locale locale) async =>
      AppLocalizations(locale);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}
