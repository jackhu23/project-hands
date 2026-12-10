-- Checks the demo seed (supabase/seed.sql): it runs twice with no duplicates and
-- gives the data in README section 5 and 03-data-and-api.md section 8 of the
-- sprint-ot-web spec. Run from the repo root after the migrations, as:
-- psql -v ON_ERROR_STOP=1 -f supabase/tests/seed_test.sql
-- Rolled back at the end (the Patient ID sequence still moves, as in schema_test.sql).
begin;

\i supabase/seed.sql
\i supabase/seed.sql

-- The Streak rule (CONTEXT.md; stand-in for issue B3): consecutive finished Plan
-- days back from the latest, skipping a Plan day that is today and unfinished. A
-- Plan day is finished when each Plan item has its runs completed that local day.
create function pg_temp.streak(pid text, today date) returns integer
language sql as $$
  with v as (
    select * from public.plan_versions where patient_id = pid
    order by effective_from desc limit 1
  ),
  days as (
    select d::date as day
    from v, generate_series(
      (v.effective_from at time zone 'America/Chicago')::date, today, '1 day'
    ) d
    where extract(isodow from d)::integer = any (v.weekdays)
  ),
  status as (
    select day, day = today as is_today, not exists (
      select 1 from v
      join public.plan_items i on i.plan_version_id = v.id
      where (
        select count(*) from public.sessions s
        join public.exercise_runs r on r.session_id = s.id
        where s.patient_id = pid and r.outcome = 'completed'
          and r.difficulty_level = i.difficulty_level
          and r.balloon_count = i.trials
          and (r.started_at at time zone 'America/Chicago')::date = day
      ) < i.runs
    ) as finished
    from days
  )
  select count(*)::integer from status
  where finished and day > coalesce(
    (select max(day) from status where not finished and not is_today),
    '-infinity'
  );
$$;

do $$
declare
  today date := '2026-12-08';
begin
  -- No duplicates after two runs.
  assert (select count(*) from public.clinics
          where name = 'Demo Hand Therapy Clinic, Urbana') = 1, 'clinics';
  assert (select count(*) from public.ots
          where email = 'dana.whitfield@example.com') = 1, 'ots';
  assert (select count(*) from auth.users
          where email = 'dana.whitfield@example.com') = 1, 'auth users';
  -- CI's bare Auth schema has no identities table; the hosted one does.
  if to_regclass('auth.identities') is not null then
    assert (select count(*) from auth.identities
            where user_id = '00000000-0000-4000-8000-0000000000a1'
          ) = 1, 'identities';
  end if;
  assert (select array_agg(id order by id) from public.patients)
    = array['P-001', 'P-002', 'P-003'], 'patients';
  assert (select count(*) from public.setup_pins) = 3, 'setup pins';
  assert (select count(*) from public.patient_profiles) = 3, 'profiles';
  assert (select count(*) from public.plan_versions where patient_id = 'P-001') = 1,
    'Evelyn plan versions';
  assert (select count(*) from public.plan_versions where patient_id = 'P-002') = 0,
    'Marcus has no Plan';
  assert (select count(*) from public.plan_versions where patient_id = 'P-003') = 1,
    'Rosa plan versions';

  -- The OT, her password and the Patients' profiles.
  assert (select o.full_name || ', ' || o.credentials || ', ' || o.phone
          from public.ots o where o.email = 'dana.whitfield@example.com')
    = 'Dana Whitfield, OTR/L, (217) 555-0142', 'OT details';
  assert (select u.encrypted_password = extensions.crypt(
            'demo-password-2026', u.encrypted_password)
          from auth.users u where u.email = 'dana.whitfield@example.com'),
    'OT demo password';
  assert (select count(*) from public.patients p
          join public.ots o on o.id = p.ot_id
          where o.email = 'dana.whitfield@example.com') = 3, 'Patients belong to Dana';
  assert (select full_name || ' ' || birthday || ' ' || start_date
          from public.patient_profiles where patient_id = 'P-001')
    = 'Evelyn Hart 1952-03-14 2026-10-02', 'Evelyn profile';
  assert (select full_name || ' ' || birthday || ' ' || start_date
          from public.patient_profiles where patient_id = 'P-002')
    = 'Marcus Bell 1961-07-30 2026-11-18', 'Marcus profile';
  assert (select full_name || ' ' || birthday || ' ' || start_date
          from public.patient_profiles where patient_id = 'P-003')
    = 'Rosa Delgado 1948-01-05 2026-09-09', 'Rosa profile';
  assert (select count(*) from public.patient_profiles
          where photo_path is not null) = 0, 'no photos';
  assert (select count(*) from public.setup_pins
          where pin in ('123456', '000000')) = 0, 'trivial PIN';

  -- Evelyn: Plan every day, note, appointment Thu Dec 17 10:30 AM (Central).
  assert (select weekdays from public.plan_versions where patient_id = 'P-001')
    = '{1,2,3,4,5,6,7}', 'Evelyn weekdays';
  assert (select string_agg(
            i.exercise || ' ' || i.difficulty_level || ' ' || i.trials || ' ' || i.runs,
            ', ' order by i.position)
          from public.plan_versions v
          join public.plan_items i on i.plan_version_id = v.id
          where v.patient_id = 'P-001')
    = 'Balloon Touch 2 20 2, Balloon Touch 3 10 1', 'Evelyn items';
  assert (select text from public.ot_notes where patient_id = 'P-001')
    = 'Great progress this week! Try to keep your wrist resting on the table '
      || 'while you reach.', 'Evelyn note';
  assert (select (updated_at at time zone 'America/Chicago')::date
          from public.ot_notes where patient_id = 'P-001') = '2026-12-05',
    'note date';
  assert (select starts_at at time zone 'America/Chicago'
          from public.next_appointments where patient_id = 'P-001')
    = '2026-12-17 10:30', 'Evelyn appointment';
  assert (select count(*) from public.next_appointments) = 1, 'other appointments';

  -- Rosa: Mon/Wed/Fri only.
  assert (select weekdays from public.plan_versions where patient_id = 'P-003')
    = '{1,3,5}', 'Rosa weekdays';

  -- Runs: Evelyn 27 + 11, Rosa 4, Marcus 1.
  assert (select count(*) from public.sessions s
          join public.exercise_runs r on r.session_id = s.id
          where s.patient_id = 'P-001') = 38, 'Evelyn runs';
  assert (select count(*) from public.sessions s
          join public.exercise_runs r on r.session_id = s.id
          where s.patient_id = 'P-003') = 4, 'Rosa runs';
  assert (select count(*) from public.sessions s
          join public.exercise_runs r on r.session_id = s.id
          where s.patient_id = 'P-002') = 1, 'Marcus runs';

  -- The 11 runs of Dec 5-8: 10 completed and 1 stopped (Level 3), pooled
  -- 176 pops / 67 misses (72 % of 243), 3 Overlapping Touches.
  assert (
    select (count(*) filter (where r.outcome = 'completed'),
            count(*) filter (where r.outcome = 'stopped'))::text
    from public.sessions s join public.exercise_runs r on r.session_id = s.id
    where s.patient_id = 'P-001'
      and (r.started_at at time zone 'America/Chicago')::date >= '2026-12-05'
  ) = '(10,1)', 'Dec 5-8 outcomes';
  assert (
    select (count(*) filter (where a.outcome = 'pop'),
            count(*) filter (where a.outcome = 'miss'),
            count(*) filter (where a.outcome = 'overlappingTouch'))::text
    from public.sessions s
    join public.exercise_runs r on r.session_id = s.id
    join public.trials t on t.exercise_run_id = r.id
    join public.actions a on a.trial_id = t.id
    where s.patient_id = 'P-001'
      and (r.started_at at time zone 'America/Chicago')::date >= '2026-12-05'
  ) = '(176,67,3)', 'Dec 5-8 pops, misses and overlapping touches';
  -- Dec 8 9:12 AM, Level 2: 20 Trials, 1:04.
  assert (
    select (r.difficulty_level, r.balloon_count, r.ended_at - r.started_at)::text
    from public.exercise_runs r
    where r.started_at = '2026-12-08 09:12 America/Chicago'::timestamptz
  ) = '(2,20,00:01:04)', 'Dec 8 run';
  assert (select count(*) from public.trials t
          join public.exercise_runs r on r.id = t.exercise_run_id
          where r.started_at = '2026-12-08 09:12 America/Chicago'::timestamptz
            and t.status = 'completed') = 20, 'Dec 8 run trials';

  -- Marcus was last active 4 days before the demo's today.
  assert (select (last_active_at at time zone 'America/Chicago')::date
          from public.patient_last_active where patient_id = 'P-002')
    = today - 4, 'Marcus last active';

  -- Streaks.
  assert pg_temp.streak('P-001', today) = 12, 'Evelyn streak';
  assert pg_temp.streak('P-003', today) = 4, 'Rosa streak';
  assert pg_temp.streak('P-002', today) = 0, 'Marcus streak';
  -- Evelyn's Dec 8 is 1 of 3, in progress.
  assert (select count(*) from public.sessions s
          join public.exercise_runs r on r.session_id = s.id
          where s.patient_id = 'P-001' and r.outcome = 'completed'
            and (r.started_at at time zone 'America/Chicago')::date = today) = 1,
    'Evelyn today';
end;
$$;

rollback;
