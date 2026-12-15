-- Demo data for the OT web app (fictional; spec: docs/design/specs/sprint-ot-web,
-- README section 5 and 03-data-and-api.md section 8). Running it again resets
-- the demo to the same data, anchored to the current day in America/Chicago
-- (Urbana), so the Streaks are Evelyn 12, Rosa 4, Marcus 0 whenever it runs.
-- (For tests, `set demo.today = '2026-12-08'` pins the day.) Run it after the
-- migrations: `psql -v ON_ERROR_STOP=1 -f supabase/seed.sql` (the #56 runbook
-- covers the hosted project). Every statement that must be atomic is one statement, so a plain
-- run is safe without --single-transaction.
--
-- The hosted project must hold demo data only: this file and its passwords are
-- public, so anyone can sign in as Dana or pair as a demo Patient.
--
-- Auth users: the OT's and each Patient's are created here (auth.users and
-- auth.identities, passwords hashed by pgcrypto). A Patient's is made as the
-- Create Patient Edge Function makes it: p-001@patients.hands.invalid with the
-- setup PIN as the password, so the printed PINs pair a tablet.

create or replace function pg_temp.demo_today() returns date
language sql as $$
  select coalesce(nullif(current_setting('demo.today', true), '')::date,
                  (now() at time zone 'America/Chicago')::date);
$$;

-- Removes P-001..P-003 and everything under them (a Patient the demo OT made
-- later is left alone). Refuses if one of
-- those IDs belongs to another OT (Create Patient may have used P-001 first).
-- Saved Plan versions refuse deletes, so those two triggers are off for the
-- deletes; it is a single statement, so a failure rolls the triggers back on.
create or replace function pg_temp.reset_demo() returns void
language plpgsql as $$
declare
  demo_ot constant uuid := '00000000-0000-4000-8000-0000000000d1';
begin
  if exists (
    select 1 from public.patients
    where id in ('P-001', 'P-002', 'P-003') and ot_id <> demo_ot
  ) then
    raise exception 'P-001..P-003 belong to another OT; not resetting the demo';
  end if;

  alter table public.plan_items disable trigger plan_items_never_change;
  alter table public.plan_versions disable trigger plan_versions_never_change;

  create temporary table demo_patients on commit drop as
  select id from public.patients
  where ot_id = demo_ot and id in ('P-001', 'P-002', 'P-003');

  delete from public.touch_samples where action_id in (
    select a.id from public.actions a
    join public.trials t on t.id = a.trial_id
    join public.exercise_runs r on r.id = t.exercise_run_id
    join public.sessions s on s.id = r.session_id
    where s.patient_id in (select id from demo_patients));
  delete from public.actions where trial_id in (
    select t.id from public.trials t
    join public.exercise_runs r on r.id = t.exercise_run_id
    join public.sessions s on s.id = r.session_id
    where s.patient_id in (select id from demo_patients));
  delete from public.trials where exercise_run_id in (
    select r.id from public.exercise_runs r
    join public.sessions s on s.id = r.session_id
    where s.patient_id in (select id from demo_patients));
  delete from public.pauses where exercise_run_id in (
    select r.id from public.exercise_runs r
    join public.sessions s on s.id = r.session_id
    where s.patient_id in (select id from demo_patients));
  delete from public.exercise_runs where session_id in (
    select id from public.sessions where patient_id in (select id from demo_patients));
  delete from public.sessions where patient_id in (select id from demo_patients);
  delete from public.plan_items where plan_version_id in (
    select id from public.plan_versions where patient_id in (select id from demo_patients));
  delete from public.plan_versions where patient_id in (select id from demo_patients);
  delete from public.ot_notes where patient_id in (select id from demo_patients);
  delete from public.next_appointments where patient_id in (select id from demo_patients);
  delete from public.patient_profiles where patient_id in (select id from demo_patients);
  delete from public.setup_pins where patient_id in (select id from demo_patients);
  delete from public.patients where id in (select id from demo_patients);

  drop table demo_patients;
  alter table public.plan_items enable trigger plan_items_never_change;
  alter table public.plan_versions enable trigger plan_versions_never_change;
end;
$$;

-- Writes only the columns of `table_name` that exist: the Auth tables differ
-- between the hosted GoTrue version and the bare image CI uses. Upserts on id.
-- Warns about keys and tables it drops, so a renamed GoTrue column shows in the
-- hosted run instead of silently making a user who can't sign in.
create or replace function pg_temp.put(table_name text, vals jsonb) returns void
language plpgsql as $$
declare
  cols text;
  sets text;
  dropped text;
  tbl regclass := to_regclass(table_name);
begin
  if tbl is null then
    raise warning 'seed: % does not exist; skipped', table_name;
    return;
  end if;
  select string_agg(quote_ident(attname), ', '),
         string_agg(format('%1$I = excluded.%1$I', attname), ', ')
           filter (where attname <> 'id')
  into cols, sets
  from pg_attribute
  where attrelid = tbl and attnum > 0 and not attisdropped
    and attgenerated = '' and vals ? attname;
  select string_agg(k, ', ') into dropped
  from jsonb_object_keys(vals) k
  where not exists (
    select 1 from pg_attribute
    where attrelid = tbl and attname = k and not attisdropped and attgenerated = '');
  if dropped is not null then
    raise warning 'seed: % has no column(s) %; left out', table_name, dropped;
  end if;
  execute format(
    'insert into %1$s (%2$s) select %2$s from jsonb_populate_record(null::%1$s, $1)
     on conflict (id) do update set %3$s', tbl, cols, sets) using vals;
end;
$$;

-- An email-and-password sign-in. GoTrue fails to sign in a user whose token
-- columns are null, so they are empty strings.
create or replace function pg_temp.put_login(uid uuid, identity uuid, mail text, pw text)
returns void language plpgsql as $$
begin
  perform pg_temp.put('auth.users', jsonb_build_object(
    'instance_id', '00000000-0000-0000-0000-000000000000',
    'id', uid, 'aud', 'authenticated', 'role', 'authenticated',
    'email', mail,
    'encrypted_password', extensions.crypt(pw, extensions.gen_salt('bf')),
    'email_confirmed_at', now(),
    'raw_app_meta_data', '{"provider": "email", "providers": ["email"]}'::jsonb,
    'raw_user_meta_data', '{}'::jsonb,
    'created_at', now(), 'updated_at', now(),
    'confirmation_token', '', 'recovery_token', '', 'email_change', '',
    'email_change_token_new', ''
  ));
  perform pg_temp.put('auth.identities', jsonb_build_object(
    'id', identity, 'provider_id', uid, 'user_id', uid,
    'identity_data', jsonb_build_object(
      'sub', uid, 'email', mail, 'email_verified', true),
    'provider', 'email',
    'last_sign_in_at', now(), 'created_at', now(), 'updated_at', now()
  ));
end;
$$;

select pg_temp.reset_demo();

-- The clinic and the OT.
insert into public.clinics (id, name)
values ('00000000-0000-4000-8000-0000000000c1', 'Demo Hand Therapy Clinic, Urbana')
on conflict (id) do update set name = excluded.name;

select pg_temp.put_login(
  '00000000-0000-4000-8000-0000000000a1', '00000000-0000-4000-8000-0000000000a2',
  'dana.whitfield@example.com', 'demo-password-2026');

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

-- Fixed demo PINs, printed for the demo.
create temporary table demo_pins (patient_id text, pin text, uid uuid, identity uuid);
insert into demo_pins values
  ('P-001', '482913', '00000000-0000-4000-8000-0000000000f1',
   '00000000-0000-4000-8000-0000000000f4'),
  ('P-002', '507316', '00000000-0000-4000-8000-0000000000f2',
   '00000000-0000-4000-8000-0000000000f5'),
  ('P-003', '639240', '00000000-0000-4000-8000-0000000000f3',
   '00000000-0000-4000-8000-0000000000f6');

select pg_temp.put_login(uid, identity, lower(patient_id) || '@patients.hands.invalid', pin)
from demo_pins;

-- The Patients, with fixed IDs. Initials only, no photos.
insert into public.patients (id, ot_id, auth_user_id, created_at)
select patient_id, '00000000-0000-4000-8000-0000000000d1', uid,
  case patient_id
    when 'P-001' then timestamptz '2026-10-02 09:00 America/Chicago'
    when 'P-002' then timestamptz '2026-11-18 09:00 America/Chicago'
    else timestamptz '2026-09-09 09:00 America/Chicago' end
from demo_pins;

-- Later Patients must not reuse these IDs.
select setval(
  'public.patient_number', greatest(3, (select last_value from public.patient_number)));

insert into public.patient_profiles
  (patient_id, full_name, first_name, birthday, start_date)
values
  ('P-001', 'Evelyn Hart', 'Evelyn', '1952-03-14', '2026-10-02'),
  ('P-002', 'Marcus Bell', 'Marcus', '1961-07-30', '2026-11-18'),
  ('P-003', 'Rosa Delgado', 'Rosa', '1948-01-05', '2026-09-09');

insert into public.setup_pins (patient_id, pin) select patient_id, pin from demo_pins;

do $$
begin
  raise notice 'Demo setup PINs: P-001 Evelyn Hart 482913, P-002 Marcus Bell 507316, P-003 Rosa Delgado 639240';
  raise notice 'Demo OT sign-in: dana.whitfield@example.com / demo-password-2026';
end;
$$;

drop table demo_pins;

-- Rosa's 4 finished Plan days: the latest Mon/Wed/Fri before today.
create temporary table demo_rosa_days as
select d::date as day from generate_series(
  pg_temp.demo_today() - 14, pg_temp.demo_today() - 1, '1 day') d
where extract(isodow from d) in (1, 3, 5)
order by d desc limit 4;

-- Plans. Evelyn's takes effect 12 days ago, her first seeded day; Rosa's on her
-- first finished day.
insert into public.plan_versions (id, patient_id, weekdays, effective_from) values
  ('00000000-0000-4000-8000-0000000000e1', 'P-001', '{1,2,3,4,5,6,7}',
   (pg_temp.demo_today() - 12)::timestamp at time zone 'America/Chicago'),
  ('00000000-0000-4000-8000-0000000000e3', 'P-003', '{1,3,5}',
   (select min(day) from demo_rosa_days)::timestamp at time zone 'America/Chicago');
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
  (pg_temp.demo_today() - 3 + time '15:30') at time zone 'America/Chicago');

-- The first Thursday at least a week ahead (Thu Dec 17 when today is Tue Dec 8).
insert into public.next_appointments (patient_id, starts_at)
select 'P-001',
  (d + ((4 - extract(isodow from d)::int + 7) % 7) + time '10:30')
    at time zone 'America/Chicago'
from (select pg_temp.demo_today() + 7 as d) x;

-- Exercise Runs, one row each; the Sessions, Trials and Actions below come from it.
-- A run has `pops` popped Trials out of `n`, with `misses` Misses and `overlapping`
-- Overlapping Touches spread over its Trials, and lasts `seconds`.
create temporary table demo_runs (
  patient_id text, started_at timestamptz, level int, n int, pops int,
  misses int, overlapping int, outcome text, seconds int
);

-- Evelyn's 11 runs (03-data-and-api.md section 8): days back from today, local time.
insert into demo_runs
-- Never later than 5 minutes ago, so a run is not dated in the future when the
-- seed runs before the day's 9:12 AM.
select 'P-001',
  least((pg_temp.demo_today() - back + at) at time zone 'America/Chicago',
        now() - interval '5 minutes'),
  level, n, pops, misses, overlapping, outcome, seconds
from (values
  (0, time '09:12', 2, 20, 20, 3, 1, 'completed', 64),
  (1, time '16:40', 3, 10, 10, 4, 1, 'completed', 41),
  (1, time '16:31', 2, 20, 20, 5, 0, 'completed', 70),
  (1, time '16:22', 2, 20, 20, 6, 0, 'completed', 72),
  (2, time '10:09', 3, 10, 10, 5, 0, 'completed', 44),
  (2, time '10:05', 3, 10, 6, 5, 1, 'stopped', 35),
  (2, time '09:58', 2, 20, 20, 7, 0, 'completed', 75),
  (2, time '09:50', 2, 20, 20, 9, 0, 'completed', 80),
  (3, time '15:15', 3, 10, 10, 6, 0, 'completed', 48),
  (3, time '15:08', 2, 20, 20, 8, 0, 'completed', 74),
  (3, time '15:02', 2, 20, 20, 9, 0, 'completed', 78)
) as v (back, at, level, n, pops, misses, overlapping, outcome, seconds);

-- The 9 days before that: all 3 Plan slots done each day, 62-83 % accuracy, no stops.
insert into demo_runs
select
  'P-001',
  (pg_temp.demo_today() - back + time '09:00' + k * interval '10 minutes')
    at time zone 'America/Chicago',
  case when k < 2 then 2 else 3 end,
  case when k < 2 then 20 else 10 end,
  case when k < 2 then 20 else 10 end,
  case when k < 2 then 4 + ((13 - back) * 3 + k * 2) % 9 else 2 + ((13 - back) + k) % 5 end,
  0, 'completed', case when k < 2 then 70 else 45 end
from generate_series(4, 12) as back, generate_series(0, 2) as k;

-- Rosa: 4 finished Plan days.
insert into demo_runs
select 'P-003', (day + time '14:00') at time zone 'America/Chicago',
  2, 10, 10, 3, 0, 'completed', 50
from demo_rosa_days;

-- Marcus: one run, 4 days ago, and no Plan.
insert into demo_runs values
  ('P-002', (pg_temp.demo_today() - 4 + time '11:00') at time zone 'America/Chicago',
   1, 10, 10, 4, 0, 'completed', 55);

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

-- Each Trial gets an equal slot of the run. Its Pop lands 70 % of the way in, and
-- the Trial completes when the Pop lifts off, 80 ms later. Trials 1..pops are
-- popped; a stopped run's other Trials are never shown.
insert into public.trials
  (id, exercise_run_id, number, center_x, center_y, body_width, body_height, zone,
   presented_at, completed_at, status)
select
  r.id || '-t' || t, r.id, t, 200 + (t * 137) % 880, 150 + (t * 89) % 500, 120, 160, r.level,
  r.started_at + (t - 1) * (r.seconds * interval '1 second' / r.n),
  r.started_at + (t - 1) * (r.seconds * interval '1 second' / r.n)
    + 0.7 * (r.seconds * interval '1 second' / r.n) + interval '80 milliseconds',
  'completed'
from demo_run_ids r, generate_series(1, r.pops) as t;

-- Per Trial: its Misses (the j-th goes to Trial j mod pops), then the Pop, spaced
-- up to the Pop's moment; then any Overlapping Touch, landing as the Pop does.
insert into public.actions (id, trial_id, touchdown_at, lift_off_at, outcome)
select
  t.id || '-a' || a.seq, t.id,
  case a.ord
    when 1 then t.presented_at + 0.7 * s.slot * a.seq / a.m
    when 2 then t.presented_at + 0.7 * s.slot
    else t.presented_at + 0.7 * s.slot + (a.seq - a.m) * interval '30 milliseconds' end,
  case a.ord
    when 1 then t.presented_at + 0.7 * s.slot * a.seq / a.m + interval '80 milliseconds'
    when 2 then t.presented_at + 0.7 * s.slot + interval '80 milliseconds'
    else t.presented_at + 0.7 * s.slot + interval '100 milliseconds' end,
  a.outcome
from public.trials t
join demo_run_ids r on r.id = t.exercise_run_id
cross join lateral (select r.seconds * interval '1 second' / r.n as slot) s
cross join lateral (
  select row_number() over (order by ord, j) as seq, ord, outcome,
    count(*) filter (where ord <= 2) over () as m
  from (
    select 1 as ord, j, 'miss' as outcome from generate_series(1, r.misses) j
      where (j - 1) % r.pops + 1 = t.number
    union all
    select 3, j, 'overlappingTouch' from generate_series(1, r.overlapping) j
      where (j - 1) % r.pops + 1 = t.number
    union all
    select 2, 1, 'pop'
  ) x
) a;

-- A Miss lifts off outside the balloon: two Touch Samples, on it, then beside it.
insert into public.touch_samples (action_id, sequence, time, x, y, pressure, kind)
select a.id, 0, a.touchdown_at, t.center_x, t.center_y, 0.5, 'finger'
from public.actions a join public.trials t on t.id = a.trial_id
where a.outcome = 'miss' and t.exercise_run_id like 'demo-%'
union all
select a.id, 1, a.lift_off_at, t.center_x + 90, t.center_y, 0.4, 'finger'
from public.actions a join public.trials t on t.id = a.trial_id
where a.outcome = 'miss' and t.exercise_run_id like 'demo-%';

drop table demo_run_ids;
drop table demo_runs;
drop table demo_rosa_days;
