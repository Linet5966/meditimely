# Timely Meditimely — Architecture & Folder Structure

## Clean Architecture Overview

Timely Meditimely follows a feature-first Clean Architecture layered into **Presentation**, **Application/Domain**, and **Data** layers, with offline-first persistence via **Drift (SQLite)** and background sync to **Supabase** using **Clerk JWT** authentication and **n8n** workflow automation.

```text
timely_meditimely/
├── android/
│   └── app/src/main/AndroidManifest.xml      # Exact alarms, boot receiver, biometric, discreet aliases
├── ios/
│   └── Runner/Info.plist                     # FaceID, notifications, calendar, camera permissions
├── assets/
│   ├── animations/                           # helper_nuru.riv (spec provided) + confetti.json
│   ├── data/affirmations_en_sw.json          # 100+ offline fallback affirmations (EN & SW)
│   └── images/
├── docs/
│   ├── architecture.md                       # System architecture & folder structure
│   └── helper_rive_spec.md                   # Nuru Rive artboard, palette & state machine spec
├── n8n/
│   ├── README.md                             # Hosting, env vars, Clerk JWKS, FCM, test checklist
│   └── workflows/
│       ├── 01_reminder_scheduler.json
│       ├── 02_dose_action_handler.json
│       ├── 03_missed_dose_escalation.json
│       ├── 04_refill_monitor.json
│       ├── 05_pregnancy_journey.json
│       ├── 06_blood_sugar_review.json
│       ├── 07_affirmation_generator.json
│       ├── 08_helper_chat.json
│       ├── 09_weekly_report.json
│       └── 10_account_cleanup.json
├── supabase/
│   └── migrations/001_initial_schema.sql     # Tables + Clerk JWT RLS policies
├── lib/
│   ├── main.dart                             # App bootstrap (RiveNative, Timezone, Drift, Clerk)
│   ├── app.dart                              # ClerkAuth + MaterialApp.router + AppLockGate
│   ├── core/
│   │   ├── config/app_config.dart            # Env config (--dart-define)
│   │   ├── constants/app_constants.dart      # Clinical safety thresholds, discreet strings
│   │   ├── database/app_database.dart        # Drift offline-first tables & DAOs + sync outbox
│   │   ├── l10n/app_localizations.dart       # Bilingual EN / SW localization
│   │   ├── network/api_client.dart           # Dio client attaching Clerk Bearer JWT
│   │   ├── router/app_router.dart            # go_router routes + auth/onboarding/lock guards
│   │   ├── security/app_lock_service.dart    # Biometric + salted SHA-256 PIN lock
│   │   ├── services/
│   │   │   ├── notification_service.dart     # flutter_local_notifications + FCM + discreet mode
│   │   │   └── sync_service.dart             # Offline-first Supabase sync queue
│   │   ├── theme/app_theme.dart              # M3 calming palette, dark mode, high contrast
│   │   └── utils/
│   │       ├── blood_sugar_evaluator.dart    # Non-diagnostic threshold & emergency logic
│   │       ├── refill_calculator.dart        # Pill count, days remaining, 7/3/0 day alerts
│   │       └── reminder_calculator.dart      # Next dose window, snooze, quiet hours
│   └── features/
│       ├── auth/
│       │   ├── domain/user_profile.dart      # Freezed UserProfile & ConditionProfile
│       │   ├── data/auth_repository.dart     # Clerk session + metadata + account wipe
│       │   └── presentation/
│       │       ├── welcome_screen.dart
│       │       ├── clerk_sign_in_screen.dart
│       │       └── app_lock_screen.dart
│       ├── onboarding/
│       │   └── presentation/onboarding_screen.dart
│       ├── helper/
│       │   ├── domain/helper_models.dart     # HelperState, HelperCue, ChatMessage
│       │   ├── data/helper_dialogue_bank.dart# 60+ EN/SW dialogue lines + 100+ affirmations
│       │   ├── application/helper_controller.dart
│       │   └── presentation/
│       │       ├── helper_avatar.dart        # Rive + CustomPainter fallback + Hero
│       │       ├── helper_speech_bubble.dart # Typewriter bubble
│       │       └── helper_chat_sheet.dart    # Bottom sheet wired to n8n webhook
│       ├── home/
│       │   └── presentation/
│       │       ├── main_shell.dart           # NavigationBar shell (5 tabs)
│       │       └── home_screen.dart          # Progress ring, timeline, sugar, visit, affirmation
│       ├── medications/
│       │   ├── domain/medication.dart        # Freezed Medication & DoseLog
│       │   ├── data/medication_repository.dart
│       │   ├── application/medication_providers.dart
│       │   └── presentation/
│       │       ├── medicines_screen.dart     # SearchAnchor, SegmentedButton, ART refill card
│       │       ├── add_medication_sheet.dart # Add/edit medicine + photo + schedule
│       │       └── dose_action_dialog.dart   # Taken / Snooze / Skip with helper reaction
│       ├── health_log/
│       │   ├── domain/blood_sugar_reading.dart
│       │   ├── data/health_log_repository.dart
│       │   └── presentation/
│       │       ├── health_log_screen.dart    # fl_chart trends + number pad + sugar alerts
│       │       └── emergency_guidance_sheet.dart
│       ├── pregnancy/
│       │   ├── domain/pregnancy_profile.dart
│       │   └── presentation/pregnancy_card.dart # Gestational week, baby tip, ANC check-in
│       ├── appointments/
│       │   ├── domain/appointment.dart       # Freezed Appointment + RefillTracker
│       │   ├── data/appointment_repository.dart
│       │   └── presentation/appointments_screen.dart # table_calendar + add_2_calendar
│       ├── caregivers/
│       │   ├── domain/caregiver.dart
│       │   └── presentation/caregivers_screen.dart
│       └── profile/
│           └── presentation/
│               ├── profile_screen.dart       # Settings, discreet mode, accessibility, export
│               └── privacy_consent_screen.dart
└── test/
    ├── unit/
    │   ├── refill_calculator_test.dart
    │   ├── reminder_scheduler_test.dart
    │   ├── helper_state_mapper_test.dart
    │   └── blood_sugar_evaluator_test.dart
    └── widget/
        └── home_and_dose_widget_test.dart
```

## Security & Privacy Boundaries

1. **Clerk Identity vs Health Data Separation**:
   - Clerk `unsafeMetadata` stores only non-sensitive UX preferences (`displayName`, `language`, `helperName`, `onboardingComplete`, `discreetMode`).
   - Sensitive clinical context (HIV/ART mode flag, pregnancy due date, blood sugar logs, medications, dose logs, caregiver contacts) stays in the local Drift SQLite database and RLS-protected Supabase tables keyed by `clerk_user_id` (`auth.jwt() ->> 'sub'`).
2. **Discreet Mode (Default ON for HIV/ART)**:
   - Notifications omit medication names and condition terms (`"Time for your routine."`).
   - Lock screen hides health previews.
   - Optional neutral launcher alias (`Daily Routine`).
3. **Offline-First Sync**:
   - All writes go to Drift immediately and enqueue an idempotent mutation in `sync_outbox`.
   - `SyncService` flushes batched changes over `Dio` / `Supabase` when connectivity returns, preserving low-bandwidth reliability across East Africa.
