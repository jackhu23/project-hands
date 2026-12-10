-- Demo data for the OT web app (fictional; spec: docs/design/specs/sprint-ot-web,
-- README section 5 and 03-data-and-api.md section 8). Running it again resets
-- the demo to the same data. Run it in one transaction after the migrations:
--   psql -v ON_ERROR_STOP=1 --single-transaction -f supabase/seed.sql
-- `supabase db reset` runs it too. The demo's "today" is Tue 2026-12-08 and its
-- clock is America/Chicago (Urbana), so every date below is fixed.
--
-- Auth users: the OT's sign-in is created here (auth.users + auth.identities, with
-- the password hashed by pgcrypto). The Patients get none: the tablet's Auth user
-- is made by the pairing Edge Function, so patients.auth_user_id stays null.

-- Reset: remove the three demo Patients and everything under them. Saved Plan
-- versions refuse deletes, so those two triggers are off for the delete.
alter table public.plan_items disable trigger plan_items_never_change;
alter table public.plan_versions disable trigger plan_versions_never_change;

delete from public.touch_samples where action_id in (
  select a.id from public.actions a
  join public.trials t on t.id = a.trial_id
  join public.exercise_runs r on r.id = t.exercise_run_id
  join public.sessions s on s.id = r.session_id
  where s.patient_id in ('P-001', 'P-002', 'P-003'));
delete from public.actions where trial_id in (
  select t.id from public.trials t
  join public.exercise_runs r on r.id = t.exercise_run_id
  join public.sessions s on s.id = r.session_id
  where s.patient_id in ('P-001', 'P-002', 'P-003'));
delete from public.trials where exercise_run_id in (
  select r.id from public.exercise_runs r
  join public.sessions s on s.id = r.session_id
  where s.patient_id in ('P-001', 'P-002', 'P-003'));
delete from public.pauses where exercise_run_id in (
  select r.id from public.exercise_runs r
  join public.sessions s on s.id = r.session_id
  where s.patient_id in ('P-001', 'P-002', 'P-003'));
delete from public.exercise_runs where session_id in (
  select id from public.sessions where patient_id in ('P-001', 'P-002', 'P-003'));
delete from public.sessions where patient_id in ('P-001', 'P-002', 'P-003');
delete from public.plan_items where plan_version_id in (
  select id from public.plan_versions where patient_id in ('P-001', 'P-002', 'P-003'));
delete from public.plan_versions where patient_id in ('P-001', 'P-002', 'P-003');
delete from public.ot_notes where patient_id in ('P-001', 'P-002', 'P-003');
delete from public.next_appointments where patient_id in ('P-001', 'P-002', 'P-003');
delete from public.patient_profiles where patient_id in ('P-001', 'P-002', 'P-003');
delete from public.setup_pins where patient_id in ('P-001', 'P-002', 'P-003');
delete from public.patients where id in ('P-001', 'P-002', 'P-003');

alter table public.plan_items enable trigger plan_items_never_change;
alter table public.plan_versions enable trigger plan_versions_never_change;

-- The clinic and the OT.
insert into public.clinics (id, name)
values ('00000000-0000-4000-8000-0000000000c1', 'Demo Hand Therapy Clinic, Urbana')
on conflict (id) do update set name = excluded.name;

-- Writes only the columns of `tbl` that exist: the Auth tables differ between the
-- hosted GoTrue version and the bare image CI uses. Upserts on id.
create or replace function pg_temp.put(table_name text, vals jsonb) returns void
language plpgsql as $$
declare
  cols text;
  sets text;
  tbl regclass := to_regclass(table_name);
begin
  if tbl is null then return; end if;
  select string_agg(quote_ident(attname), ', '),
         string_agg(format('%1$I = excluded.%1$I', attname), ', ')
           filter (where attname <> 'id')
  into cols, sets
  from pg_attribute
  where attrelid = tbl and attnum > 0 and not attisdropped
    and attgenerated = '' and vals ? attname;
  execute format(
    'insert into %1$s (%2$s) select %2$s from jsonb_populate_record(null::%1$s, $1)
     on conflict (id) do update set %3$s', tbl, cols, sets) using vals;
end;
$$;

select pg_temp.put('auth.users', jsonb_build_object(
  'instance_id', '00000000-0000-0000-0000-000000000000',
  'id', '00000000-0000-4000-8000-0000000000a1',
  'aud', 'authenticated', 'role', 'authenticated',
  'email', 'dana.whitfield@example.com',
  'encrypted_password', extensions.crypt('demo-password-2026', extensions.gen_salt('bf')),
  'email_confirmed_at', now(),
  'raw_app_meta_data', '{"provider": "email", "providers": ["email"]}'::jsonb,
  'raw_user_meta_data', '{}'::jsonb,
  'created_at', now(), 'updated_at', now(),
  -- GoTrue fails to sign in a user whose token columns are null.
  'confirmation_token', '', 'recovery_token', '', 'email_change', '',
  'email_change_token_new', ''
));

select pg_temp.put('auth.identities', jsonb_build_object(
  'id', '00000000-0000-4000-8000-0000000000a2',
  'provider_id', '00000000-0000-4000-8000-0000000000a1',
  'user_id', '00000000-0000-4000-8000-0000000000a1',
  'identity_data', jsonb_build_object(
    'sub', '00000000-0000-4000-8000-0000000000a1',
    'email', 'dana.whitfield@example.com', 'email_verified', true),
  'provider', 'email',
  'last_sign_in_at', now(), 'created_at', now(), 'updated_at', now()
));

insert into public.ots
  (id, auth_user_id, clinic_id, full_name, credentials, phone, email)
values (
  '00000000-0000-4000-8000-0000000000d1',
  '00000000-0000-4000-8000-0000000000a1',
  '00000000-0000-4000-8000-0000000000c1',
  'Dana Whitfield', 'OTR/L', '(217) 555-0142', 'dana.whitfield@example.com'
)
on conflict (id) do update set
  clinic_id = excluded.clinic_id, full_name = excluded.full_name,
  credentials = excluded.credentials, phone = excluded.phone,
  email = excluded.email;

-- The Patients, with fixed IDs. Initials only, no photos.
insert into public.patients (id, ot_id, created_at) values
  ('P-001', '00000000-0000-4000-8000-0000000000d1', '2026-10-02 09:00 America/Chicago'),
  ('P-002', '00000000-0000-4000-8000-0000000000d1', '2026-11-18 09:00 America/Chicago'),
  ('P-003', '00000000-0000-4000-8000-0000000000d1', '2026-09-09 09:00 America/Chicago');

-- Later Patients must not reuse these IDs.
select setval(
  'public.patient_number', greatest(3, (select last_value from public.patient_number)));

insert into public.patient_profiles
  (patient_id, full_name, first_name, birthday, start_date)
values
  ('P-001', 'Evelyn Hart', 'Evelyn', '1952-03-14', '2026-10-02'),
  ('P-002', 'Marcus Bell', 'Marcus', '1961-07-30', '2026-11-18'),
  ('P-003', 'Rosa Delgado', 'Rosa', '1948-01-05', '2026-09-09');

-- Fixed demo PINs, printed for the demo.
insert into public.setup_pins (patient_id, pin) values
  ('P-001', '482913'), ('P-002', '507316'), ('P-003', '639240');

do $$
begin
  raise notice 'Demo setup PINs: P-001 Evelyn Hart 482913, P-002 Marcus Bell 507316, P-003 Rosa Delgado 639240';
  raise notice 'Demo OT sign-in: dana.whitfield@example.com / demo-password-2026';
end;
$$;

-- Plans. Evelyn's takes effect on Nov 26, the first seeded day; Rosa's on Nov 30.
insert into public.plan_versions (id, patient_id, weekdays, effective_from) values
  ('00000000-0000-4000-8000-0000000000e1', 'P-001', '{1,2,3,4,5,6,7}',
   '2026-11-26 00:00 America/Chicago'),
  ('00000000-0000-4000-8000-0000000000e3', 'P-003', '{1,3,5}',
   '2026-11-30 00:00 America/Chicago');
insert into public.plan_items
  (plan_version_id, id, position, exercise, difficulty_level, trials, runs)
values
  ('00000000-0000-4000-8000-0000000000e1', '00000000-0000-4000-8000-0000000000b1',
   0, 'Balloon Touch', 2, 20, 2),
  ('00000000-0000-4000-8000-0000000000e1', '00000000-0000-4000-8000-0000000000b2',
   1, 'Balloon Touch', 3, 10, 1),
  ('00000000-0000-4000-8000-0000000000e3', '00000000-0000-4000-8000-0000000000b3',
   0, 'Balloon Touch', 2, 10, 1);

insert into public.ot_notes (patient_id, text, updated_at) values (
  'P-001',
  'Great progress this week! Try to keep your wrist resting on the table while you reach.',
  '2026-12-05 15:30 America/Chicago');

insert into public.next_appointments (patient_id, starts_at)
values ('P-001', '2026-12-17 10:30 America/Chicago');

-- Exercise Runs, one row each; the Sessions, Trials and Actions below come from it.
-- A run has `pops` popped Trials out of `n`, with `misses` Misses and `overlapping`
-- Overlapping Touches spread over its Trials, and lasts `seconds`.
create temporary table demo_runs (
  patient_id text, started_at timestamptz, level int, n int, pops int,
  misses int, overlapping int, outcome text, seconds int
);

-- Evelyn's 11 runs (03-data-and-api.md section 8).
insert into demo_runs values
  ('P-001', '2026-12-08 09:12 America/Chicago', 2, 20, 20, 3, 1, 'completed', 64),
  ('P-001', '2026-12-07 16:40 America/Chicago', 3, 10, 10, 4, 1, 'completed', 41),
  ('P-001', '2026-12-07 16:31 America/Chicago', 2, 20, 20, 5, 0, 'completed', 70),
  ('P-001', '2026-12-07 16:22 America/Chicago', 2, 20, 20, 6, 0, 'completed', 72),
  ('P-001', '2026-12-06 10:09 America/Chicago', 3, 10, 10, 5, 0, 'completed', 44),
  ('P-001', '2026-12-06 10:05 America/Chicago', 3, 10, 6, 5, 1, 'stopped', 35),
  ('P-001', '2026-12-06 09:58 America/Chicago', 2, 20, 20, 7, 0, 'completed', 75),
  ('P-001', '2026-12-06 09:50 America/Chicago', 2, 20, 20, 9, 0, 'completed', 80),
  ('P-001', '2026-12-05 15:15 America/Chicago', 3, 10, 10, 6, 0, 'completed', 48),
  ('P-001', '2026-12-05 15:08 America/Chicago', 2, 20, 20, 8, 0, 'completed', 74),
  ('P-001', '2026-12-05 15:02 America/Chicago', 2, 20, 20, 9, 0, 'completed', 78);

-- Nov 26 - Dec 4: all 3 Plan slots done each day, 62-83 % accuracy, no stops.
insert into demo_runs
select
  'P-001',
  (d::date + time '09:00' + k * interval '10 minutes') at time zone 'America/Chicago',
  case when k < 2 then 2 else 3 end,
  case when k < 2 then 20 else 10 end,
  case when k < 2 then 20 else 10 end,
  case when k < 2 then 4 + (i * 3 + k * 2) % 9 else 2 + (i + k) % 5 end,
  0, 'completed', case when k < 2 then 70 else 45 end
from generate_series('2026-11-26'::date, '2026-12-04', '1 day') with ordinality as g (d, i),
  generate_series(0, 2) as k;

-- Rosa: 4 finished Plan days (Mon Nov 30, Wed Dec 2, Fri Dec 4, Mon Dec 7).
insert into demo_runs
select 'P-003', (d::date + time '14:00') at time zone 'America/Chicago',
  2, 10, 10, 3, 0, 'completed', 50
from unnest('{2026-11-30,2026-12-02,2026-12-04,2026-12-07}'::date[]) as d;

-- Marcus: one run, 4 days before the demo's today, and no Plan.
insert into demo_runs values
  ('P-002', '2026-12-04 11:00 America/Chicago', 1, 10, 10, 4, 0, 'completed', 55);

-- One Session per Patient per local day; IDs are patient + local start time.
insert into public.sessions (id, patient_id, started_at, ended_at)
select
  'demo-' || patient_id || '-' || to_char(started_at at time zone 'America/Chicago', 'YYYYMMDD'),
  patient_id, min(started_at), max(started_at + seconds * interval '1 second')
from demo_runs
group by patient_id, to_char(started_at at time zone 'America/Chicago', 'YYYYMMDD');

create temporary table demo_run_ids as
select
  'demo-' || patient_id || '-'
    || to_char(started_at at time zone 'America/Chicago', 'YYYYMMDD-HH24MI') as id,
  'demo-' || patient_id || '-'
    || to_char(started_at at time zone 'America/Chicago', 'YYYYMMDD') as session_id,
  *
from demo_runs;

insert into public.exercise_runs
  (id, session_id, exercise, difficulty_level, balloon_count, area_width, area_height,
   started_at, ended_at, outcome)
select id, session_id, 'Balloon Touch', level, n, 1280, 800,
  started_at, started_at + seconds * interval '1 second', outcome
from demo_run_ids;

-- Trials 1..pops are popped; a stopped run's other Trials are never shown.
insert into public.trials
  (id, exercise_run_id, number, center_x, center_y, body_width, body_height, zone,
   presented_at, completed_at, status)
select
  r.id || '-t' || t, r.id, t, 200 + (t * 137) % 880, 150 + (t * 89) % 500, 120, 160, r.level,
  r.started_at + (t - 1) * r.seconds * interval '1 second' / r.n,
  r.started_at + (t - 0.5) * r.seconds * interval '1 second' / r.n,
  'completed'
from demo_run_ids r, generate_series(1, r.pops) as t;

-- Per Trial: its Misses and Overlapping Touches (the j-th goes to Trial j mod pops),
-- then the Pop.
insert into public.actions (id, trial_id, touchdown_at, lift_off_at, outcome)
select
  t.id || '-a' || a.seq, t.id,
  t.presented_at + a.seq * interval '100 milliseconds',
  t.presented_at + a.seq * interval '100 milliseconds' + interval '50 milliseconds',
  a.outcome
from public.trials t
join demo_run_ids r on r.id = t.exercise_run_id
cross join lateral (
  select row_number() over (order by ord, j) as seq, outcome from (
    select 1 as ord, j, 'miss' as outcome from generate_series(1, r.misses) j
      where (j - 1) % r.pops + 1 = t.number
    union all
    select 2, j, 'overlappingTouch' from generate_series(1, r.overlapping) j
      where (j - 1) % r.pops + 1 = t.number
    union all
    select 3, 1, 'pop'
  ) x
) a;

drop table demo_run_ids;
drop table demo_runs;
