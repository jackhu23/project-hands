-- Which Patients have a paired tablet, for the OT web app's "Not paired yet".
-- Pairing signs the tablet in as the Patient's Auth user, so a Patient is
-- paired while that user has a session: un-pairing signs out everywhere and
-- a PIN reset deletes the sessions (revoke_patient_sessions).
-- plpgsql, so the body is not checked at creation: CI's Postgres has no auth.sessions.
create function public.paired_patient_ids() returns setof text
language plpgsql stable security definer
set search_path = ''
as $$
begin
  -- Only Patients the caller may read; the helper sees the caller's JWT.
  return query
  select p.id from public.patients p
  where public.can_read_patient(p.id)
    and exists (select 1 from auth.sessions s where s.user_id = p.auth_user_id);
end;
$$;

revoke all on function public.paired_patient_ids() from public, anon;
grant execute on function public.paired_patient_ids() to authenticated;

-- Uploads one ended Exercise Run with everything recorded in it in one
-- transaction, so the cloud has a run whole or not at all. `recorded` holds
-- the rows as their tables' columns: {session, run, trials, pauses, actions,
-- touch_samples}, the last four arrays. Rows already there are skipped, so a
-- repeat is a no-op. Runs as the caller, so Row Level Security applies and
-- one refused row fails the whole upload.
create function public.upload_run(recorded jsonb) returns void
language plpgsql
set search_path = ''
as $$
begin
  -- An unfinished copy would make the ended one a skipped repeat.
  if recorded #>> '{run,outcome}' is null then
    raise exception 'Only an ended Exercise Run is uploaded';
  end if;
  insert into public.sessions
  select * from jsonb_populate_record(null::public.sessions, recorded -> 'session')
  on conflict do nothing;
  insert into public.exercise_runs
  select * from jsonb_populate_record(null::public.exercise_runs, recorded -> 'run')
  on conflict do nothing;
  insert into public.trials
  select * from jsonb_populate_recordset(null::public.trials, recorded -> 'trials')
  on conflict do nothing;
  insert into public.pauses
  select * from jsonb_populate_recordset(null::public.pauses, recorded -> 'pauses')
  on conflict do nothing;
  insert into public.actions
  select * from jsonb_populate_recordset(null::public.actions, recorded -> 'actions')
  on conflict do nothing;
  insert into public.touch_samples
  select * from jsonb_populate_recordset(
    null::public.touch_samples, recorded -> 'touch_samples')
  on conflict do nothing;
end;
$$;

revoke all on function public.upload_run(jsonb) from public, anon;
grant execute on function public.upload_run(jsonb) to authenticated;
