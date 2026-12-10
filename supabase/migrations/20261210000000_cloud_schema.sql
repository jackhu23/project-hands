-- The cloud schema (PRD 0006, ADR 0003). Names follow CONTEXT.md.
-- Row Level Security is on for every table and has no policies yet, so the
-- API can reach nothing until the policies from issue #53 are added.
-- Timestamps keep only the instant, not the Patient's offset; the web app
-- reads Patient-local days in the browser's time zone. shortcut: right while
-- OTs and Patients are in one town (the demo); add patients.time_zone when
-- they can be in different zones.

-- What the OT web app writes.

create table public.clinics (
  id uuid not null default gen_random_uuid(),
  name text not null,
  primary key (id)
);

create table public.ots (
  id uuid not null default gen_random_uuid(),
  auth_user_id uuid not null unique references auth.users (id),
  clinic_id uuid not null references public.clinics (id),
  full_name text not null,
  credentials text not null,
  phone text not null,
  email text not null,
  -- The photo's path in the photos bucket.
  photo_path text,
  primary key (id)
);

-- Patient IDs come from a sequence, so a number is never handed out twice,
-- even after a failed insert or a deleted Patient.
create sequence public.patient_number;

create function public.next_patient_id() returns text
language sql
set search_path = ''
as $$
  -- Three digits at least: P-001 ... P-999, then P-1000.
  select 'P-' || lpad(n::text, greatest(3, length(n::text)), '0')
  from (select nextval('public.patient_number') as n) as next;
$$;

-- Only the create-Patient Edge Function (service role) assigns Patient IDs.
revoke all on function public.next_patient_id() from public, anon, authenticated;
revoke all on sequence public.patient_number from public, anon, authenticated;
grant execute on function public.next_patient_id() to service_role;
grant usage, select on sequence public.patient_number to service_role;

create table public.patients (
  id text not null default public.next_patient_id(),
  ot_id uuid not null references public.ots (id),
  -- The Auth user the tablet signs in as for Pairing. Null until it is
  -- created, as its email is derived from the Patient ID.
  auth_user_id uuid unique references auth.users (id) on delete set null,
  created_at timestamptz not null default now(),
  primary key (id),
  check (id ~ '^P-[0-9]{3,}$')
);

-- Apart from patients so the paired tablet, which reads its own Patient,
-- never reads it: only the Patient's OT may.
create table public.setup_pins (
  patient_id text not null references public.patients (id),
  pin text not null,
  primary key (patient_id),
  check (pin ~ '^[0-9]{6}$')
);

create table public.patient_profiles (
  patient_id text not null references public.patients (id),
  full_name text not null,
  first_name text not null,
  birthday date not null,
  start_date date not null,
  -- The photo's path in the photos bucket; the latest change wins.
  photo_path text,
  photo_changed_at timestamptz,
  primary key (patient_id)
);

-- A Plan change adds a version (save_plan below); versions and their items
-- are never changed or deleted, and items go only into a Patient's newest
-- version (see the triggers below), so past days keep the Plan they had.
-- A version with no items is a cleared Plan.
create table public.plan_versions (
  id uuid not null default gen_random_uuid(),
  patient_id text not null references public.patients (id),
  -- ISO weekdays, Monday 1 to Sunday 7.
  weekdays integer[] not null,
  effective_from timestamptz not null default now(),
  primary key (id),
  check (weekdays <@ array[1, 2, 3, 4, 5, 6, 7])
);

create index on public.plan_versions (patient_id, effective_from);

-- A Plan item keeps its id across versions, so it is unique per version.
create table public.plan_items (
  plan_version_id uuid not null references public.plan_versions (id),
  id uuid not null default gen_random_uuid(),
  position integer not null,
  exercise text not null,
  difficulty_level integer not null,
  trials integer not null,
  -- How many Exercise Runs of these settings the Plan asks for.
  runs integer not null,
  primary key (plan_version_id, id),
  unique (plan_version_id, position),
  check (difficulty_level between 1 and 4),
  check (trials > 0),
  check (runs > 0)
);

create function public.refuse_plan_change() returns trigger
language plpgsql
set search_path = ''
as $$
begin
  raise exception 'A saved Plan version is never changed; save a new one';
end;
$$;

create trigger plan_versions_never_change
before update or delete on public.plan_versions
for each row execute function public.refuse_plan_change();

create trigger plan_items_never_change
before update or delete on public.plan_items
for each row execute function public.refuse_plan_change();

create function public.refuse_item_in_old_plan() returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if exists (
    select 1
    from public.plan_versions mine
    join public.plan_versions newer on newer.patient_id = mine.patient_id
    where mine.id = new.plan_version_id
      and newer.effective_from > mine.effective_from
  ) then
    raise exception 'A saved Plan version is never changed; save a new one';
  end if;
  return new;
end;
$$;

create function public.refuse_backdated_plan() returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if exists (
    select 1 from public.plan_versions
    where patient_id = new.patient_id
      and effective_from >= new.effective_from
  ) then
    raise exception 'A new Plan version must take effect after the newest one';
  end if;
  return new;
end;
$$;

create trigger plan_versions_never_backdated
before insert on public.plan_versions
for each row execute function public.refuse_backdated_plan();

create trigger plan_items_only_in_newest_version
before insert on public.plan_items
for each row execute function public.refuse_item_in_old_plan();

-- Saves a Plan as a new version taking effect now, with its items in array
-- order, in one transaction. Each item is {id?, exercise, difficulty_level,
-- trials, runs}; pass an item's id to keep it across versions. Runs as the
-- caller, so Row Level Security applies.
create function public.save_plan(
  patient_id text,
  weekdays integer[],
  items jsonb
) returns public.plan_versions
language plpgsql
set search_path = ''
as $$
declare
  version public.plan_versions;
begin
  if items is null or jsonb_typeof(items) <> 'array' then
    raise exception 'items must be a JSON array';
  end if;
  -- clock_timestamp, not now(): two saves in one transaction stay ordered.
  insert into public.plan_versions (patient_id, weekdays, effective_from)
  values (save_plan.patient_id, save_plan.weekdays, clock_timestamp())
  returning * into version;
  insert into public.plan_items
    (plan_version_id, id, position, exercise, difficulty_level, trials, runs)
  select
    version.id,
    coalesce((item ->> 'id')::uuid, gen_random_uuid()),
    n - 1,
    item ->> 'exercise',
    (item ->> 'difficulty_level')::integer,
    (item ->> 'trials')::integer,
    (item ->> 'runs')::integer
  from jsonb_array_elements(save_plan.items) with ordinality as i (item, n);
  return version;
end;
$$;

create table public.ot_notes (
  patient_id text not null references public.patients (id),
  text text not null,
  updated_at timestamptz not null default now(),
  primary key (patient_id),
  check (char_length(text) <= 280)
);

-- No row means no next appointment.
create table public.next_appointments (
  patient_id text not null references public.patients (id),
  starts_at timestamptz not null,
  primary key (patient_id)
);

-- Recorded data, written only by the tablet. Each table mirrors its drift
-- table in lib/database.dart one-to-one (test/cloud_schema_test.dart checks
-- it), keyed by the IDs the tablet generates, so a tablet row inserts
-- unchanged and a repeated upload is recognised as the same row.

create table public.sessions (
  id text not null,
  patient_id text not null references public.patients (id),
  started_at timestamptz not null,
  ended_at timestamptz,
  primary key (id)
);

create index on public.sessions (patient_id);

create table public.exercise_runs (
  id text not null,
  session_id text not null references public.sessions (id),
  exercise text not null,
  difficulty_level bigint not null,
  balloon_count bigint not null,
  area_width double precision not null,
  area_height double precision not null,
  started_at timestamptz not null,
  ended_at timestamptz,
  outcome text,
  primary key (id)
);

create index on public.exercise_runs (session_id);

create table public.trials (
  id text not null,
  exercise_run_id text not null references public.exercise_runs (id),
  number bigint not null,
  center_x double precision not null,
  center_y double precision not null,
  body_width double precision not null,
  body_height double precision not null,
  zone bigint not null,
  presented_at timestamptz not null,
  completed_at timestamptz,
  status text not null,
  primary key (id)
);

create index on public.trials (exercise_run_id);

create table public.pauses (
  exercise_run_id text not null references public.exercise_runs (id),
  number bigint not null,
  paused_at timestamptz not null,
  resumed_at timestamptz,
  primary key (exercise_run_id, number)
);

create table public.actions (
  id text not null,
  trial_id text not null references public.trials (id),
  touchdown_at timestamptz not null,
  lift_off_at timestamptz not null,
  outcome text not null,
  primary key (id)
);

create index on public.actions (trial_id);

create table public.touch_samples (
  action_id text not null references public.actions (id),
  sequence bigint not null,
  time timestamptz not null,
  x double precision not null,
  y double precision not null,
  pressure double precision not null,
  kind text not null,
  primary key (action_id, sequence)
);

-- When each Patient was last active: the end of their latest Exercise Run.
-- security_invoker, so callers see only what Row Level Security lets them.
create view public.patient_last_active
with (security_invoker = true)
as
select s.patient_id, max(r.ended_at) as last_active_at
from public.sessions s
join public.exercise_runs r on r.session_id = s.id
group by s.patient_id;

alter table public.clinics enable row level security;
alter table public.ots enable row level security;
alter table public.patients enable row level security;
alter table public.setup_pins enable row level security;
alter table public.patient_profiles enable row level security;
alter table public.plan_versions enable row level security;
alter table public.plan_items enable row level security;
alter table public.ot_notes enable row level security;
alter table public.next_appointments enable row level security;
alter table public.sessions enable row level security;
alter table public.exercise_runs enable row level security;
alter table public.trials enable row level security;
alter table public.pauses enable row level security;
alter table public.actions enable row level security;
alter table public.touch_samples enable row level security;

-- Patient and OT photos; private, so the apps read them through signed URLs.
insert into storage.buckets (id, name, public)
values ('photos', 'photos', false)
on conflict (id) do nothing;
