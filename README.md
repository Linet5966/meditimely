# Timely Meditimely

A warm, calm, offline-first medication adherence and wellness companion built with **Flutter**, **Material 3**, **Riverpod**, **go_router**, **Freezed**, **Drift**, **Clerk Auth**, **Supabase**, **Rive**, and **n8n**.

---

## Key Features
- **Clerk Authentication + Biometric/PIN App Lock**: Email/password, email code, phone SMS OTP, Google, and MFA via `clerk_flutter`, layered with a local biometric/4-digit PIN gate.
- **Personal AI Helper ("Nuru")**: Expressive Rive companion (`assets/animations/helper_nuru.riv` + vector fallback) with 10 emotional states, English & Swahili bilingual dialogue, typewriter speech bubble, confetti streaks, and AI chat sheet.
- **Medication Reminders & ART Refill Tracker**: Schedules with food flags, bottle photos, Taken / Snooze / Skip (with reason), pill auto-decrement, 7/3/0-day refill alerts, and `"Refilled"` reset.
- **Discreet Privacy Mode (Default ON for HIV/ART)**: Neutral notification wording (`"Time for your routine."`), optional `"Daily Routine"` app alias, and zero condition names in Clerk metadata or lock-screen notifications.
- **Blood Sugar Tracking**: Quick number pad (`mmol/L` & `mg/dL`), `fl_chart` trend chart, safe non-diagnostic thresholds, and emergency guidance.
- **Pregnancy Journey**: Gestational week & trimester tracker, weekly baby tips, ANC clinic visit reminders (3 days, 1 day, 2 hours before), and `"Clinic visit done"` check-in.
- **Appointments & Caregivers**: `table_calendar` view, export to device calendar (`add_2_calendar`), and revocable caregiver sharing.
- **Offline-First & Low Bandwidth**: Drift SQLite persistence with outbox syncing to Supabase (Clerk JWT RLS) and n8n webhooks.

---

## Setup Instructions

### 1. Flutter & Code Generation
```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs
```

### 2. Clerk Authentication Setup
1. Create a Clerk application and enable **Email**, **Phone SMS OTP**, **Google**, and optional **MFA**.
2. Copy your Publishable Key (`pk_test_...` or `pk_live_...`).
3. Configure Clerk as a **Third-Party Auth Provider** in Supabase so JWT `sub` claims populate `auth.jwt() ->> 'sub'`.

### 3. Supabase Database & RLS
Run [`supabase/migrations/001_initial_schema.sql`](supabase/migrations/001_initial_schema.sql) in the Supabase SQL Editor. This creates all 8 tables and enforces per-user Row-Level Security using `clerk_user_id = public.clerk_user_id()`.

### 4. Firebase Cloud Messaging (FCM)
> **Note:** Firebase is used **only** for FCM push notifications, never Firebase Auth.
1. Add `google-services.json` (`android/app/`) and `GoogleService-Info.plist` (`ios/Runner/`).
2. Create a Google OAuth2 / Service Account credential for n8n to call the FCM HTTP v1 API.

### 5. n8n Workflows
Import all 10 JSON files from [`n8n/workflows/`](n8n/workflows/) and follow [`n8n/README.md`](n8n/README.md) for environment variables, Clerk JWKS verification, and the test checklist.

### 6. Run the App
```bash
flutter run \
  --dart-define=CLERK_PUBLISHABLE_KEY=pk_test_... \
  --dart-define=SUPABASE_URL=https://your-project.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=eyJ... \
  --dart-define=N8N_BASE_URL=https://n8n.yourdomain.com/webhook
```
Webhook requests authenticate with the user's Clerk JWT. Do not embed n8n API,
Supabase service-role, Firebase service-account, or LLM secrets in the mobile
app or pass them through `--dart-define`.
*(Without `--dart-define` keys, the app offers an **Offline Preview** account on the welcome screen so you can inspect the full UI, helper, Drift database, and calculators immediately.)*

### 7. Run Unit & Widget Tests
```bash
flutter test
```
> **Device testing note:** Test exact alarms, boot persistence, and battery optimization prompts on a physical Android device—emulators often throttle `AlarmManager` exact alarms.
