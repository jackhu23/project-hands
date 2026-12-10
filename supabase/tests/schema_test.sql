-- Checks the schema on a freshly migrated, empty database (CI runs it; see
-- the schema job in .github/workflows/ci.yml). Synthetic data only, rolled
-- back at the end. Run as: psql -v ON_ERROR_STOP=1 -f schema_test.sql
begin;

insert into auth.users (id) values
  ('00000000-0000-0000-0000-00000000000a');
insert into public.clinics (id, name) values
  ('00000000-0000-0000-0000-0000000000c1', 'Demo Hand Therapy Clinic');
insert into public.ots
  (id, auth_user_id, clinic_id, full_name, credentials, phone, email)
values (
  '00000000-0000-0000-0000-0000000000d1',
  '00000000-0000-0000-0000-00000000000a',
  '00000000-0000-0000-0000-0000000000c1',
  'Test OT', 'OTR/L', '(000) 555-0100', 'ot@example.com'
);

-- Patient IDs come out as P-001, P-002... in order.
do $$
declare
  ids text[];
begin
  with added as (
    insert into public.patients (ot_id)
    select '00000000-0000-0000-0000-0000000000d1'
    from generate_series(1, 3)
    returning id
  )
  select array_agg(id order by id) into ids from added;
  assert ids = array['P-001', 'P-002', 'P-003'], format('got %s', ids);
end;
$$;

-- Saving a Plan adds a version; an old version is never overwritten.
insert into public.plan_versions (id, patient_id, weekdays, effective_from)
values (
  '00000000-0000-0000-0000-0000000000a1', 'P-001', '{1,2,3,4,5,6,7}',
  '2026-12-01T09:00:00Z'
);
insert into public.plan_items
  (plan_version_id, id, position, exercise, difficulty_level, trials, runs)
values (
  '00000000-0000-0000-0000-0000000000a1',
  '00000000-0000-0000-0000-0000000000b1', 0, 'Balloon Touch', 2, 20, 2
);
-- The next version keeps the item's ID with new settings.
insert into public.plan_versions (id, patient_id, weekdays, effective_from)
values (
  '00000000-0000-0000-0000-0000000000a2', 'P-001', '{1,3,5}',
  '2026-12-05T09:00:00Z'
);
insert into public.plan_items
  (plan_version_id, id, position, exercise, difficulty_level, trials, runs)
values (
  '00000000-0000-0000-0000-0000000000a2',
  '00000000-0000-0000-0000-0000000000b1', 0, 'Balloon Touch', 3, 10, 1
);

do $$
begin
  begin
    update public.plan_versions set weekdays = '{1}'
    where id = '00000000-0000-0000-0000-0000000000a1';
    assert false, 'updated a Plan version';
  exception when raise_exception then null;
  end;
  begin
    delete from public.plan_versions
    where id = '00000000-0000-0000-0000-0000000000a1';
    assert false, 'deleted a Plan version';
  exception when raise_exception then null;
  end;
  begin
    update public.plan_items set difficulty_level = 4
    where plan_version_id = '00000000-0000-0000-0000-0000000000a1';
    assert false, 'updated a Plan item';
  exception when raise_exception then null;
  end;
  begin
    delete from public.plan_items
    where plan_version_id = '00000000-0000-0000-0000-0000000000a1';
    assert false, 'deleted a Plan item';
  exception when raise_exception then null;
  end;
  assert (
    select (difficulty_level, trials, runs) = (2, 20, 2)
    from public.plan_items
    where plan_version_id = '00000000-0000-0000-0000-0000000000a1'
  ), 'the old version''s item changed';
  assert (select count(*) from public.plan_versions) = 2;
end;
$$;

-- A tablet row inserts unchanged: drift's column names and its stored
-- values (ISO 8601 text with microseconds, local with an offset or UTC with
-- Z, enums by name).
insert into public.sessions (id, patient_id, started_at, ended_at) values
  ('s1', 'P-001', '2026-12-08T09:12:00.123456-06:00',
   '2026-12-08T09:13:04.000001-06:00');
insert into public.exercise_runs
  (id, session_id, exercise, difficulty_level, balloon_count, area_width,
   area_height, started_at, ended_at, outcome)
values
  ('r1', 's1', 'Balloon Touch', 2, 20, 1280.0, 712.5,
   '2026-12-08T09:12:00.123456-06:00', '2026-12-08T09:13:04.000001-06:00',
   'completed');
insert into public.trials
  (id, exercise_run_id, number, center_x, center_y, body_width, body_height,
   zone, presented_at, completed_at, status)
values
  ('t1', 'r1', 1, 640.25, 356.5, 96.0, 120.0, 2,
   '2026-12-08T15:12:01.5Z', '2026-12-08T15:12:02.75Z', 'completed');
insert into public.pauses (exercise_run_id, number, paused_at, resumed_at)
values ('r1', 1, '2026-12-08T15:12:10Z', null);
insert into public.actions (id, trial_id, touchdown_at, lift_off_at, outcome)
values
  ('a1', 't1', '2026-12-08T15:12:02.5Z', '2026-12-08T15:12:02.75Z',
   'overlappingTouch');
insert into public.touch_samples
  (action_id, sequence, time, x, y, pressure, kind)
values ('a1', 0, '2026-12-08T15:12:02.500001Z', 640.0, 356.0, 0.5, 'stylus');

do $$
begin
  assert (select started_at from public.exercise_runs where id = 'r1')
    = '2026-12-08T15:12:00.123456Z'::timestamptz, 'lost microseconds';
  assert (select time from public.touch_samples where action_id = 'a1')
    = '2026-12-08T15:12:02.500001Z'::timestamptz, 'lost microseconds';
  -- Last active is the end of the latest Exercise Run.
  assert (
    select last_active_at from public.patient_last_active
    where patient_id = 'P-001'
  ) = '2026-12-08T15:13:04.000001Z'::timestamptz, 'wrong last active';
end;
$$;

-- The photos bucket exists and is private.
do $$
begin
  assert (select not public from storage.buckets where id = 'photos'),
    'no private photos bucket';
end;
$$;

rollback;
