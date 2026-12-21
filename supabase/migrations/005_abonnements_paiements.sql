-- ============================================================
-- MécanoBF - Étape 8 : abonnements payants
-- ============================================================
--
-- Règles décidées par l'utilisateur :
-- - Essai gratuit de 2 mois pour chaque nouveau mécanicien.
-- - Ensuite, abonnement mensuel payant, prix selon la spécialité
--   la plus chère du mécanicien (moto 2 000 / voiture 4 500 /
--   camion 6 500 FCFA par mois — voir ConstantesApplication).
-- - Paiement par Mobile Money (Orange Money / Moov Money) avec
--   validation manuelle par l'administrateur.
-- - Pas d'intégration automatique à l'API Orange Money dans
--   cette étape : cela demandera un compte marchand Orange Money.
--   Quand ce compte existera, la validation manuelle pourra être
--   remplacée par une vérification automatique (webhook).
--
-- Choix techniques :
-- - Le statut 'gratuit' en base signifie « essai gratuit ».
--   L'application l'affiche « Essai gratuit ». L'énumération
--   existante n'est pas modifiée : en PostgreSQL,
--   ALTER TYPE ... ADD VALUE ne peut pas s'exécuter dans un bloc
--   de transaction, et les migrations Supabase sont
--   transactionnelles.
-- - Le statut « expire bientôt » n'est pas stocké : il est calculé
--   dans l'application (jours restants <= 7). Aucune tâche
--   planifiée n'est donc nécessaire.
-- - La table abonnements est la source de vérité. La fonction
--   mecaniciens_a_proximite est remplacée : elle vérifie
--   directement le dernier abonnement au lieu du drapeau
--   mecaniciens.abonnement_actif, qui peut être périmé quand la
--   date de fin passe sans aucune écriture. Le drapeau reste
--   synchronisé par déclencheur pour la politique RLS existante.
--
-- À FAIRE UNE FOIS, À LA MAIN, après avoir appliqué la migration :
--   update public.profils
--   set est_admin = true
--   where email = 'adresse-email-de-issouf';
-- (remplacer par l'e-mail du compte administrateur).

-- ============================================================
-- 1. Administrateur
-- ============================================================

alter table public.profils
add column if not exists est_admin boolean not null default false;

comment on column public.profils.est_admin is
'Vrai pour le compte administrateur (validation des paiements).';

create index if not exists index_profils_est_admin
on public.profils (est_admin)
where est_admin = true;

-- ============================================================
-- 2. Abonnements : plan et prix
-- ============================================================

alter table public.abonnements
add column if not exists plan text not null default 'mensuel';

alter table public.abonnements
add column if not exists prix_fcfa integer not null default 2000
check (prix_fcfa >= 0);

comment on column public.abonnements.plan is
'Nom du plan (pour l''instant, uniquement « mensuel »).';

comment on column public.abonnements.prix_fcfa is
'Prix mensuel en FCFA au moment de l''abonnement : 2 000 (moto),
4 500 (voiture), 6 500 (camion) — celui de la spécialité la
plus chère du mécanicien. Voir ConstantesApplication.';

-- ============================================================
-- 3. État d'un paiement
-- ============================================================

do $$
begin
  if not exists (
    select 1 from pg_type where typname = 'statut_paiement'
  ) then
    create type public.statut_paiement as enum (
      'en_attente',
      'valide',
      'refuse'
    );
  end if;
end
$$;

-- ============================================================
-- 4. Table des paiements d'abonnement
-- ============================================================

create table if not exists public.paiements_abonnement (
  id uuid primary key default gen_random_uuid(),

  mecanicien_id uuid not null references public.mecaniciens(id)
    on delete cascade,

  abonnement_id uuid references public.abonnements(id)
    on delete set null,

  montant_fcfa integer not null check (montant_fcfa > 0),

  numero_mobile_money text not null
    check (char_length(trim(numero_mobile_money)) >= 8),

  operateur text not null default 'Orange Money'
    check (operateur in ('Orange Money', 'Moov Money')),

  reference_transaction text not null
    check (char_length(trim(reference_transaction)) >= 3),

  statut public.statut_paiement not null default 'en_attente',

  valide_par uuid references public.profils(id)
    on delete set null,

  date_validation timestamptz,

  created_at timestamptz not null default timezone('utc', now()),
  updated_at timestamptz not null default timezone('utc', now())
);

comment on table public.paiements_abonnement is
'Paiements Mobile Money des abonnements, en attente de validation
manuelle par l''administrateur.';

create index if not exists index_paiements_mecanicien
on public.paiements_abonnement (mecanicien_id);

create index if not exists index_paiements_en_attente
on public.paiements_abonnement (statut, created_at)
where statut = 'en_attente';

drop trigger if exists declencheur_paiements_updated_at
on public.paiements_abonnement;

create trigger declencheur_paiements_updated_at
before update on public.paiements_abonnement
for each row execute function public.mettre_a_jour_updated_at();

-- ============================================================
-- 5. Essai gratuit automatique à la création d'un mécanicien
-- ============================================================

create or replace function public.creer_abonnement_essai()
returns trigger
language plpgsql
security invoker
set search_path = public
as $$
declare
  prix_essai integer;
begin
  prix_essai := case
    when 'camion' = any (new.specialites) then 6500
    when 'voiture' = any (new.specialites) then 4500
    else 2000
  end;

  insert into public.abonnements (
    mecanicien_id, statut, date_debut, date_fin, plan, prix_fcfa
  ) values (
    new.id,
    'gratuit',
    current_date,
    current_date + interval '2 months',
    'mensuel',
    prix_essai
  );

  return new;
end;
$$;

drop trigger if exists declencheur_abonnement_essai
on public.mecaniciens;

create trigger declencheur_abonnement_essai
after insert on public.mecaniciens
for each row execute function public.creer_abonnement_essai();

-- Essai gratuit pour les mécaniciens déjà inscrits (ceux qui
-- n'ont pas encore d'abonnement) : il démarre le jour de la
-- migration et dure 2 mois.
insert into public.abonnements (
  mecanicien_id, statut, date_debut, date_fin, plan, prix_fcfa
)
select
  m.id,
  'gratuit',
  current_date,
  current_date + interval '2 months',
  'mensuel',
  case
    when 'camion' = any (m.specialites) then 6500
    when 'voiture' = any (m.specialites) then 4500
    else 2000
  end
from public.mecaniciens m
where not exists (
  select 1
  from public.abonnements a
  where a.mecanicien_id = m.id
);

-- ============================================================
-- 6. Synchronisation du drapeau mecaniciens.abonnement_actif
-- ============================================================

create or replace function public.synchroniser_abonnement_actif()
returns trigger
language plpgsql
security invoker
set search_path = public
as $$
begin
  update public.mecaniciens
  set abonnement_actif = (
    new.statut in ('gratuit', 'actif')
    and (new.date_fin is null or new.date_fin >= current_date)
  )
  where id = new.mecanicien_id;

  return new;
end;
$$;

drop trigger if exists declencheur_sync_abonnement_actif
on public.abonnements;

create trigger declencheur_sync_abonnement_actif
after insert or update on public.abonnements
for each row execute function public.synchroniser_abonnement_actif();

-- Première synchronisation pour les abonnements existants.
update public.mecaniciens m
set abonnement_actif = (
  exists (
    select 1
    from public.abonnements a
    where a.mecanicien_id = m.id
      and a.statut in ('gratuit', 'actif')
      and (a.date_fin is null or a.date_fin >= current_date)
      and a.created_at = (
        select max(a2.created_at)
        from public.abonnements a2
        where a2.mecanicien_id = m.id
      )
  )
);

-- ============================================================
-- 7. Marquer les abonnements expirés
-- ============================================================
-- Appelée par l'application (écran d'abonnement, écran de
-- validation) : aucune tâche planifiée n'est nécessaire, la date
-- de fin est vérifiée à chaque ouverture de ces écrans.

create or replace function public.rafraichir_abonnements_expires()
returns integer
language plpgsql
security invoker
set search_path = public
as $$
declare
  nombre integer;
begin
  update public.abonnements
  set statut = 'expire'
  where statut in ('gratuit', 'actif')
    and date_fin is not null
    and date_fin < current_date;

  get diagnostics nombre = row_count;

  -- Le déclencheur de synchronisation met à jour le drapeau
  -- mecaniciens.abonnement_actif pour chaque ligne modifiée.
  return nombre;
end;
$$;

grant execute on function public.rafraichir_abonnements_expires()
to authenticated;

-- ============================================================
-- 8. Validation et refus d'un paiement (administrateur)
-- ============================================================
-- Fonctions SECURITY DEFINER : elles modifient l'abonnement et
-- le drapeau d'un autre utilisateur, ce que les politiques RLS
-- normales ne permettent pas. Chacune vérifie d'abord que
-- l'appelant est administrateur.

create or replace function public.valider_paiement_abonnement(
  paiement_id uuid
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  paiement public.paiements_abonnement%rowtype;
  nouvelle_fin date;
begin
  if not exists (
    select 1
    from public.profils p
    where p.id = auth.uid()
      and p.est_admin = true
  ) then
    raise exception 'Réservé à l''administrateur.';
  end if;

  select * into paiement
  from public.paiements_abonnement
  where id = paiement_id;

  if paiement.id is null then
    raise exception 'Paiement introuvable.';
  end if;

  if paiement.statut <> 'en_attente' then
    raise exception 'Ce paiement a déjà été traité.';
  end if;

  if paiement.abonnement_id is null then
    raise exception 'Aucun abonnement lié à ce paiement.';
  end if;

  -- La nouvelle fin part de la fin actuelle si elle est encore
  -- dans le futur, sinon d'aujourd'hui, plus un mois.
  select greatest(
      coalesce(
        (select date_fin
         from public.abonnements
         where id = paiement.abonnement_id),
        current_date
      ),
      current_date
    ) + interval '1 month'
  into nouvelle_fin;

  update public.paiements_abonnement
  set statut = 'valide',
      valide_par = auth.uid(),
      date_validation = timezone('utc', now())
  where id = paiement_id;

  update public.abonnements
  set statut = 'actif',
      date_fin = nouvelle_fin
  where id = paiement.abonnement_id;
end;
$$;

revoke execute on function public.valider_paiement_abonnement(uuid)
from public;

grant execute on function public.valider_paiement_abonnement(uuid)
to authenticated;

create or replace function public.refuser_paiement_abonnement(
  paiement_id uuid
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  paiement public.paiements_abonnement%rowtype;
begin
  if not exists (
    select 1
    from public.profils p
    where p.id = auth.uid()
      and p.est_admin = true
  ) then
    raise exception 'Réservé à l''administrateur.';
  end if;

  select * into paiement
  from public.paiements_abonnement
  where id = paiement_id;

  if paiement.id is null then
    raise exception 'Paiement introuvable.';
  end if;

  if paiement.statut <> 'en_attente' then
    raise exception 'Ce paiement a déjà été traité.';
  end if;

  update public.paiements_abonnement
  set statut = 'refuse',
      valide_par = auth.uid(),
      date_validation = timezone('utc', now())
  where id = paiement_id;
end;
$$;

revoke execute on function public.refuser_paiement_abonnement(uuid)
from public;

grant execute on function public.refuser_paiement_abonnement(uuid)
to authenticated;

-- ============================================================
-- 9. Recherche géographique : la table abonnements fait foi
-- ============================================================
-- Remplace la version de la migration 003 : un mécanicien
-- n'apparaît que si son dernier abonnement est un essai gratuit
-- ou un abonnement payé, et que sa date de fin n'est pas passée.
-- Le drapeau mecaniciens.abonnement_actif n'est plus utilisé ici.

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
  select *
  from (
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
          power(
            sin(
              radians(m.latitude - latitude_client) / 2
            ),
            2
          )
          +
          cos(radians(latitude_client))
          * cos(radians(m.latitude))
          * power(
              sin(
                radians(m.longitude - longitude_client) / 2
              ),
              2
            )
        )
      ) as distance_km

    from public.mecaniciens m
    join lateral (
      select a.statut, a.date_fin
      from public.abonnements a
      where a.mecanicien_id = m.id
      order by a.created_at desc
      limit 1
    ) ab on true
    where
      m.est_visible = true
      and ab.statut in ('gratuit', 'actif')
      and (
        ab.date_fin is null
        or ab.date_fin >= current_date
      )
      and (
        specialite_recherchee is null
        or specialite_recherchee = any(m.specialites)
      )
      and (
        seulement_disponibles = false
        or m.est_disponible = true
      )
  ) as resultats
  where resultats.distance_km <= rayon_km
  order by resultats.distance_km asc;
$$;

grant execute on function public.mecaniciens_a_proximite(
  double precision,
  double precision,
  double precision,
  text,
  boolean
) to anon, authenticated;

-- ============================================================
-- 10. Row Level Security
-- ============================================================

alter table public.paiements_abonnement enable row level security;

-- Un mécanicien voit ses propres paiements.
drop policy if exists "Un mécanicien voit ses paiements"
on public.paiements_abonnement;

create policy "Un mécanicien voit ses paiements"
on public.paiements_abonnement
for select
to authenticated
using (mecanicien_id = auth.uid());

-- Un mécanicien crée ses propres demandes de paiement.
drop policy if exists "Un mécanicien crée ses paiements"
on public.paiements_abonnement;

create policy "Un mécanicien crée ses paiements"
on public.paiements_abonnement
for insert
to authenticated
with check (mecanicien_id = auth.uid());

-- L'administrateur voit tous les paiements.
drop policy if exists "L'admin voit tous les paiements"
on public.paiements_abonnement;

create policy "L'admin voit tous les paiements"
on public.paiements_abonnement
for select
to authenticated
using (
  exists (
    select 1
    from public.profils p
    where p.id = auth.uid()
      and p.est_admin = true
  )
);

-- L'administrateur voit tous les abonnements.
drop policy if exists "L'admin voit tous les abonnements"
on public.abonnements;

create policy "L'admin voit tous les abonnements"
on public.abonnements
for select
to authenticated
using (
  exists (
    select 1
    from public.profils p
    where p.id = auth.uid()
      and p.est_admin = true
  )
);

-- L'administrateur modifie les abonnements (prolongation).
drop policy if exists "L'admin modifie les abonnements"
on public.abonnements;

create policy "L'admin modifie les abonnements"
on public.abonnements
for update
to authenticated
using (
  exists (
    select 1
    from public.profils p
    where p.id = auth.uid()
      and p.est_admin = true
  )
)
with check (
  exists (
    select 1
    from public.profils p
    where p.id = auth.uid()
      and p.est_admin = true
  )
);

-- ============================================================
-- 11. Permissions nécessaires à l'API Supabase
-- ============================================================

grant select, insert on public.paiements_abonnement
to authenticated;

grant select, update on public.abonnements to authenticated;
