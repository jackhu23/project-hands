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

-- Patient IDs come out as P-001, P-002... in the order Patients are added.
do $$
declare
  ids text[] := '{}';
  added text;
begin
  for i in 1..3 loop
    insert into public.patients (ot_id)
    values ('00000000-0000-0000-0000-0000000000d1')
    returning id into added;
    ids := ids || added;
  end loop;
  assert ids = array['P-001', 'P-002', 'P-003'], format('got %s', ids);
end;
$$;

-- Only the service role assigns Patient IDs.
do $$
declare
  role text;
begin
  foreach role in array array['anon', 'authenticated'] loop
    assert not has_function_privilege(
      role, 'public.next_patient_id()', 'execute'
    ), role || ' can assign Patient IDs';
    assert not has_sequence_privilege(
      role, 'public.patient_number', 'usage, select, update'
    ), role || ' can use the Patient ID sequence';
  end loop;
  assert has_function_privilege(
    'service_role', 'public.next_patient_id()', 'execute'
  ), 'service_role can''t assign Patient IDs';
  assert has_sequence_privilege(
    'service_role', 'public.patient_number', 'usage, select'
  ), 'service_role can''t use the Patient ID sequence';
  -- Anyone who could call this could sign any Auth user out.
  foreach role in array array['anon', 'authenticated'] loop
    assert not has_function_privilege(
      role, 'public.revoke_patient_sessions(uuid)', 'execute'
    ), role || ' can revoke sessions';
  end loop;
  assert has_function_privilege(
    'service_role', 'public.revoke_patient_sessions(uuid)', 'execute'
  ), 'service_role can''t revoke sessions';
  -- Signed-in users ask which of their Patients are paired; anon can't.
  assert not has_function_privilege(
    'anon', 'public.paired_patient_ids()', 'execute'
  ), 'anon can ask which Patients are paired';
  assert has_function_privilege(
    'authenticated', 'public.paired_patient_ids()', 'execute'
  ), 'authenticated can''t ask which Patients are paired';
  -- Tablets upload runs; anon can't.
  assert not has_function_privilege(
    'anon', 'public.upload_run(jsonb)', 'execute'
  ), 'anon can upload a run';
  assert has_function_privilege(
    'authenticated', 'public.upload_run(jsonb)', 'execute'
  ), 'authenticated can''t upload a run';
end;
$$;

-- Saving a Plan adds a version; an old version is never overwritten.
do $$
declare
  old_version uuid;
  new_version uuid;
  item uuid := '00000000-0000-0000-0000-0000000000b1';
begin
  select id into old_version from public.save_plan(
    'P-001', '{1,2,3,4,5,6,7}',
    jsonb_build_array(jsonb_build_object(
      'id', item, 'exercise', 'Balloon Touch',
      'difficulty_level', 2, 'trials', 20, 'runs', 2
    ))
  );
  -- The next version keeps the item's ID with new settings, and adds one.
  select id into new_version from public.save_plan(
    'P-001', '{1,3,5}',
    jsonb_build_array(
      jsonb_build_object(
        'id', item, 'exercise', 'Balloon Touch',
        'difficulty_level', 3, 'trials', 10, 'runs', 1
      ),
      jsonb_build_object(
        'exercise', 'Balloon Touch',
        'difficulty_level', 4, 'trials', 5, 'runs', 1
      )
    )
  );
  assert (
    select array_agg(position order by position) = '{0,1}'
      and bool_or(id = item)
    from public.plan_items where plan_version_id = new_version
  ), 'the new version''s items are wrong';

  begin
    update public.plan_versions set weekdays = '{1}' where id = old_version;
    assert false, 'updated a Plan version';
  exception when raise_exception then null;
  end;
  begin
    delete from public.plan_versions where id = old_version;
    assert false, 'deleted a Plan version';
  exception when raise_exception then null;
  end;
  begin
    update public.plan_items set difficulty_level = 4
    where plan_version_id = old_version;
    assert false, 'updated a Plan item';
  exception when raise_exception then null;
  end;
  begin
    delete from public.plan_items where plan_version_id = old_version;
    assert false, 'deleted a Plan item';
  exception when raise_exception then null;
  end;
  begin
    insert into public.plan_items
      (plan_version_id, position, exercise, difficulty_level, trials, runs)
    values (old_version, 1, 'Balloon Touch', 1, 5, 1);
    assert false, 'added an item to an old Plan version';
  exception when raise_exception then null;
  end;

  assert (
    select weekdays = '{1,2,3,4,5,6,7}'
    from public.plan_versions where id = old_version
  ), 'the old version changed';
  assert (
    select count(*) = 1
      and bool_and((id, position, difficulty_level, trials, runs)
        = (item, 0, 2, 20, 2))
    from public.plan_items where plan_version_id = old_version
  ), 'the old version''s items changed';
  -- Items that aren't an array save nothing.
  begin
    perform public.save_plan('P-001', '{1}', null);
    assert false, 'saved a Plan with null items';
  exception when raise_exception then null;
  end;
  begin
    perform public.save_plan('P-001', '{1}', '{"exercise": "x"}');
    assert false, 'saved a Plan with items that aren''t an array';
  exception when raise_exception then null;
  end;
  -- A version can't be dated before the newest one.
  begin
    insert into public.plan_versions (patient_id, weekdays, effective_from)
    values ('P-001', '{1}', '2026-01-01T00:00:00Z');
    assert false, 'saved a backdated Plan version';
  exception when raise_exception then null;
  end;
  assert (select count(*) from public.plan_versions) = 2;
end;
$$;

-- A tablet row inserts unchanged: drift's column names and its stored
-- values (ISO 8601 text with microseconds; local times with " -06:00"
-- after a space, UTC ones with Z; enums by name).
insert into public.sessions (id, patient_id, started_at, ended_at) values
  ('s1', 'P-001', '2026-12-08T09:12:00.123456 -06:00',
   '2026-12-08T09:13:04.000001 -06:00');
insert into public.exercise_runs
  (id, session_id, exercise, difficulty_level, balloon_count, area_width,
   area_height, started_at, ended_at, outcome)
values
  ('r1', 's1', 'Balloon Touch', 2, 20, 1280.0, 712.5,
   '2026-12-08T09:12:00.123456 -06:00', '2026-12-08T09:13:04.000001 -06:00',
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
  assert (select ended_at from public.sessions where id = 's1')
    = '2026-12-08T15:13:04.000001Z'::timestamptz, 'lost microseconds';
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
