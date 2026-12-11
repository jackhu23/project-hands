-- Checks Row Level Security (issue #53, ADR 0003) as the roles the API uses.
-- Synthetic data only, rolled back at the end, so it can also run against the
-- hosted project (as the postgres role): psql -v ON_ERROR_STOP=1 -f rls_test.sql
-- It uses Patient IDs P-901 and P-902 so they can't clash with demo data.
begin;

-- Helpers run as the caller (not definer), so they see what the API would.
create schema rls_test;
grant usage on schema rls_test to anon, authenticated;

-- Acts as the Auth user the API would: both settings, since older images'
-- auth.uid() reads the first and newer ones the second.
create function rls_test.sign_in(uid text) returns void
language plpgsql
as $$
begin
  perform set_config('request.jwt.claim.sub', uid, true);
  perform set_config('request.jwt.claims',
    format('{"sub":"%s","role":"authenticated"}', uid), true);
  set local role authenticated;
end;
$$;

-- Rows a statement changed or returned; 0 when it was refused.
create function rls_test.affected(sql text) returns bigint
language plpgsql
as $$
declare n bigint;
begin
  execute sql;
  get diagnostics n = row_count;
  return n;
exception when insufficient_privilege or raise_exception or check_violation then
  return 0;
end;
$$;

-- How many rows of each table the caller can see.
create function rls_test.counts() returns jsonb
language plpgsql
as $$
declare
  t text;
  n bigint;
  result jsonb := '{}';
begin
  foreach t in array array[
    'clinics', 'ots', 'patients', 'setup_pins', 'patient_profiles',
    'plan_versions', 'plan_items', 'ot_notes', 'next_appointments',
    'sessions', 'exercise_runs', 'trials', 'pauses', 'actions',
    'touch_samples', 'patient_last_active'
  ] loop
    execute format('select count(*) from public.%I', t) into n;
    result := result || jsonb_build_object(t, n);
  end loop;
  return result;
end;
$$;

-- Every table, one row per Patient, so a count of 1 means "only mine".
create function rls_test.mine_only(setup_pins int default 1)
returns jsonb language sql as $$
  select jsonb_build_object(
    'clinics', 1, 'ots', 1, 'patients', 1, 'setup_pins', setup_pins,
    'patient_profiles', 1, 'plan_versions', 1, 'plan_items', 1, 'ot_notes', 1,
    'next_appointments', 1, 'sessions', 1, 'exercise_runs', 1, 'trials', 1,
    'pauses', 1, 'actions', 1, 'touch_samples', 1, 'patient_last_active', 1);
$$;

-- New functions give PUBLIC no EXECUTE (migration), so grant the helpers.
grant execute on all functions in schema rls_test to anon, authenticated;

-- Two OTs in one Clinic, each with one Patient and one paired tablet. Every
-- Patient has one row in every table.
insert into auth.users (id) values
  ('aaaaaaaa-0000-0000-0000-000000000001'),  -- OT A
  ('aaaaaaaa-0000-0000-0000-000000000002'),  -- tablet for P-901
  ('bbbbbbbb-0000-0000-0000-000000000001'),  -- OT B
  ('bbbbbbbb-0000-0000-0000-000000000002');  -- tablet for P-902
insert into public.clinics (id, name) values
  ('cccccccc-0000-0000-0000-000000000001', 'Demo Hand Therapy Clinic');
insert into public.ots
  (id, auth_user_id, clinic_id, full_name, credentials, phone, email)
values
  ('aaaaaaaa-0000-0000-0000-000000000011', 'aaaaaaaa-0000-0000-0000-000000000001',
   'cccccccc-0000-0000-0000-000000000001', 'OT A', 'OTR/L', '(000) 555-0101', 'a@example.com'),
  ('bbbbbbbb-0000-0000-0000-000000000011', 'bbbbbbbb-0000-0000-0000-000000000001',
   'cccccccc-0000-0000-0000-000000000001', 'OT B', 'OTR/L', '(000) 555-0102', 'b@example.com');
insert into public.patients (id, ot_id, auth_user_id) values
  ('P-901', 'aaaaaaaa-0000-0000-0000-000000000011', 'aaaaaaaa-0000-0000-0000-000000000002'),
  ('P-902', 'bbbbbbbb-0000-0000-0000-000000000011', 'bbbbbbbb-0000-0000-0000-000000000002');
insert into public.setup_pins (patient_id, pin) values
  ('P-901', '482913'), ('P-902', '739154');
insert into public.patient_profiles
  (patient_id, full_name, first_name, birthday, start_date)
values
  ('P-901', 'Test One', 'Test', '1950-01-01', '2026-10-01'),
  ('P-902', 'Test Two', 'Test', '1951-02-02', '2026-10-02');
insert into public.plan_versions (id, patient_id, weekdays, effective_from) values
  ('aaaaaaaa-0000-0000-0000-0000000000f1', 'P-901', '{1,3,5}', '2026-12-01'),
  ('bbbbbbbb-0000-0000-0000-0000000000f1', 'P-902', '{2,4}', '2026-12-01');
insert into public.plan_items
  (plan_version_id, position, exercise, difficulty_level, trials, runs)
values
  ('aaaaaaaa-0000-0000-0000-0000000000f1', 0, 'balloon_touch', 1, 10, 1),
  ('bbbbbbbb-0000-0000-0000-0000000000f1', 0, 'balloon_touch', 1, 10, 1);
insert into public.ot_notes (patient_id, text) values
  ('P-901', 'Note one'), ('P-902', 'Note two');
insert into public.next_appointments (patient_id, starts_at) values
  ('P-901', '2026-12-20T16:00:00Z'), ('P-902', '2026-12-21T16:00:00Z');

-- The recorded-data chain, once per Patient (suffix 1 for P-901, 2 for P-902).
insert into public.sessions (id, patient_id, started_at, ended_at)
select 's' || n, 'P-90' || n, '2026-12-05T10:00:00Z', '2026-12-05T10:10:00Z'
from generate_series(1, 2) n;
insert into public.exercise_runs
  (id, session_id, exercise, difficulty_level, balloon_count, area_width,
   area_height, started_at, ended_at, outcome)
select 'r' || n, 's' || n, 'balloon_touch', 1, 10, 800, 600,
  '2026-12-05T10:00:00Z', '2026-12-05T10:05:00Z', 'completed'
from generate_series(1, 2) n;
insert into public.trials
  (id, exercise_run_id, number, center_x, center_y, body_width, body_height,
   zone, presented_at, completed_at, status)
select 't' || n, 'r' || n, 1, 100, 100, 50, 60, 1,
  '2026-12-05T10:00:01Z', '2026-12-05T10:00:03Z', 'popped'
from generate_series(1, 2) n;
insert into public.pauses (exercise_run_id, number, paused_at, resumed_at)
select 'r' || n, 1, '2026-12-05T10:01:00Z', '2026-12-05T10:01:05Z'
from generate_series(1, 2) n;
insert into public.actions (id, trial_id, touchdown_at, lift_off_at, outcome)
select 'a' || n, 't' || n, '2026-12-05T10:00:02Z', '2026-12-05T10:00:03Z', 'hit'
from generate_series(1, 2) n;
insert into public.touch_samples
  (action_id, sequence, time, x, y, pressure, kind)
select 'a' || n, 0, '2026-12-05T10:00:02Z', 100, 100, 0.5, 'down'
from generate_series(1, 2) n;

-- Every table is behind Row Level Security, and one added later starts with
-- no access for the API roles.
do $$
declare t text;
begin
  for t in select relname from pg_class
    where relnamespace = 'public'::regnamespace and relkind in ('r', 'p')
      and not relrowsecurity
  loop
    raise exception 'public.% has no Row Level Security', t;
  end loop;
  create table public.rls_test_future ();
  assert not has_table_privilege('authenticated', 'public.rls_test_future', 'select')
    and not has_table_privilege('anon', 'public.rls_test_future', 'select'),
    'a new table is open to the API roles';
  create function public.rls_test_future_fn() returns void language sql as 'select';
  assert not has_function_privilege('anon', 'public.rls_test_future_fn()', 'execute'),
    'a new function is open to anon';
end;
$$;

-- An OT can't read another OT's Patient or any of their data.
do $$
begin
  perform rls_test.sign_in('aaaaaaaa-0000-0000-0000-000000000001');
  assert rls_test.counts() = rls_test.mine_only(), 'OT A sees ' || rls_test.counts()::text;
  assert rls_test.affected($q$select 1 from public.patients where id = 'P-902'$q$) = 0,
    'OT A reads P-902';
  assert rls_test.affected($q$select 1 from public.patient_last_active where patient_id = 'P-902'$q$) = 0,
    'OT A reads P-902 last active';
  reset role;

  perform rls_test.sign_in('bbbbbbbb-0000-0000-0000-000000000001');
  assert rls_test.counts() = rls_test.mine_only(), 'OT B sees ' || rls_test.counts()::text;
  reset role;
end;
$$;

-- Patients with no note, appointment or profile yet, one per OT, and photos.
insert into public.patients (id, ot_id) values
  ('P-903', 'bbbbbbbb-0000-0000-0000-000000000011'),
  ('P-904', 'aaaaaaaa-0000-0000-0000-000000000011'),
  ('P-905', 'aaaaaaaa-0000-0000-0000-000000000011');
insert into storage.objects (bucket_id, name) values
  ('photos', 'P-901/a.jpg'), ('photos', 'P-902/a.jpg'),
  ('photos', 'aaaaaaaa-0000-0000-0000-000000000011/a.jpg'),
  ('photos', 'bbbbbbbb-0000-0000-0000-000000000011/a.jpg');

-- An OT writes only their own Patients' data and their own details.
do $$
begin
  perform rls_test.sign_in('aaaaaaaa-0000-0000-0000-000000000001');
  -- Own work succeeds.
  assert rls_test.affected($q$update public.ots set phone = '(000) 555-0199'$q$) = 1,
    'OT A can''t edit their own details';
  assert rls_test.affected($q$update public.ot_notes set text = 'New' where patient_id = 'P-901'$q$) = 1,
    'OT A can''t edit their Patient''s note';
  assert rls_test.affected($q$update public.next_appointments set starts_at = now() where patient_id = 'P-901'$q$) = 1,
    'OT A can''t edit their Patient''s appointment';
  assert rls_test.affected($q$update public.patient_profiles set first_name = 'Tess' where patient_id = 'P-901'$q$) = 1,
    'OT A can''t edit their Patient''s profile';
  assert rls_test.affected($q$select public.save_plan('P-901', '{1}', '[{"exercise":"balloon_touch","difficulty_level":2,"trials":5,"runs":1}]')$q$) = 1,
    'OT A can''t save their Patient''s Plan';
  -- Another OT's Patient, and fields an OT doesn't own, are refused.
  assert rls_test.affected($q$update public.ots set phone = 'x' where id = 'bbbbbbbb-0000-0000-0000-000000000011'$q$) = 0,
    'OT A edits OT B';
  assert rls_test.affected($q$update public.ots set clinic_id = gen_random_uuid()$q$) = 0,
    'OT A moves clinic';
  assert rls_test.affected($q$update public.clinics set name = 'x'$q$) = 0, 'OT A edits the Clinic';
  assert rls_test.affected($q$update public.ot_notes set text = 'x' where patient_id = 'P-902'$q$) = 0,
    'OT A edits P-902 note';
  assert rls_test.affected($q$delete from public.next_appointments where patient_id = 'P-902'$q$) = 0,
    'OT A deletes P-902 appointment';
  assert rls_test.affected($q$update public.patient_profiles set first_name = 'x' where patient_id = 'P-902'$q$) = 0,
    'OT A edits P-902 profile';
  assert rls_test.affected($q$select public.save_plan('P-902', '{1}', '[]')$q$) = 0,
    'OT A saves P-902 Plan';
  assert rls_test.affected($q$insert into public.plan_items (plan_version_id, position, exercise, difficulty_level, trials, runs) values ('bbbbbbbb-0000-0000-0000-0000000000f1', 1, 'balloon_touch', 1, 1, 1)$q$) = 0,
    'OT A adds an item to P-902 Plan';
  assert rls_test.affected($q$insert into public.ot_notes (patient_id, text) values ('P-903', 'x')$q$) = 0,
    'OT A adds a note for P-903';
  assert rls_test.affected($q$insert into public.next_appointments (patient_id, starts_at) values ('P-903', now())$q$) = 0,
    'OT A adds an appointment for P-903';
  assert rls_test.affected($q$insert into public.patient_profiles (patient_id, full_name, first_name, birthday, start_date) values ('P-903', 'x', 'x', '1950-01-01', '2026-10-01')$q$) = 0,
    'OT A adds a profile for P-903';
  assert rls_test.affected($q$insert into public.ot_notes (patient_id, text) values ('P-904', 'x')$q$) = 1,
    'OT A can''t add a note for their Patient';
  assert rls_test.affected($q$insert into public.next_appointments (patient_id, starts_at) values ('P-904', now())$q$) = 1,
    'OT A can''t add an appointment for their Patient';
  assert rls_test.affected($q$insert into public.patient_profiles (patient_id, full_name, first_name, birthday, start_date) values ('P-904', 'x', 'x', '1950-01-01', '2026-10-01')$q$) = 1,
    'OT A can''t add a profile for their Patient';
  assert rls_test.affected($q$delete from public.next_appointments where patient_id = 'P-904'$q$) = 1,
    'OT A can''t delete their Patient''s appointment';
  -- A photo change dated ahead of the server is stored as now(), on insert too.
  assert rls_test.affected($q$insert into public.patient_profiles (patient_id, full_name, first_name, birthday, start_date, photo_path, photo_changed_at) values ('P-905', 'x', 'x', '1950-01-01', '2026-10-01', 'P-905/x.jpg', now() + interval '1 day')$q$) = 1,
    'OT A can''t add a profile with a photo';
  assert (select photo_changed_at from public.patient_profiles where patient_id = 'P-905') <= now(),
    'OT A dated a photo in the future';
  -- A photo path stays in its owner's folder.
  assert rls_test.affected($q$update public.patient_profiles set photo_path = 'P-902/x.jpg' where patient_id = 'P-901'$q$) = 0,
    'OT A points P-901 at P-902''s photo';
  assert rls_test.affected($q$update public.ots set photo_path = 'bbbbbbbb-0000-0000-0000-000000000011/x.jpg'$q$) = 0,
    'OT A points at OT B''s photo';
  assert rls_test.affected($q$update public.ots set photo_path = 'aaaaaaaa-0000-0000-0000-000000000011/me.jpg'$q$) = 1,
    'OT A can''t set their own photo';
  -- Photos in Storage.
  assert (select count(*) from storage.objects where bucket_id = 'photos') = 2,
    'OT A sees photos they shouldn''t';
  assert rls_test.affected($q$insert into storage.objects (bucket_id, name) values ('photos', 'P-901/new.jpg')$q$) = 1,
    'OT A can''t upload their Patient''s photo';
  assert rls_test.affected($q$insert into storage.objects (bucket_id, name) values ('photos', 'aaaaaaaa-0000-0000-0000-000000000011/new.jpg')$q$) = 1,
    'OT A can''t upload their own photo';
  assert rls_test.affected($q$insert into storage.objects (bucket_id, name) values ('photos', 'P-902/new.jpg')$q$) = 0,
    'OT A uploads P-902''s photo';
  assert rls_test.affected($q$insert into storage.objects (bucket_id, name) values ('photos', 'bbbbbbbb-0000-0000-0000-000000000011/new.jpg')$q$) = 0,
    'OT A uploads OT B''s photo';
  assert rls_test.affected($q$insert into storage.objects (bucket_id, name) values ('other', 'P-901/new.jpg')$q$) = 0,
    'OT A writes outside the photos bucket';
  assert rls_test.affected($q$delete from storage.objects where name like 'P-902/%'$q$) = 0,
    'OT A deletes P-902''s photo';
  assert rls_test.affected($q$update storage.objects set name = 'P-902/m.jpg' where name = 'P-901/a.jpg'$q$) = 0,
    'OT A moves a photo into P-902''s folder';
  assert rls_test.affected($q$update storage.objects set name = 'bbbbbbbb-0000-0000-0000-000000000011/m.jpg' where name = 'P-901/a.jpg'$q$) = 0,
    'OT A moves a photo into OT B''s folder';
  assert rls_test.affected($q$update storage.objects set name = 'P-901/b.jpg' where name = 'P-901/a.jpg'$q$) = 1,
    'OT A can''t rename a photo in their Patient''s folder';
  -- Patients and their IDs are the create-Patient function's job.
  assert rls_test.affected($q$insert into public.patients (id, ot_id) values ('P-903', 'aaaaaaaa-0000-0000-0000-000000000011')$q$) = 0,
    'OT A inserts a Patient';
  assert rls_test.affected($q$update public.patients set ot_id = 'bbbbbbbb-0000-0000-0000-000000000011'$q$) = 0,
    'OT A reassigns a Patient';
  assert rls_test.affected($q$update public.setup_pins set pin = '111111'$q$) = 0, 'OT A changes a PIN';
  -- Recorded data is the tablet's.
  assert rls_test.affected($q$insert into public.sessions (id, patient_id, started_at) values ('s9', 'P-901', now())$q$) = 0,
    'OT A records a Session';
  reset role;
end;
$$;

-- A tablet for P-901 reads only P-901's Patient, profile, Plan, OT note,
-- appointment, OT details, its Clinic and its own recorded data, and can't
-- read the setup PIN.
do $$
begin
  perform rls_test.sign_in('aaaaaaaa-0000-0000-0000-000000000002');
  -- P-901 has a second Plan version, saved by OT A above.
  assert rls_test.counts() = rls_test.mine_only(setup_pins => 0)
    || '{"plan_versions": 2, "plan_items": 2}', 'tablet 1 sees ' || rls_test.counts()::text;
  assert rls_test.affected($q$select 1 from public.ots where id = 'bbbbbbbb-0000-0000-0000-000000000011'$q$) = 0,
    'tablet 1 reads OT B';
  -- Its own photo, its OT's photo, and OT A's upload above; not P-902's or OT B's.
  assert (select count(*) from storage.objects where bucket_id = 'photos') = 4,
    'tablet 1 sees photos it shouldn''t';
  assert rls_test.affected($q$select 1 from storage.objects where name like 'P-902/%' or name like 'bbbbbbbb%'$q$) = 0,
    'tablet 1 reads P-902''s or OT B''s photo';
  reset role;

  perform rls_test.sign_in('bbbbbbbb-0000-0000-0000-000000000002');
  assert rls_test.counts() = rls_test.mine_only(setup_pins => 0), 'tablet 2 sees ' || rls_test.counts()::text;
  assert rls_test.affected($q$select 1 from public.patients where id = 'P-901'$q$) = 0,
    'tablet 2 reads P-901';
  assert rls_test.affected($q$select 1 from storage.objects where name like 'P-901/%' or name like 'aaaaaaaa%'$q$) = 0,
    'tablet 2 reads P-901''s or OT A''s photo';
  reset role;
end;
$$;

-- A tablet for P-901 can't write anything of P-902's.
do $$
begin
  perform rls_test.sign_in('aaaaaaaa-0000-0000-0000-000000000002');
  assert rls_test.affected($q$update public.patient_profiles set photo_path = 'P-902/x.jpg' where patient_id = 'P-902'$q$) = 0,
    'tablet 1 changes P-902 photo';
  assert rls_test.affected($q$insert into public.sessions (id, patient_id, started_at) values ('s9', 'P-902', now())$q$) = 0,
    'tablet 1 records a Session for P-902';
  assert rls_test.affected($q$insert into public.exercise_runs (id, session_id, exercise, difficulty_level, balloon_count, area_width, area_height, started_at) values ('r9', 's2', 'balloon_touch', 1, 1, 1, 1, now())$q$) = 0,
    'tablet 1 adds a run to P-902 Session';
  assert rls_test.affected($q$insert into public.trials (id, exercise_run_id, number, center_x, center_y, body_width, body_height, zone, presented_at, status) values ('t9', 'r2', 2, 1, 1, 1, 1, 1, now(), 'x')$q$) = 0,
    'tablet 1 adds a Trial to P-902 run';
  assert rls_test.affected($q$insert into public.pauses (exercise_run_id, number, paused_at) values ('r2', 2, now())$q$) = 0,
    'tablet 1 adds a Pause to P-902 run';
  assert rls_test.affected($q$insert into public.actions (id, trial_id, touchdown_at, lift_off_at, outcome) values ('a9', 't2', now(), now(), 'x')$q$) = 0,
    'tablet 1 adds an Action to P-902 Trial';
  assert rls_test.affected($q$insert into public.touch_samples (action_id, sequence, time, x, y, pressure, kind) values ('a2', 1, now(), 1, 1, 1, 'x')$q$) = 0,
    'tablet 1 adds a Touch Sample to P-902 Action';
  reset role;
end;
$$;

-- A tablet can't change its Plan, OT note, appointment or profile fields
-- other than the photo; it can insert its own recorded data and change its
-- own photo.
do $$
begin
  perform rls_test.sign_in('aaaaaaaa-0000-0000-0000-000000000002');
  assert rls_test.affected($q$insert into public.plan_versions (patient_id, weekdays, effective_from) values ('P-901', '{1}', clock_timestamp())$q$) = 0,
    'tablet adds a Plan version';
  assert rls_test.affected($q$select public.save_plan('P-901', '{1}', '[]')$q$) = 0,
    'tablet saves a Plan';
  -- Into the newest version, so only Row Level Security stands in the way.
  assert rls_test.affected(format($q$insert into public.plan_items (plan_version_id, position, exercise, difficulty_level, trials, runs) values (%L, 1, 'balloon_touch', 1, 1, 1)$q$,
    (select id from public.plan_versions where patient_id = 'P-901' order by effective_from desc limit 1))) = 0,
    'tablet adds a Plan item';
  assert rls_test.affected($q$update public.ot_notes set text = 'x'$q$) = 0, 'tablet edits the OT note';
  assert rls_test.affected($q$insert into public.ot_notes (patient_id, text) values ('P-904', 'x')$q$) = 0,
    'tablet inserts an OT note';
  assert rls_test.affected($q$insert into public.next_appointments (patient_id, starts_at) values ('P-904', now())$q$) = 0,
    'tablet inserts an appointment';
  assert rls_test.affected($q$update public.next_appointments set starts_at = now()$q$) = 0,
    'tablet edits the appointment';
  assert rls_test.affected($q$delete from public.next_appointments$q$) = 0,
    'tablet deletes the appointment';
  assert rls_test.affected($q$update public.ots set phone = 'x'$q$) = 0, 'tablet edits OT details';
  assert rls_test.affected($q$update public.patients set ot_id = ot_id$q$) = 0, 'tablet edits its Patient';
  assert rls_test.affected($q$update public.patient_profiles set full_name = 'x'$q$) = 0, 'tablet edits full_name';
  assert rls_test.affected($q$update public.patient_profiles set first_name = 'x'$q$) = 0, 'tablet edits first_name';
  assert rls_test.affected($q$update public.patient_profiles set birthday = '2000-01-01'$q$) = 0, 'tablet edits birthday';
  assert rls_test.affected($q$update public.patient_profiles set start_date = '2000-01-01'$q$) = 0, 'tablet edits start_date';
  assert rls_test.affected($q$update public.patient_profiles set patient_id = 'P-902'$q$) = 0, 'tablet moves its profile';
  assert rls_test.affected($q$update public.patient_profiles set photo_path = 'P-901/p.jpg', photo_changed_at = now()$q$) = 1,
    'tablet can''t change its photo';
  assert rls_test.affected($q$update public.patient_profiles set photo_path = 'P-901/p.jpg', first_name = 'x'$q$) = 0,
    'tablet edits first_name along with the photo';
  assert rls_test.affected($q$update public.patient_profiles set photo_path = 'P-902/p.jpg'$q$) = 0,
    'tablet points at P-902''s photo';
  assert rls_test.affected($q$update public.patient_profiles set photo_changed_at = now() + interval '1 day'$q$) = 1,
    'tablet with a fast clock is refused';
  assert (select photo_changed_at from public.patient_profiles) <= now(),
    'tablet dated its photo in the future';
  -- Photos in Storage: its own folder only.
  assert rls_test.affected($q$insert into storage.objects (bucket_id, name) values ('photos', 'P-901/t.jpg')$q$) = 1,
    'tablet can''t upload its photo';
  assert rls_test.affected($q$insert into storage.objects (bucket_id, name) values ('photos', 'P-902/t.jpg')$q$) = 0,
    'tablet uploads P-902''s photo';
  assert rls_test.affected($q$insert into storage.objects (bucket_id, name) values ('photos', 'aaaaaaaa-0000-0000-0000-000000000011/t.jpg')$q$) = 0,
    'tablet uploads its OT''s photo';
  assert rls_test.affected($q$delete from storage.objects where name like 'P-902/%' or name like 'aaaaaaaa%'$q$) = 0,
    'tablet deletes photos that aren''t its own';
  assert rls_test.affected($q$update storage.objects set name = 'P-902/m.jpg' where name = 'P-901/t.jpg'$q$) = 0,
    'tablet moves a photo into P-902''s folder';
  assert rls_test.affected($q$update storage.objects set name = 'aaaaaaaa-0000-0000-0000-000000000011/m.jpg' where name = 'P-901/t.jpg'$q$) = 0,
    'tablet moves a photo into its OT''s folder';
  assert rls_test.affected($q$update storage.objects set name = 'P-901/t2.jpg' where name = 'P-901/t.jpg'$q$) = 1,
    'tablet can''t rename its photo';
  -- Its own recorded data goes in.
  assert rls_test.affected($q$insert into public.sessions (id, patient_id, started_at, ended_at) values ('s11', 'P-901', now(), now())$q$) = 1, 'tablet Session';
  assert rls_test.affected($q$insert into public.exercise_runs (id, session_id, exercise, difficulty_level, balloon_count, area_width, area_height, started_at) values ('r11', 's11', 'balloon_touch', 1, 1, 1, 1, now())$q$) = 1, 'tablet Exercise Run';
  assert rls_test.affected($q$insert into public.trials (id, exercise_run_id, number, center_x, center_y, body_width, body_height, zone, presented_at, status) values ('t11', 'r11', 1, 1, 1, 1, 1, 1, now(), 'x')$q$) = 1, 'tablet Trial';
  assert rls_test.affected($q$insert into public.pauses (exercise_run_id, number, paused_at) values ('r11', 1, now())$q$) = 1, 'tablet Pause';
  assert rls_test.affected($q$insert into public.actions (id, trial_id, touchdown_at, lift_off_at, outcome) values ('a11', 't11', now(), now(), 'x')$q$) = 1, 'tablet Action';
  assert rls_test.affected($q$insert into public.touch_samples (action_id, sequence, time, x, y, pressure, kind) values ('a11', 0, now(), 1, 1, 1, 'x')$q$) = 1, 'tablet Touch Sample';
  -- A retried upload is recognised as the same row, not stored twice.
  assert rls_test.affected($q$insert into public.sessions (id, patient_id, started_at) values ('s11', 'P-901', now()) on conflict do nothing$q$) = 0,
    'tablet retry stored a duplicate';
  reset role;
end;
$$;

-- Nobody can update or delete recorded data through the API.
do $$
declare
  t text;
  who text;
begin
  foreach who in array array[
    'aaaaaaaa-0000-0000-0000-000000000001', 'aaaaaaaa-0000-0000-0000-000000000002'
  ] loop
    perform rls_test.sign_in(who);
    foreach t in array array[
      'sessions', 'exercise_runs', 'trials', 'pauses', 'actions', 'touch_samples',
      'plan_versions', 'plan_items'
    ] loop
      assert rls_test.affected(format('delete from public.%I', t)) = 0, who || ' deletes ' || t;
    end loop;
    assert rls_test.affected($q$update public.sessions set ended_at = now()$q$) = 0, who || ' updates sessions';
    assert rls_test.affected($q$update public.exercise_runs set outcome = 'x'$q$) = 0, who || ' updates runs';
    assert rls_test.affected($q$update public.trials set status = 'x'$q$) = 0, who || ' updates Trials';
    assert rls_test.affected($q$update public.pauses set resumed_at = now()$q$) = 0, who || ' updates Pauses';
    assert rls_test.affected($q$update public.actions set outcome = 'x'$q$) = 0, who || ' updates Actions';
    assert rls_test.affected($q$update public.touch_samples set x = 0$q$) = 0, who || ' updates Touch Samples';
    reset role;
  end loop;
end;
$$;

-- The visitor with no sign-in reaches nothing.
do $$
declare t text;
begin
  set local role anon;
  foreach t in array array[
    'clinics', 'ots', 'patients', 'setup_pins', 'patient_profiles',
    'plan_versions', 'plan_items', 'ot_notes', 'next_appointments',
    'sessions', 'exercise_runs', 'trials', 'pauses', 'actions',
    'touch_samples', 'patient_last_active'
  ] loop
    assert rls_test.affected(format('select 1 from public.%I', t)) = 0, 'anon reads ' || t;
  end loop;
  assert rls_test.affected($q$select public.save_plan('P-901', '{1}', '[]')$q$) = 0, 'anon saves a Plan';
  assert rls_test.affected($q$select 1 from storage.objects$q$) = 0, 'anon reads photos';
  assert rls_test.affected($q$insert into storage.objects (bucket_id, name) values ('photos', 'P-901/anon.jpg')$q$) = 0,
    'anon uploads a photo';
  reset role;
end;
$$;

-- Nothing the refused writes tried to change has changed.
do $$
begin
  assert (select text from public.ot_notes where patient_id = 'P-902') = 'Note two';
  assert (select first_name from public.patient_profiles where patient_id = 'P-902') = 'Test';
  assert (select photo_path from public.patient_profiles where patient_id = 'P-902') is null;
  assert (select first_name from public.patient_profiles where patient_id = 'P-901') = 'Tess';
  assert (select count(*) from public.sessions) = 3;
  assert (select count(*) from public.plan_versions) = 3;  -- 2 fixtures + OT A's save_plan
  assert (select count(*) from public.next_appointments) = 2;
  assert (select count(*) from storage.objects where name like 'P-902/%') = 1;
end;
$$;

-- upload_run: a tablet uploads its own run whole, a repeat adds nothing, and
-- a run that touches another Patient's data is refused as a whole.
do $$
declare
  run jsonb := jsonb_build_object(
    'session', jsonb_build_object('id', 's9', 'patient_id', 'P-901',
      'started_at', '2026-12-06T10:00:00Z', 'ended_at', null),
    'run', jsonb_build_object('id', 'r9', 'session_id', 's9',
      'exercise', 'balloon_touch', 'difficulty_level', 1, 'balloon_count', 1,
      'area_width', 800, 'area_height', 600,
      'started_at', '2026-12-06T10:00:00Z', 'ended_at', '2026-12-06T10:05:00Z',
      'outcome', 'completed'),
    'trials', jsonb_build_array(jsonb_build_object('id', 't9',
      'exercise_run_id', 'r9', 'number', 1, 'center_x', 1, 'center_y', 1,
      'body_width', 1, 'body_height', 1, 'zone', 1,
      'presented_at', '2026-12-06T10:00:01Z', 'completed_at', null,
      'status', 'popped')),
    'pauses', '[]'::jsonb,
    'actions', jsonb_build_array(jsonb_build_object('id', 'a9',
      'trial_id', 't9', 'touchdown_at', '2026-12-06T10:00:02Z',
      'lift_off_at', '2026-12-06T10:00:03Z', 'outcome', 'hit')),
    'touch_samples', jsonb_build_array(jsonb_build_object('action_id', 'a9',
      'sequence', 0, 'time', '2026-12-06T10:00:02.000001Z', 'x', 1, 'y', 1,
      'pressure', 0.5, 'kind', 'down')));
  -- A new Session of its own, but a Trial added to P-902's run.
  mixed jsonb := jsonb_set(jsonb_set(run, '{session,id}', '"s8"'),
    '{trials,0}', (run #> '{trials,0}') || '{"id": "t8", "exercise_run_id": "r2"}');
begin
  perform rls_test.sign_in('aaaaaaaa-0000-0000-0000-000000000002');
  assert rls_test.affected(format('select public.upload_run(%L)', run)) = 1,
    'tablet 1 can''t upload its run';
  assert rls_test.affected(format('select public.upload_run(%L)', run)) = 1,
    'tablet 1 can''t upload its run again';
  assert rls_test.affected(format('select public.upload_run(%L)', mixed)) = 0,
    'tablet 1 adds a Trial to P-902''s run';
  assert rls_test.affected(format('select public.upload_run(%L)', jsonb_set(jsonb_set(
    jsonb_set(run, '{session,id}', '"s5"'), '{run,id}', '"r5"'),
    '{run,outcome}', 'null'))) = 0,
    'tablet 1 uploads a run that hasn''t ended';
  reset role;
  perform rls_test.sign_in('bbbbbbbb-0000-0000-0000-000000000002');
  assert rls_test.affected(format('select public.upload_run(%L)',
    jsonb_set(jsonb_set(run, '{session,id}', '"s7"'), '{run,id}', '"r7"'))) = 0,
    'tablet 2 uploads a run for P-901';
  reset role;
  perform rls_test.sign_in('aaaaaaaa-0000-0000-0000-000000000001');
  assert rls_test.affected(format('select public.upload_run(%L)',
    jsonb_set(jsonb_set(run, '{session,id}', '"s6"'), '{run,id}', '"r6"'))) = 0,
    'OT A uploads a run';
  reset role;
  assert (select count(*) from public.sessions where id in ('s5', 's6', 's7', 's8', 's9')) = 1,
    'a refused upload left a Session behind';
  assert (select count(*) from public.exercise_runs where id = 'r9') = 1;
  assert (select count(*) from public.trials where id in ('t8', 't9')) = 1;
  assert (select count(*) from public.actions where id = 'a9') = 1;
  assert (select time from public.touch_samples where action_id = 'a9')
    = '2026-12-06T10:00:02.000001Z'::timestamptz, 'Touch Sample not stored whole';
end;
$$;

rollback;
