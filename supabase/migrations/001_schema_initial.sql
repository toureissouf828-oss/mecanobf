-- ============================================================
-- MécanoBF - Schéma initial de la base de données
-- ============================================================

create extension if not exists "pgcrypto";

-- ============================================================
-- Types énumérés
-- ============================================================

do $$
begin
  if not exists (
    select 1 from pg_type where typname = 'type_compte'
  ) then
    create type public.type_compte as enum (
      'client',
      'mecanicien'
    );
  end if;
end
$$;

do $$
begin
  if not exists (
    select 1 from pg_type where typname = 'statut_abonnement'
  ) then
    create type public.statut_abonnement as enum (
      'gratuit',
      'actif',
      'expire'
    );
  end if;
end
$$;

-- ============================================================
-- Fonction commune de mise à jour de updated_at
-- ============================================================

create or replace function public.mettre_a_jour_updated_at()
returns trigger
language plpgsql
security invoker
set search_path = public
as $$
begin
  new.updated_at = timezone('utc', now());
  return new;
end;
$$;

-- ============================================================
-- Table des profils utilisateurs
-- Un profil correspond à un utilisateur de auth.users.
-- ============================================================

create table if not exists public.profils (
  id uuid primary key references auth.users(id) on delete cascade,
  email text,
  nom_complet text not null check (char_length(trim(nom_complet)) >= 2),
  telephone text,
  type_compte public.type_compte not null default 'client',
  langue text not null default 'fr'
    check (langue in ('fr', 'dyu', 'mos')),
  ville_principale text,
  created_at timestamptz not null default timezone('utc', now()),
  updated_at timestamptz not null default timezone('utc', now())
);

comment on table public.profils is
'Profils applicatifs liés aux utilisateurs Supabase Auth.';

-- ============================================================
-- Table des mécaniciens
-- Le mécanicien possède le même id que son profil utilisateur.
-- ============================================================

create table if not exists public.mecaniciens (
  id uuid primary key references public.profils(id) on delete cascade,

  nom_garage text not null
    check (char_length(trim(nom_garage)) >= 2),

  nom_mecanicien text,

  telephone text not null
    check (char_length(trim(telephone)) >= 6),

  adresse text not null
    check (char_length(trim(adresse)) >= 3),

  latitude double precision not null
    check (latitude between -90 and 90),

  longitude double precision not null
    check (longitude between -180 and 180),

  specialites text[] not null
    check (
      cardinality(specialites) >= 1
      and specialites <@ array['moto', 'voiture', 'camion']::text[]
    ),

  horaires jsonb not null default '{}'::jsonb,

  est_disponible boolean not null default false,

  est_visible boolean not null default true,

  abonnement_actif boolean not null default true,

  note_moyenne numeric(2,1) not null default 0
    check (note_moyenne between 0 and 5),

  nombre_avis integer not null default 0
    check (nombre_avis >= 0),

  created_at timestamptz not null default timezone('utc', now()),
  updated_at timestamptz not null default timezone('utc', now())
);

comment on table public.mecaniciens is
'Informations publiques des mécaniciens inscrits sur MécanoBF.';

comment on column public.mecaniciens.horaires is
'Horaires JSON par jour de la semaine.';

-- ============================================================
-- Table des abonnements
-- ============================================================

create table if not exists public.abonnements (
  id uuid primary key default gen_random_uuid(),

  mecanicien_id uuid not null references public.mecaniciens(id)
    on delete cascade,

  statut public.statut_abonnement not null default 'gratuit',

  date_debut date not null default current_date,

  date_fin date,

  created_at timestamptz not null default timezone('utc', now()),
  updated_at timestamptz not null default timezone('utc', now()),

  constraint abonnements_dates_valides
    check (date_fin is null or date_fin >= date_debut)
);

create index if not exists index_abonnements_mecanicien
on public.abonnements(mecanicien_id);

-- ============================================================
-- Table des avis
-- ============================================================

create table if not exists public.avis (
  id uuid primary key default gen_random_uuid(),

  mecanicien_id uuid not null references public.mecaniciens(id)
    on delete cascade,

  client_id uuid not null references public.profils(id)
    on delete cascade,

  note integer not null check (note between 1 and 5),

  commentaire text,

  created_at timestamptz not null default timezone('utc', now()),
  updated_at timestamptz not null default timezone('utc', now()),

  constraint un_avis_par_client_et_mecanicien
    unique (mecanicien_id, client_id)
);

create index if not exists index_avis_mecanicien
on public.avis(mecanicien_id);

create index if not exists index_avis_client
on public.avis(client_id);

-- ============================================================
-- Index géographiques simples
-- ============================================================

create index if not exists index_mecaniciens_latitude_longitude
on public.mecaniciens(latitude, longitude);

create index if not exists index_mecaniciens_visibles
on public.mecaniciens(est_visible);

create index if not exists index_mecaniciens_disponibles
on public.mecaniciens(est_disponible);

-- ============================================================
-- Déclencheurs updated_at
-- ============================================================

drop trigger if exists declencheur_profils_updated_at
on public.profils;

create trigger declencheur_profils_updated_at
before update on public.profils
for each row
execute function public.mettre_a_jour_updated_at();

drop trigger if exists declencheur_mecaniciens_updated_at
on public.mecaniciens;

create trigger declencheur_mecaniciens_updated_at
before update on public.mecaniciens
for each row
execute function public.mettre_a_jour_updated_at();

drop trigger if exists declencheur_abonnements_updated_at
on public.abonnements;

create trigger declencheur_abonnements_updated_at
before update on public.abonnements
for each row
execute function public.mettre_a_jour_updated_at();

drop trigger if exists declencheur_avis_updated_at
on public.avis;

create trigger declencheur_avis_updated_at
before update on public.avis
for each row
execute function public.mettre_a_jour_updated_at();

-- ============================================================
-- Création automatique du profil après inscription Auth
-- ============================================================

create or replace function public.creer_profil_apres_inscription()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.profils (
    id,
    email,
    nom_complet,
    telephone,
    type_compte,
    langue,
    ville_principale
  )
  values (
    new.id,
    new.email,
    coalesce(
      new.raw_user_meta_data ->> 'nom_complet',
      'Utilisateur MécanoBF'
    ),
    new.phone,
    coalesce(
      (new.raw_user_meta_data ->> 'type_compte')::public.type_compte,
      'client'::public.type_compte
    ),
    coalesce(
      new.raw_user_meta_data ->> 'langue',
      'fr'
    ),
    new.raw_user_meta_data ->> 'ville_principale'
  );

  return new;
end;
$$;

drop trigger if exists declencheur_creer_profil_apres_inscription
on auth.users;

create trigger declencheur_creer_profil_apres_inscription
after insert on auth.users
for each row
execute function public.creer_profil_apres_inscription();

-- ============================================================
-- Mise à jour automatique de la note moyenne
-- ============================================================

create or replace function public.recalculer_note_mecanicien(
  identifiant_mecanicien uuid
)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  update public.mecaniciens
  set
    note_moyenne = coalesce(
      (
        select round(avg(note)::numeric, 1)
        from public.avis
        where mecanicien_id = identifiant_mecanicien
      ),
      0
    ),
    nombre_avis = (
      select count(*)
      from public.avis
      where mecanicien_id = identifiant_mecanicien
    )
  where id = identifiant_mecanicien;
end;
$$;

create or replace function public.apres_modification_avis()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if tg_op = 'DELETE' then
    perform public.recalculer_note_mecanicien(old.mecanicien_id);
    return old;
  end if;

  perform public.recalculer_note_mecanicien(new.mecanicien_id);
  return new;
end;
$$;

drop trigger if exists declencheur_recalcul_note
on public.avis;

create trigger declencheur_recalcul_note
after insert or update or delete on public.avis
for each row
execute function public.apres_modification_avis();

-- ============================================================
-- Fonction de recherche des mécaniciens à proximité
-- Formule de Haversine.
-- ============================================================

create or replace function public.mecaniciens_a_proximite(
  latitude_client double precision,
  longitude_client double precision,
  rayon_km double precision default 50,
  specialite_recherchee text default null,
  seulement_disponibles boolean default false
)
returns table (
  id uuid,
  nom_garage text,
  nom_mecanicien text,
  telephone text,
  adresse text,
  latitude double precision,
  longitude double precision,
  specialites text[],
  horaires jsonb,
  est_disponible boolean,
  est_visible boolean,
  abonnement_actif boolean,
  note_moyenne numeric,
  nombre_avis integer,
  created_at timestamptz,
  updated_at timestamptz,
  distance_km double precision
)
language sql
security invoker
set search_path = public
as $$
  select
    m.id,
    m.nom_garage,
    m.nom_mecanicien,
    m.telephone,
    m.adresse,
    m.latitude,
    m.longitude,
    m.specialites,
    m.horaires,
    m.est_disponible,
    m.est_visible,
    m.abonnement_actif,
    m.note_moyenne,
    m.nombre_avis,
    m.created_at,
    m.updated_at,

    6371 * 2 * asin(
      sqrt(
        power(sin(radians(m.latitude - latitude_client) / 2), 2)
        +
        cos(radians(latitude_client))
        * cos(radians(m.latitude))
        * power(
            sin(radians(m.longitude - longitude_client) / 2),
            2
          )
      )
    ) as distance_km

  from public.mecaniciens m
  where
    m.est_visible = true
    and m.abonnement_actif = true
    and (
      specialite_recherchee is null
      or specialite_recherchee = any(m.specialites)
    )
    and (
      seulement_disponibles = false
      or m.est_disponible = true
    )
  order by distance_km asc;
$$;

-- ============================================================
-- Row Level Security
-- ============================================================

alter table public.profils enable row level security;
alter table public.mecaniciens enable row level security;
alter table public.abonnements enable row level security;
alter table public.avis enable row level security;

-- ============================================================
-- Politiques profils
-- ============================================================

drop policy if exists "Un utilisateur peut voir son profil"
on public.profils;

create policy "Un utilisateur peut voir son profil"
on public.profils
for select
to authenticated
using (auth.uid() = id);

drop policy if exists "Un utilisateur peut modifier son profil"
on public.profils;

create policy "Un utilisateur peut modifier son profil"
on public.profils
for update
to authenticated
using (auth.uid() = id)
with check (auth.uid() = id);

-- ============================================================
-- Politiques mécaniciens
-- ============================================================

drop policy if exists "Les mécaniciens visibles sont consultables"
on public.mecaniciens;

create policy "Les mécaniciens visibles sont consultables"
on public.mecaniciens
for select
to anon, authenticated
using (
  est_visible = true
  and abonnement_actif = true
);

drop policy if exists "Un mécanicien peut créer son profil"
on public.mecaniciens;

create policy "Un mécanicien peut créer son profil"
on public.mecaniciens
for insert
to authenticated
with check (
  auth.uid() = id
  and exists (
    select 1
    from public.profils p
    where p.id = auth.uid()
      and p.type_compte = 'mecanicien'
  )
);

drop policy if exists "Un mécanicien peut modifier son profil"
on public.mecaniciens;

create policy "Un mécanicien peut modifier son profil"
on public.mecaniciens
for update
to authenticated
using (auth.uid() = id)
with check (auth.uid() = id);

drop policy if exists "Un mécanicien peut supprimer son profil"
on public.mecaniciens;

create policy "Un mécanicien peut supprimer son profil"
on public.mecaniciens
for delete
to authenticated
using (auth.uid() = id);

-- ============================================================
-- Politiques abonnements
-- ============================================================

drop policy if exists "Un mécanicien voit ses abonnements"
on public.abonnements;

create policy "Un mécanicien voit ses abonnements"
on public.abonnements
for select
to authenticated
using (
  exists (
    select 1
    from public.mecaniciens m
    where m.id = abonnements.mecanicien_id
      and m.id = auth.uid()
  )
);

-- ============================================================
-- Politiques avis
-- ============================================================

drop policy if exists "Les avis sont lisibles par les utilisateurs connectés"
on public.avis;

create policy "Les avis sont lisibles par les utilisateurs connectés"
on public.avis
for select
to authenticated
using (true);

drop policy if exists "Un client peut créer un avis"
on public.avis;

create policy "Un client peut créer un avis"
on public.avis
for insert
to authenticated
with check (
  auth.uid() = client_id
  and exists (
    select 1
    from public.profils p
    where p.id = auth.uid()
      and p.type_compte = 'client'
  )
);

drop policy if exists "Un client peut modifier son avis"
on public.avis;

create policy "Un client peut modifier son avis"
on public.avis
for update
to authenticated
using (auth.uid() = client_id)
with check (auth.uid() = client_id);

drop policy if exists "Un client peut supprimer son avis"
on public.avis;

create policy "Un client peut supprimer son avis"
on public.avis
for delete
to authenticated
using (auth.uid() = client_id);

-- ============================================================
-- Permissions nécessaires à l'API Supabase
-- ============================================================

grant usage on schema public to anon, authenticated;

grant select on public.mecaniciens to anon, authenticated;
grant select on public.profils to authenticated;
grant select, insert, update, delete on public.mecaniciens to authenticated;
grant select, insert, update, delete on public.avis to authenticated;
grant select on public.abonnements to authenticated;

grant execute on function public.mecaniciens_a_proximite(
  double precision,
  double precision,
  double precision,
  text,
  boolean
) to anon, authenticated;
