-- Timely Meditimely — Supabase PostgreSQL Schema with Clerk Third-Party Auth RLS
-- Configure Clerk as a Third-Party Auth provider in Supabase Dashboard so
-- `auth.jwt() ->> 'sub'` resolves to the authenticated Clerk User ID (e.g. user_2abc...).

create extension if not exists "pgcrypto";

-- Helper function extracting Clerk user ID from verified JWT
create or replace function public.clerk_user_id()
returns text
language sql
stable
as $$
  select nullif(auth.jwt() ->> 'sub', '');
$$;

-- 1. User Profiles (Sensitive fields stored here, NOT in Clerk metadata)
create table if not exists public.user_profiles (
  clerk_user_id text primary key,
  display_name text not null,
  age int check (age >= 1 and age <= 125),
  language text not null default 'en' check (language in ('en', 'sw')),
  condition_code text not null default 'general' check (
    condition_code in ('general', 'diabetes', 'pregnancy', 'hiv_art', 'hypertension', 'other')
  ),
  helper_name text not null default 'Nuru',
  discreet_mode boolean not null default false,
  caregiver_sharing_consented boolean not null default false,
  clinician_report_consented boolean not null default false,
  affirmation_time_hhmm text not null default '08:00',
  quiet_hours_start text not null default '22:00',
  quiet_hours_end text not null default '06:30',
  timezone text not null default 'Africa/Nairobi',
  fcm_token text,
  email text,
  due_date timestamptz,
  sugar_unit text not null default 'mmol/L' check (sugar_unit in ('mmol/L', 'mg/dL')),
  sugar_low_threshold double precision not null default 3.9,
  sugar_high_threshold double precision not null default 10.0,
  updated_at timestamptz not null default now(),
  created_at timestamptz not null default now()
);

-- 2. Medications & ART Refill Metadata
create table if not exists public.medications (
  id uuid primary key default gen_random_uuid(),
  clerk_user_id text not null references public.user_profiles(clerk_user_id) on delete cascade,
  name text not null,
  dosage text not null,
  form text not null default 'pill' check (form in ('pill', 'syrup', 'injection')),
  schedule_times jsonb not null default '["08:00"]'::jsonb,
  days_of_week jsonb not null default '[1,2,3,4,5,6,7]'::jsonb,
  with_food boolean not null default false,
  start_date date not null default current_date,
  end_date date,
  photo_url text,
  track_refill boolean not null default false,
  pills_remaining int,
  pills_per_dose int not null default 1,
  supply_total_pills int,
  clinic_or_pharmacy text,
  next_pickup_date date,
  refill_alert_7d_sent boolean not null default false,
  refill_alert_3d_sent boolean not null default false,
  refill_alert_0d_sent boolean not null default false,
  is_active boolean not null default true,
  updated_at timestamptz not null default now(),
  created_at timestamptz not null default now()
);

-- 3. Dose Logs (Taken / Snooze / Skip)
create table if not exists public.dose_logs (
  id uuid primary key default gen_random_uuid(),
  clerk_user_id text not null references public.user_profiles(clerk_user_id) on delete cascade,
  medication_id uuid not null references public.medications(id) on delete cascade,
  scheduled_at timestamptz not null,
  acted_at timestamptz not null default now(),
  status text not null check (status in ('taken', 'snoozed', 'skipped', 'missed')),
  skip_reason text,
  snooze_until timestamptz,
  reminder_sent_at timestamptz,
  escalation_step int not null default 0,
  idempotency_key text unique,
  created_at timestamptz not null default now()
);

-- 4. Blood Sugar Readings
create table if not exists public.blood_sugar_readings (
  id uuid primary key default gen_random_uuid(),
  clerk_user_id text not null references public.user_profiles(clerk_user_id) on delete cascade,
  value_mmol double precision not null,
  context text not null check (context in ('fasting', 'before_meal', 'after_meal', 'bedtime', 'random')),
  notes text,
  recorded_at timestamptz not null default now()
);

-- 5. Appointments & Lab Tests
create table if not exists public.appointments (
  id uuid primary key default gen_random_uuid(),
  clerk_user_id text not null references public.user_profiles(clerk_user_id) on delete cascade,
  title text not null,
  category text not null check (category in ('clinic_visit', 'anc_visit', 'lab_test', 'refill_pickup')),
  facility_name text,
  scheduled_at timestamptz not null,
  notes text,
  completed boolean not null default false,
  completed_at timestamptz,
  reminder_3d_sent boolean not null default false,
  reminder_1d_sent boolean not null default false,
  reminder_2h_sent boolean not null default false,
  followup_sent boolean not null default false,
  updated_at timestamptz not null default now(),
  created_at timestamptz not null default now()
);

-- 6. Caregivers (Explicit consent & revocable)
create table if not exists public.caregivers (
  id uuid primary key default gen_random_uuid(),
  clerk_user_id text not null references public.user_profiles(clerk_user_id) on delete cascade,
  name text not null,
  relationship text not null,
  phone text,
  email text,
  consented boolean not null default true,
  revoked_at timestamptz,
  created_at timestamptz not null default now()
);

-- 7. Affirmation History (Avoid repeating last 14 messages)
create table if not exists public.affirmation_history (
  id uuid primary key default gen_random_uuid(),
  clerk_user_id text not null references public.user_profiles(clerk_user_id) on delete cascade,
  message_text text not null,
  language text not null default 'en',
  delivered_at timestamptz not null default now()
);

-- 8. Notification Idempotency & Audit Log (never stores plain diagnosis)
create table if not exists public.notification_dispatch_log (
  id uuid primary key default gen_random_uuid(),
  clerk_user_id text not null references public.user_profiles(clerk_user_id) on delete cascade,
  dispatch_key text not null unique,
  channel text not null check (channel in ('fcm', 'email', 'caregiver_sms')),
  sent_at timestamptz not null default now()
);

-- Indexes for scheduler performance
create index if not exists idx_meds_user_active on public.medications(clerk_user_id, is_active);
create index if not exists idx_dose_logs_user_sched on public.dose_logs(clerk_user_id, scheduled_at desc);
create index if not exists idx_sugar_user_time on public.blood_sugar_readings(clerk_user_id, recorded_at desc);
create index if not exists idx_appt_user_time on public.appointments(clerk_user_id, scheduled_at);

-- Enable Row Level Security on EVERY table
alter table public.user_profiles enable row level security;
alter table public.medications enable row level security;
alter table public.dose_logs enable row level security;
alter table public.blood_sugar_readings enable row level security;
alter table public.appointments enable row level security;
alter table public.caregivers enable row level security;
alter table public.affirmation_history enable row level security;
alter table public.notification_dispatch_log enable row level security;

-- Per-user RLS policies using Clerk JWT sub claim
create policy "Users manage own profile"
  on public.user_profiles for all
  using (clerk_user_id = public.clerk_user_id())
  with check (clerk_user_id = public.clerk_user_id());

create policy "Users manage own medications"
  on public.medications for all
  using (clerk_user_id = public.clerk_user_id())
  with check (clerk_user_id = public.clerk_user_id());

create policy "Users manage own dose logs"
  on public.dose_logs for all
  using (clerk_user_id = public.clerk_user_id())
  with check (clerk_user_id = public.clerk_user_id());

create policy "Users manage own blood sugar readings"
  on public.blood_sugar_readings for all
  using (clerk_user_id = public.clerk_user_id())
  with check (clerk_user_id = public.clerk_user_id());

create policy "Users manage own appointments"
  on public.appointments for all
  using (clerk_user_id = public.clerk_user_id())
  with check (clerk_user_id = public.clerk_user_id());

create policy "Users manage own caregivers"
  on public.caregivers for all
  using (clerk_user_id = public.clerk_user_id())
  with check (clerk_user_id = public.clerk_user_id());

create policy "Users read own affirmations"
  on public.affirmation_history for all
  using (clerk_user_id = public.clerk_user_id())
  with check (clerk_user_id = public.clerk_user_id());

create policy "Users read own dispatch logs"
  on public.notification_dispatch_log for select
  using (clerk_user_id = public.clerk_user_id());
