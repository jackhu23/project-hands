-- Row Level Security (issue #53, ADR 0003): the system's security boundary.
-- Two kinds of signed-in user share the `authenticated` role: an OT, who owns
-- Patients, and a paired tablet, whose Auth user is its Patient's auth_user_id.
-- Grants say which columns and operations exist at all; policies say which
-- rows. Anything with no grant or no policy is refused. The service role
-- bypasses all of this (create-Patient, pairing).

-- Start from nothing, then grant back only what the apps need.
revoke all on all tables in schema public from anon, authenticated;
-- And for tables later migrations add, which Supabase would otherwise open up.
alter default privileges in schema public revoke all on tables from anon, authenticated;
-- PUBLIC's EXECUTE is a database-wide default, so it can't be revoked per schema.
alter default privileges revoke execute on functions from public;
alter default privileges in schema public revoke execute on functions from anon;

-- Helpers that read the ownership tables as their owner, so a policy on one
-- table can look at another without the two policies recursing.
create function public.is_my_patient(pid text) returns boolean
language sql stable security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.patients p
    join public.ots o on o.id = p.ot_id
    where p.id = pid and o.auth_user_id = (select auth.uid())
  );
$$;

create function public.is_this_tablet(pid text) returns boolean
language sql stable security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.patients
    where id = pid and auth_user_id = (select auth.uid())
  );
$$;

create function public.can_read_patient(pid text) returns boolean
language sql stable security definer
set search_path = ''
as $$
  select public.is_my_patient(pid) or public.is_this_tablet(pid);
$$;

-- The OT a paired tablet belongs to.
create function public.my_tablets_ot_id() returns uuid
language sql stable security definer
set search_path = ''
as $$
  select ot_id from public.patients where auth_user_id = (select auth.uid());
$$;

-- Photo folders in Storage: a Patient's is named by their ID, an OT's by theirs.
create function public.is_my_ot_folder(folder text) returns boolean
language sql stable security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.ots
    where id::text = folder and auth_user_id = (select auth.uid())
  );
$$;

create function public.can_read_ot_folder(folder text) returns boolean
language sql stable security definer
set search_path = ''
as $$
  select public.is_my_ot_folder(folder) or exists (
    select 1 from public.ots
    where id::text = folder and id = public.my_tablets_ot_id()
  );
$$;

-- The Clinic of the OT, or of the tablet's OT.
create function public.my_clinic_ids() returns setof uuid
language sql stable security definer
set search_path = ''
as $$
  select o.clinic_id from public.ots o
  where o.auth_user_id = (select auth.uid()) or o.id = public.my_tablets_ot_id();
$$;

revoke all on function
  public.is_my_patient(text), public.is_this_tablet(text),
  public.can_read_patient(text), public.my_tablets_ot_id(),
  public.my_clinic_ids(), public.save_plan(text, integer[], jsonb),
  public.is_my_ot_folder(text), public.can_read_ot_folder(text)
from public, anon;
grant execute on function
  public.is_my_patient(text), public.is_this_tablet(text),
  public.can_read_patient(text), public.my_tablets_ot_id(),
  public.my_clinic_ids(), public.save_plan(text, integer[], jsonb),
  public.is_my_ot_folder(text), public.can_read_ot_folder(text)
to authenticated;
grant execute on function public.save_plan(text, integer[], jsonb) to service_role;

-- What the OT sets.

grant select on public.clinics to authenticated;
create policy clinics_read on public.clinics for select to authenticated
using (id in (select public.my_clinic_ids()));

-- A photo lives in its owner's folder of the photos bucket, never another's.
alter table public.ots add constraint ots_photo_in_own_folder
check (photo_path is null or photo_path like id::text || '/%');
alter table public.patient_profiles add constraint profiles_photo_in_own_folder
check (photo_path is null or photo_path like patient_id || '/%');

grant select on public.ots to authenticated;
grant update (full_name, credentials, phone, email, photo_path)
on public.ots to authenticated;
create policy ots_read on public.ots for select to authenticated
using (auth_user_id = (select auth.uid()) or id = public.my_tablets_ot_id());
create policy ots_update on public.ots for update to authenticated
using (auth_user_id = (select auth.uid()))
with check (auth_user_id = (select auth.uid()));

-- Patients and setup PINs are created by the service role only.
grant select on public.patients to authenticated;
create policy patients_read on public.patients for select to authenticated
using (public.can_read_patient(id));

grant select on public.setup_pins to authenticated;
create policy setup_pins_read on public.setup_pins for select to authenticated
using (public.is_my_patient(patient_id));

grant select, insert on public.patient_profiles to authenticated;
grant update (full_name, first_name, birthday, start_date, photo_path, photo_changed_at)
on public.patient_profiles to authenticated;
create policy profiles_read on public.patient_profiles for select to authenticated
using (public.can_read_patient(patient_id));
create policy profiles_insert on public.patient_profiles for insert to authenticated
with check (public.is_my_patient(patient_id));
create policy profiles_update on public.patient_profiles for update to authenticated
using (public.can_read_patient(patient_id))
with check (public.can_read_patient(patient_id));

-- A tablet may change only the photo of the profile it can read, and nobody
-- may date a photo change in the future (the latest change wins): a date
-- ahead of the server's clock, as from a tablet with a fast clock, is
-- stored as now() rather than refused, so an upload never stalls on it.
create function public.refuse_tablet_profile_edit() returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if new.photo_changed_at > now()
    and (tg_op = 'INSERT' or new.photo_changed_at is distinct from old.photo_changed_at)
  then
    new.photo_changed_at := now();
  end if;
  if tg_op = 'UPDATE' and public.is_this_tablet(old.patient_id)
    and (to_jsonb(new) - 'photo_path' - 'photo_changed_at')
      is distinct from (to_jsonb(old) - 'photo_path' - 'photo_changed_at')
  then
    raise exception 'A tablet may change only its Patient''s photo';
  end if;
  return new;
end;
$$;

create trigger profiles_tablet_photo_only
before insert or update on public.patient_profiles
for each row execute function public.refuse_tablet_profile_edit();

-- Plan versions and items are append-only (triggers in the schema migration).
grant select, insert on public.plan_versions, public.plan_items to authenticated;
create policy plan_versions_read on public.plan_versions for select to authenticated
using (public.can_read_patient(patient_id));
create policy plan_versions_insert on public.plan_versions for insert to authenticated
with check (public.is_my_patient(patient_id));
-- A version is visible only to those who can read its Patient, so the
-- subqueries below inherit that.
create policy plan_items_read on public.plan_items for select to authenticated
using (exists (select 1 from public.plan_versions v where v.id = plan_version_id));
create policy plan_items_insert on public.plan_items for insert to authenticated
with check (exists (
  select 1 from public.plan_versions v
  where v.id = plan_version_id and public.is_my_patient(v.patient_id)
));

grant select, insert on public.ot_notes to authenticated;
grant update (text, updated_at) on public.ot_notes to authenticated;
create policy ot_notes_read on public.ot_notes for select to authenticated
using (public.can_read_patient(patient_id));
create policy ot_notes_insert on public.ot_notes for insert to authenticated
with check (public.is_my_patient(patient_id));
create policy ot_notes_update on public.ot_notes for update to authenticated
using (public.is_my_patient(patient_id))
with check (public.is_my_patient(patient_id));

grant select, insert, delete on public.next_appointments to authenticated;
grant update (starts_at) on public.next_appointments to authenticated;
create policy appointments_read on public.next_appointments for select to authenticated
using (public.can_read_patient(patient_id));
create policy appointments_insert on public.next_appointments for insert to authenticated
with check (public.is_my_patient(patient_id));
create policy appointments_update on public.next_appointments for update to authenticated
using (public.is_my_patient(patient_id))
with check (public.is_my_patient(patient_id));
create policy appointments_delete on public.next_appointments for delete to authenticated
using (public.is_my_patient(patient_id));

-- Recorded data: the tablet inserts its own and nobody changes it (there is
-- no update or delete grant). The OT and the tablet read it; a row is
-- readable when its parent is, as the subqueries run under the same policies.

grant select, insert on
  public.sessions, public.exercise_runs, public.trials, public.pauses,
  public.actions, public.touch_samples
to authenticated;
grant select on public.patient_last_active to authenticated;

create policy sessions_read on public.sessions for select to authenticated
using (public.can_read_patient(patient_id));
create policy sessions_insert on public.sessions for insert to authenticated
with check (public.is_this_tablet(patient_id));

create policy runs_read on public.exercise_runs for select to authenticated
using (exists (select 1 from public.sessions s where s.id = session_id));
create policy runs_insert on public.exercise_runs for insert to authenticated
with check (exists (
  select 1 from public.sessions s
  where s.id = session_id and public.is_this_tablet(s.patient_id)
));

create policy trials_read on public.trials for select to authenticated
using (exists (select 1 from public.exercise_runs r where r.id = exercise_run_id));
create policy trials_insert on public.trials for insert to authenticated
with check (exists (
  select 1 from public.exercise_runs r join public.sessions s on s.id = r.session_id
  where r.id = exercise_run_id and public.is_this_tablet(s.patient_id)
));

create policy pauses_read on public.pauses for select to authenticated
using (exists (select 1 from public.exercise_runs r where r.id = exercise_run_id));
create policy pauses_insert on public.pauses for insert to authenticated
with check (exists (
  select 1 from public.exercise_runs r join public.sessions s on s.id = r.session_id
  where r.id = exercise_run_id and public.is_this_tablet(s.patient_id)
));

create policy actions_read on public.actions for select to authenticated
using (exists (select 1 from public.trials t where t.id = trial_id));
create policy actions_insert on public.actions for insert to authenticated
with check (exists (
  select 1 from public.trials t
  join public.exercise_runs r on r.id = t.exercise_run_id
  join public.sessions s on s.id = r.session_id
  where t.id = trial_id and public.is_this_tablet(s.patient_id)
));

create policy touch_samples_read on public.touch_samples for select to authenticated
using (exists (select 1 from public.actions a where a.id = action_id));
create policy touch_samples_insert on public.touch_samples for insert to authenticated
with check (exists (
  select 1 from public.actions a
  join public.trials t on t.id = a.trial_id
  join public.exercise_runs r on r.id = t.exercise_run_id
  join public.sessions s on s.id = r.session_id
  where a.id = action_id and public.is_this_tablet(s.patient_id)
));

-- Photos (the private photos bucket), by folder: P-xxx/... for a Patient, and
-- the OT's id/... for an OT. The OT and the Patient's tablet read both
-- (the tablet shows its OT's photo); each writes only their own.
create policy photos_read on storage.objects for select to authenticated
using (bucket_id = 'photos' and (
  public.can_read_patient(split_part(name, '/', 1))
  or public.can_read_ot_folder(split_part(name, '/', 1))
));
create policy photos_insert on storage.objects for insert to authenticated
with check (bucket_id = 'photos' and (
  public.is_this_tablet(split_part(name, '/', 1))
  or public.is_my_patient(split_part(name, '/', 1))
  or public.is_my_ot_folder(split_part(name, '/', 1))
));
create policy photos_update on storage.objects for update to authenticated
using (bucket_id = 'photos' and (
  public.is_this_tablet(split_part(name, '/', 1))
  or public.is_my_patient(split_part(name, '/', 1))
  or public.is_my_ot_folder(split_part(name, '/', 1))
))
with check (bucket_id = 'photos' and (
  public.is_this_tablet(split_part(name, '/', 1))
  or public.is_my_patient(split_part(name, '/', 1))
  or public.is_my_ot_folder(split_part(name, '/', 1))
));
create policy photos_delete on storage.objects for delete to authenticated
using (bucket_id = 'photos' and (
  public.is_this_tablet(split_part(name, '/', 1))
  or public.is_my_patient(split_part(name, '/', 1))
  or public.is_my_ot_folder(split_part(name, '/', 1))
));
