-- Checks the demo seed (supabase/seed.sql): it runs twice with no duplicates,
-- gives the data in README section 5 and 03-data-and-api.md section 8 of the
-- sprint-ot-web spec for any "today", and leaves other OTs' data alone. Run from
-- the repo root after the migrations, as:
-- psql -v ON_ERROR_STOP=1 -f supabase/tests/seed_test.sql
-- Rolled back at the end (the Patient ID sequence still moves, as in schema_test.sql).
begin;

-- Data that is not the demo's: another OT with a Patient, a run and a Plan.
insert into auth.users (id) values ('00000000-0000-4000-8000-00000000f0a1');
insert into public.clinics (id, name)
values ('00000000-0000-4000-8000-00000000f0c1', 'Other Clinic');
insert into public.ots
  (id, auth_user_id, clinic_id, full_name, credentials, phone, email)
values (
  '00000000-0000-4000-8000-00000000f0d1', '00000000-0000-4000-8000-00000000f0a1',
  '00000000-0000-4000-8000-00000000f0c1', 'Other OT', 'OTR/L', '(000) 555-0199',
  'other.ot@example.com'
);
insert into public.patients (id, ot_id)
values ('P-050', '00000000-0000-4000-8000-00000000f0d1');
insert into public.sessions (id, patient_id, started_at)
values ('other-s', 'P-050', now());
insert into public.exercise_runs
  (id, session_id, exercise, difficulty_level, balloon_count, area_width,
   area_height, started_at, ended_at, outcome)
values ('other-r', 'other-s', 'Balloon Touch', 1, 5, 1280, 800, now(), now(), 'completed');
select public.save_plan('P-050', '{1}',
  '[{"exercise": "Balloon Touch", "difficulty_level": 1, "trials": 5, "runs": 1}]');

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

-- Everything the seed promises, for the demo's `today`.
create function pg_temp.check_demo(today date) returns void
language plpgsql as $$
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
            where user_id in (select auth_user_id from public.ots
                              where email = 'dana.whitfield@example.com'
                              union select auth_user_id from public.patients
                              where id in ('P-001', 'P-002', 'P-003'))) = 4,
      'identities';
  end if;
  assert (select array_agg(id order by id) from public.patients
          where ot_id = '00000000-0000-4000-8000-0000000000d1')
    = array['P-001', 'P-002', 'P-003'], 'patients';
  assert (select count(*) from public.setup_pins
          where patient_id in ('P-001', 'P-002', 'P-003')) = 3, 'setup pins';
  assert (select count(*) from public.patient_profiles
          where patient_id in ('P-001', 'P-002', 'P-003')) = 3, 'profiles';
  assert (select count(*) from public.plan_versions where patient_id = 'P-001') = 1,
    'Evelyn plan versions';
  assert (select count(*) from public.plan_versions where patient_id = 'P-002') = 0,
    'Marcus has no Plan';
  assert (select count(*) from public.plan_versions where patient_id = 'P-003') = 1,
    'Rosa plan versions';
  -- The next Patient is P-004 or later.
  assert (select last_value from public.patient_number) >= 3, 'sequence';

  -- The OT and her password.
  assert (select o.full_name || ', ' || o.credentials || ', ' || o.phone
          from public.ots o where o.email = 'dana.whitfield@example.com')
    = 'Dana Whitfield, OTR/L, (217) 555-0142', 'OT details';
  assert (select u.encrypted_password = extensions.crypt(
            'demo-password-2026', u.encrypted_password)
          from auth.users u where u.email = 'dana.whitfield@example.com'),
    'OT demo password';

  -- Each Patient has the tablet's Auth user as Create Patient makes it: an internal
  -- email from the Patient ID, with the setup PIN as the password.
  assert (select count(*) from public.patients p
          join public.setup_pins s on s.patient_id = p.id
          join auth.users u on u.id = p.auth_user_id
          where p.id in ('P-001', 'P-002', 'P-003')
            and u.email = lower(p.id) || '@patients.hands.invalid'
            and u.encrypted_password = extensions.crypt(s.pin, u.encrypted_password)
         ) = 3, 'Patient Auth users';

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

  -- Evelyn: Plan every day, note, appointment on a Thursday 10:30 AM (Central),
  -- 7 to 13 days ahead (Thu Dec 17 when today is Tue Dec 8).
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
          from public.ot_notes where patient_id = 'P-001') = today - 3, 'note date';
  assert (select starts_at at time zone 'America/Chicago'
          from public.next_appointments where patient_id = 'P-001')
    between today + 7 + time '10:30' and today + 13 + time '10:30', 'appointment';
  assert (select extract(isodow from starts_at at time zone 'America/Chicago')
          from public.next_appointments where patient_id = 'P-001') = 4,
    'appointment weekday';
  assert (select count(*) from public.next_appointments
          where patient_id in ('P-001', 'P-002', 'P-003')) = 1, 'other appointments';
  if today = '2026-12-08' then
    assert (select starts_at from public.next_appointments where patient_id = 'P-001')
      = '2026-12-17 10:30 America/Chicago', 'Thu Dec 17';
  end if;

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

  -- The 11 runs of the last 4 days: 10 completed and 1 stopped (Level 3), pooled
  -- 176 pops / 67 misses (72 % of 243), 3 Overlapping Touches.
  assert (
    select (count(*) filter (where r.outcome = 'completed'),
            count(*) filter (where r.outcome = 'stopped'))::text
    from public.sessions s join public.exercise_runs r on r.session_id = s.id
    where s.patient_id = 'P-001'
      and (r.started_at at time zone 'America/Chicago')::date >= today - 3
  ) = '(10,1)', 'last 4 days outcomes';
  assert (
    select (count(*) filter (where a.outcome = 'pop'),
            count(*) filter (where a.outcome = 'miss'),
            count(*) filter (where a.outcome = 'overlappingTouch'))::text
    from public.sessions s
    join public.exercise_runs r on r.session_id = s.id
    join public.trials t on t.exercise_run_id = r.id
    join public.actions a on a.trial_id = t.id
    where s.patient_id = 'P-001'
      and (r.started_at at time zone 'America/Chicago')::date >= today - 3
  ) = '(176,67,3)', 'pops, misses and overlapping touches';
  -- Today's first run (9:12 AM, or earlier if that is still ahead), Level 2:
  -- 20 Trials, 1:04. Nothing is dated in the future.
  assert (
    select (r.difficulty_level, r.balloon_count, r.ended_at - r.started_at)::text
    from public.exercise_runs r join public.sessions s on s.id = r.session_id
    where s.patient_id = 'P-001' and r.ended_at - r.started_at = interval '64 seconds'
      and (r.started_at at time zone 'America/Chicago')::date = today
  ) = '(2,20,00:01:04)', 'today run';
  assert (select count(*) from public.trials t
          join public.exercise_runs r on r.id = t.exercise_run_id
          where r.ended_at - r.started_at = interval '64 seconds'
            and r.id like 'demo-P-001-%'
            and (r.started_at at time zone 'America/Chicago')::date = today
            and t.status = 'completed') = 20, 'today run trials';
  assert (select max(ended_at) from public.exercise_runs
          where id like 'demo-%') <= now(), 'a run ends in the future';
  assert (select max(lift_off_at) from public.actions
          where id like 'demo-%') <= now(), 'an Action ends in the future';
  assert (select max(ended_at) from public.sessions
          where id like 'demo-%') <= now(), 'a Session ends in the future';

  -- A Trial's Actions fit inside it: its Pop lifts off when it completes, every
  -- Action starts after the Trial is presented, and a first touch takes over 0.3 s.
  assert not exists (
    select 1 from public.trials t
    join public.actions p on p.trial_id = t.id and p.outcome = 'pop'
    where t.completed_at <> p.lift_off_at), 'Trial completes at its Pop';
  assert not exists (
    select 1 from public.trials t
    join lateral (select min(touchdown_at) as first_down from public.actions
                  where trial_id = t.id) a on true
    where a.first_down < t.presented_at + interval '300 milliseconds'
       or a.first_down >= t.completed_at), 'Action times';
  assert not exists (
    select 1 from public.actions where lift_off_at <= touchdown_at), 'Action length';

  -- Every Miss has a lift-off Touch Sample (where the Miss ring is drawn).
  assert (select count(*) from public.actions a
          join public.trials t on t.id = a.trial_id
          where a.outcome = 'miss' and t.exercise_run_id like 'demo-%') > 0
    and not exists (
      select 1 from public.actions a
      join public.trials t on t.id = a.trial_id
      where a.outcome = 'miss' and t.exercise_run_id like 'demo-%'
        and not exists (select 1 from public.touch_samples s where s.action_id = a.id)
    ), 'Touch Samples for every Miss';

  -- Marcus was last active 4 days before today.
  assert (select (last_active_at at time zone 'America/Chicago')::date
          from public.patient_last_active where patient_id = 'P-002')
    = today - 4, 'Marcus last active';

  -- Streaks.
  assert pg_temp.streak('P-001', today) = 12, 'Evelyn streak';
  assert pg_temp.streak('P-003', today) = 4, 'Rosa streak';
  assert pg_temp.streak('P-002', today) = 0, 'Marcus streak';
  -- Evelyn's today is 1 of 3, in progress.
  assert (select count(*) from public.sessions s
          join public.exercise_runs r on r.session_id = s.id
          where s.patient_id = 'P-001' and r.outcome = 'completed'
            and (r.started_at at time zone 'America/Chicago')::date = today) = 1,
    'Evelyn today';

  -- The never-change triggers are back on.
  assert (select count(*) from pg_trigger
          where tgname in ('plan_items_never_change', 'plan_versions_never_change')
            and tgenabled = 'O') = 2, 'triggers on';

  -- Data that is not the demo's is untouched.
  assert (select count(*) from public.patients where id = 'P-050') = 1, 'other Patient';
  assert (select count(*) from public.exercise_runs where id = 'other-r') = 1,
    'other run';
  assert (select count(*) from public.plan_versions where patient_id = 'P-050') = 1,
    'other Plan';
end;
$$;

-- With the real clock, whatever day the test runs on.
\i supabase/seed.sql
\i supabase/seed.sql
select pg_temp.check_demo((now() at time zone 'America/Chicago')::date);

-- With "today" on each weekday, past days (so the run is never ahead of the clock), including Rosa's Plan days and the original Tue Dec 8.
select set_config('demo.today', '2026-12-07', true);
\i supabase/seed.sql
\i supabase/seed.sql
select pg_temp.check_demo('2026-12-07');

select set_config('demo.today', '2026-12-08', true);
\i supabase/seed.sql
\i supabase/seed.sql
select pg_temp.check_demo('2026-12-08');

select set_config('demo.today', '2026-12-09', true);
\i supabase/seed.sql
select pg_temp.check_demo('2026-12-09');

select set_config('demo.today', '2026-12-04', true);
\i supabase/seed.sql
select pg_temp.check_demo('2026-12-04');

select set_config('demo.today', '2026-12-06', true);
\i supabase/seed.sql
select pg_temp.check_demo('2026-12-06');

-- A Patient the demo OT made later (P-004 or more) survives a reseed.
insert into public.patients (id, ot_id)
values ('P-060', '00000000-0000-4000-8000-0000000000d1');
\i supabase/seed.sql
select 1 / (count(*))::int from public.patients where id = 'P-060';
delete from public.patients where id = 'P-060';

-- The reset refuses to touch a demo Patient ID that belongs to another OT.
update public.patients set ot_id = '00000000-0000-4000-8000-00000000f0d1'
where id = 'P-002';
do $$
begin
  perform pg_temp.reset_demo();
  assert false, 'reset a Patient of another OT';
exception when raise_exception then
  assert sqlerrm like '%another OT%', sqlerrm;
end;
$$;
-- ... and left everything of that Patient's alone, with the triggers still on.
select 1 / (count(*))::int from public.exercise_runs r
join public.sessions s on s.id = r.session_id where s.patient_id = 'P-002';

rollback;
