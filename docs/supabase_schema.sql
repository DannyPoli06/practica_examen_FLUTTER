drop policy if exists "Lectura publica de evidencia" on storage.objects;
drop policy if exists "Subida publica de evidencia" on storage.objects;

drop table if exists public.projects cascade;
drop table if exists public.materials cascade;

create table if not exists public.sensitivity_profiles (
  code text primary key,
  name text not null,
  description text not null default '',
  jerk_threshold_ms2 double precision not null check (jerk_threshold_ms2 > 0),
  fusion_window_ms integer not null check (fusion_window_ms >= 300),
  grace_seconds integer not null check (grace_seconds >= 1),
  fallback_threshold_ms2 double precision not null check (fallback_threshold_ms2 > 0),
  sort_order integer not null default 0
);

insert into public.sensitivity_profiles (
  code, name, description, jerk_threshold_ms2, fusion_window_ms, grace_seconds, fallback_threshold_ms2, sort_order
) values
  ('crowded_transit', 'Transporte lleno', 'Mayor sensibilidad para buses o metro con aglomeracion.', 12.0, 1500, 3, 18.0, 1),
  ('normal_walk', 'Caminata normal', 'Balanceado para caminar sin falsas alarmas cotidianas.', 15.5, 1500, 3, 21.0, 2),
  ('backpack', 'Mochila', 'Calibrado para compartimentos internos o bolsos cerrados.', 13.5, 1800, 4, 19.5, 3),
  ('custom', 'Personalizado', 'Umbrales definidos manualmente desde calibracion.', 14.0, 1500, 3, 20.0, 4)
on conflict (code) do update set
  name = excluded.name,
  description = excluded.description,
  jerk_threshold_ms2 = excluded.jerk_threshold_ms2,
  fusion_window_ms = excluded.fusion_window_ms,
  grace_seconds = excluded.grace_seconds,
  fallback_threshold_ms2 = excluded.fallback_threshold_ms2,
  sort_order = excluded.sort_order;

alter table public.sensitivity_profiles enable row level security;

create policy "Lectura publica de perfiles"
  on public.sensitivity_profiles for select
  using (true);

create table if not exists public.guard_settings (
  id text primary key default 'default',
  profile_code text not null references public.sensitivity_profiles(code),
  jerk_threshold_ms2 double precision not null check (jerk_threshold_ms2 > 0),
  fusion_window_ms integer not null check (fusion_window_ms >= 300),
  grace_seconds integer not null check (grace_seconds >= 1),
  fallback_threshold_ms2 double precision not null check (fallback_threshold_ms2 > 0),
  siren_enabled boolean not null default true,
  flashlight_enabled boolean not null default true,
  vibration_enabled boolean not null default true,
  dark_pocket_screen_enabled boolean not null default true,
  pin_code text not null default '1234' check (char_length(pin_code) = 4),
  updated_at timestamptz not null default now()
);

insert into public.guard_settings (
  id, profile_code, jerk_threshold_ms2, fusion_window_ms, grace_seconds, fallback_threshold_ms2,
  siren_enabled, flashlight_enabled, vibration_enabled, dark_pocket_screen_enabled, pin_code
) values (
  'default', 'crowded_transit', 12.0, 1500, 3, 18.0, true, true, true, true, '1234'
) on conflict (id) do nothing;

alter table public.guard_settings enable row level security;

create policy "Lectura publica de configuracion"
  on public.guard_settings for select
  using (true);

create policy "Insercion publica de configuracion"
  on public.guard_settings for insert
  with check (true);

create policy "Actualizacion publica de configuracion"
  on public.guard_settings for update
  using (true);

create table if not exists public.security_incidents (
  id uuid primary key default gen_random_uuid(),
  occurred_at timestamptz not null default now(),
  peak_acceleration_ms2 double precision not null check (peak_acceleration_ms2 >= 0),
  profile_code text not null references public.sensitivity_profiles(code),
  detection_mode text not null default 'full_fusion'
    check (detection_mode in ('full_fusion', 'accelerometer_fallback', 'manual_sos')),
  outcome text not null
    check (outcome in ('alarm_triggered', 'false_alarm_cancelled', 'manual_sos')),
  device_label text,
  notes text,
  created_at timestamptz not null default now()
);

create index if not exists idx_security_incidents_occurred_at on public.security_incidents (occurred_at desc);
create index if not exists idx_security_incidents_outcome on public.security_incidents (outcome);

alter table public.security_incidents enable row level security;

create policy "Lectura publica de incidentes"
  on public.security_incidents for select
  using (true);

create policy "Insercion publica de incidentes"
  on public.security_incidents for insert
  with check (true);

create policy "Actualizacion publica de incidentes"
  on public.security_incidents for update
  using (true);

create policy "Eliminacion publica de incidentes"
  on public.security_incidents for delete
  using (true);
