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
