-- plpgsql, so the body is not checked at creation: CI's Postgres has no auth.sessions.
-- Signs a Patient's tablet out: deletes the Auth user's sessions (their refresh
-- tokens go with them), so the tablet cannot renew. Called by the reset-PIN
-- Edge Function (service role). shortcut: a JWT already issued stays valid
-- until it expires (an hour by default); upgrade if that window matters.
create function public.revoke_patient_sessions(user_id uuid) returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  delete from auth.sessions where auth.sessions.user_id = revoke_patient_sessions.user_id;
end;
$$;

revoke all on function public.revoke_patient_sessions(uuid) from public, anon, authenticated;
grant execute on function public.revoke_patient_sessions(uuid) to service_role;
