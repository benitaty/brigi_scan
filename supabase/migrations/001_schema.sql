create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text not null,
  role text not null default 'student'
    check (role in ('student','teacher','admin')),
  avatar_url text,
  created_at timestamptz not null default now()
);

create table public.drones (
  id text primary key,
  name text not null,
  label text not null,
  description text not null,
  endurance_min int not null,
  speed_kmh int not null,
  camera_mp int not null,
  rotors int not null,
  active boolean not null default true
);

create table public.farms (
  id text primary key,
  name text not null,
  config jsonb not null
);

create table public.flights (
  id uuid primary key,
  user_id uuid not null default auth.uid()
    references public.profiles(id) on delete cascade,
  drone_id text not null references public.drones(id),
  farm_id text not null references public.farms(id),
  started_at timestamptz not null,
  ended_at timestamptz not null,
  duration_s int not null,
  distance_m real not null,
  battery_start int not null,
  battery_end int not null,
  status text not null check (status in ('completed','aborted'))
);

create table public.detections (
  id uuid primary key default gen_random_uuid(),
  flight_id uuid not null references public.flights(id) on delete cascade,
  type text not null check (type in ('pest','unhealthy','other')),
  field_name text not null,
  position jsonb not null,
  detected_at timestamptz not null
);

create table public.announcements (
  id int generated always as identity primary key,
  title text not null,
  name text not null,
  message text not null,
  month int not null check (month between 1 and 12),
  day int not null check (day between 1 and 31),
  enabled boolean not null default true
);

-- Profil créé automatiquement à l'inscription
create function public.handle_new_user() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  insert into public.profiles (id, display_name)
  values (new.id, coalesce(new.raw_user_meta_data->>'display_name',
                           split_part(new.email, '@', 1)));
  return new;
end $$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

create function public.is_teacher() returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.profiles
                 where id = auth.uid() and role = 'teacher');
$$;

-- Droits : on retire tout, puis on donne le strict nécessaire
revoke all on public.profiles, public.drones, public.farms, public.flights,
  public.detections, public.announcements from anon, authenticated;

grant select on public.drones, public.farms, public.announcements
  to anon, authenticated;
grant select on public.profiles to authenticated;
-- La colonne role n'est pas modifiable par l'utilisateur
grant update (display_name, avatar_url) on public.profiles to authenticated;
grant select, insert, delete on public.flights, public.detections
  to authenticated;

alter table public.profiles enable row level security;
alter table public.drones enable row level security;
alter table public.farms enable row level security;
alter table public.flights enable row level security;
alter table public.detections enable row level security;
alter table public.announcements enable row level security;

create policy "lecture drones" on public.drones for select using (true);
create policy "lecture fermes" on public.farms for select using (true);
create policy "lecture annonces" on public.announcements
  for select using (true);

create policy "lire profil" on public.profiles for select to authenticated
  using (id = auth.uid() or public.is_teacher());
create policy "modifier profil" on public.profiles for update to authenticated
  using (id = auth.uid()) with check (id = auth.uid());

create policy "lire vols" on public.flights for select to authenticated
  using (user_id = auth.uid() or public.is_teacher());
create policy "creer vols" on public.flights for insert to authenticated
  with check (user_id = auth.uid());
create policy "supprimer vols" on public.flights for delete to authenticated
  using (user_id = auth.uid());

create policy "lire detections" on public.detections
  for select to authenticated
  using (public.is_teacher() or exists (select 1 from public.flights f
         where f.id = flight_id and f.user_id = auth.uid()));
create policy "creer detections" on public.detections
  for insert to authenticated
  with check (exists (select 1 from public.flights f
         where f.id = flight_id and f.user_id = auth.uid()));
create policy "supprimer detections" on public.detections
  for delete to authenticated
  using (exists (select 1 from public.flights f
         where f.id = flight_id and f.user_id = auth.uid()));

-- Statistiques de l'historique (EB-07)
create function public.my_stats() returns json
language sql stable security invoker set search_path = '' as $$
  select json_build_object(
    'vols', (select count(*) from public.flights
             where user_id = auth.uid()),
    'duree_totale_s', (select coalesce(sum(duration_s), 0)
             from public.flights where user_id = auth.uid()),
    'alertes', (select coalesce(json_object_agg(type, n), '{}'::json) from (
             select d.type, count(*) as n
             from public.detections d
             join public.flights f on f.id = d.flight_id
             where f.user_id = auth.uid()
             group by d.type) t)
  );
$$;