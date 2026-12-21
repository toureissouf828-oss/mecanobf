-- ============================================================
-- Migration 006 — Vérification des mécaniciens (étape 10)
-- ============================================================
-- Problème : n'importe qui pouvait créer un compte mécanicien
-- juste pour passer le temps, et apparaître sur la carte.
--
-- Nouveau parcours d'inscription, en 3 étapes :
--   1) Le mécanicien donne ses informations (nom, garage,
--      téléphone, adresse, spécialités, horaires). Il peut
--      faire cette étape à la maison, sans position GPS.
--   2) Vérification par IA : une IA discute avec lui (4
--      questions sur son métier) et lui demande une photo de
--      son lieu de travail, puis vérifie si c'est vraiment
--      un garage.
--   3) Confirmation GPS au lieu de travail : le mécanicien va
--      à son garage, active le GPS et internet, et appuie sur
--      un bouton. Sa position est captée et enregistrée sur
--      place.
--
-- Un mécanicien n'apparaît sur la carte et dans la liste que si
-- ses informations sont complètes ET qu'il est vérifié par l'IA
-- (statut 'verifie') ET que sa position a été confirmée au
-- garage. Avant ça, son compte existe mais il est invisible
-- pour les clients.
--
-- Pour appliquer cette migration dans Supabase :
--   Tableau de bord Supabase > SQL Editor > coller ce fichier
--   > Run. Puis, dans le code Flutter, passer la clé OpenRouter
--   avec --dart-define=OPENROUTER_API_KEY=sk-or-...
--   (voir lib/donnees/services/service_verification.dart).
-- ============================================================

-- ============================================================
-- 1. Statut de vérification (texte + contrainte, pas d'enum :
--    un enum ne peut pas être modifié dans une transaction, et
--    les migrations Supabase sont transactionnelles).
-- ============================================================

alter table public.mecaniciens
add column if not exists statut_verification text not null
  default 'en_attente'
  check (statut_verification in (
    'en_attente',  -- parcours pas commencé ou en cours
    'verifie',     -- l'IA a confirmé qu'il est mécanicien
    'a_verifier',  -- l'administrateur doit regarder
    'refuse'       -- l'IA pense que ce n'est pas un mécanicien
  ));

comment on column public.mecaniciens.statut_verification is
'Vérification anti-faux-comptes (étape 10) : en_attente, verifie, a_verifier, refuse.';

alter table public.mecaniciens
add column if not exists photo_garage_url text;

comment on column public.mecaniciens.photo_garage_url is
'Adresse du fichier de la photo du garage dans le stockage Supabase (dossier photos-garages).';

alter table public.mecaniciens
add column if not exists date_verification timestamptz;

comment on column public.mecaniciens.date_verification is
'Date du verdict de vérification (IA ou administrateur).';

alter table public.mecaniciens
add column if not exists motif_refus text;

comment on column public.mecaniciens.motif_refus is
'Raison du refus, quand le statut est refuse : écrite par l IA ou par l administrateur.';

alter table public.mecaniciens
add column if not exists resume_verification_ia text;

comment on column public.mecaniciens.resume_verification_ia is
'Petit résumé de la vérification IA, pour l administrateur.';

alter table public.mecaniciens
add column if not exists position_confirmee boolean not null
  default false;

comment on column public.mecaniciens.position_confirmee is
'Vrai quand le mécanicien a appuyé sur le bouton de confirmation à son lieu de travail, avec le GPS et internet activés (étape 10).';

alter table public.mecaniciens
add column if not exists date_confirmation_position timestamptz;

comment on column public.mecaniciens.date_confirmation_position is
'Date de la confirmation de position au garage.';

-- ============================================================
-- 2. Position facultative à l'inscription
-- ============================================================
-- Avant, latitude et longitude étaient obligatoires (not null)
-- : le mécanicien devait capturer sa position à l'inscription.
-- Maintenant, il la confirme plus tard, au garage (étape 3 du
-- parcours). Les contrôles de plage restent : NULL passe un
-- CHECK en Postgres, une valeur hors plage est toujours refusée.

alter table public.mecaniciens
alter column latitude drop not null;

alter table public.mecaniciens
alter column longitude drop not null;

-- ============================================================
-- 3. Mécaniciens existants : à vérifier
-- ============================================================
-- Les mécaniciens inscrits avant l'étape 10 n'ont pas été
-- vérifiés : ils disparaissent de la carte jusqu'à ce que
-- l'administrateur les valide ET qu'ils confirment leur
-- position au garage. Pour faire confiance à un mécanicien
-- que tu connais déjà, voir les requêtes admin en fin de
-- fichier (section 8).

update public.mecaniciens
set statut_verification = 'a_verifier',
    position_confirmee = false
where statut_verification = 'en_attente';

-- ============================================================
-- 4. Stockage : dossier des photos de garage
-- ============================================================
-- Les photos sont privées : seul le mécanicien qui les a
-- envoyées et l'administrateur peuvent les voir. Le chemin
-- d'un fichier est : <id-utilisateur>/garage.jpg

insert into storage.buckets (id, name, public)
values ('photos-garages', 'photos-garages', false)
on conflict (id) do nothing;

-- Un mécanicien envoie sa propre photo de garage.
drop policy if exists "Un mécanicien envoie sa photo de garage"
on storage.objects;

create policy "Un mécanicien envoie sa photo de garage"
on storage.objects
for insert
to authenticated
with check (
  bucket_id = 'photos-garages'
  and auth.uid()::text = (storage.foldername(name))[1]
);

-- Un mécanicien voit sa propre photo de garage.
drop policy if exists "Un mécanicien voit sa photo de garage"
on storage.objects;

create policy "Un mécanicien voit sa photo de garage"
on storage.objects
for select
to authenticated
using (
  bucket_id = 'photos-garages'
  and auth.uid()::text = (storage.foldername(name))[1]
);

-- Un mécanicien peut remplacer sa photo de garage.
drop policy if exists "Un mécanicien remplace sa photo de garage"
on storage.objects;

create policy "Un mécanicien remplace sa photo de garage"
on storage.objects
for update
to authenticated
using (
  bucket_id = 'photos-garages'
  and auth.uid()::text = (storage.foldername(name))[1]
)
with check (
  bucket_id = 'photos-garages'
  and auth.uid()::text = (storage.foldername(name))[1]
);

-- Un mécanicien peut supprimer sa photo de garage.
drop policy if exists "Un mécanicien supprime sa photo de garage"
on storage.objects;

create policy "Un mécanicien supprime sa photo de garage"
on storage.objects
for delete
to authenticated
using (
  bucket_id = 'photos-garages'
  and auth.uid()::text = (storage.foldername(name))[1]
);

-- L'administrateur voit toutes les photos de garage, pour
-- vérifier les comptes marqués 'a_verifier'.
drop policy if exists "L'administrateur voit les photos de garage"
on storage.objects;

create policy "L'administrateur voit les photos de garage"
on storage.objects
for select
to authenticated
using (
  bucket_id = 'photos-garages'
  and exists (
    select 1
    from public.profils p
    where p.id = auth.uid()
      and p.est_admin = true
  )
);

-- Si l'insertion du dossier ci-dessus échoue, créer le dossier
-- à la main : Tableau de bord Supabase > Storage > New bucket,
-- nom 'photos-garages', Private (pas Public).

-- ============================================================
-- 5. Enregistrement du verdict : seule la fonction peut écrire
-- ============================================================
-- Le statut de vérification ne doit jamais être écrit
-- directement par l'application : un faux mécanicien pourrait
-- se mettre 'verifie' tout seul avec une simple requête.
-- La fonction ci-dessous est la seule porte d'entrée : elle
-- ne touche que la ligne de l'utilisateur connecté, et elle
-- tourne avec les droits du propriétaire (postgres), donc
-- elle passe le déclencheur de protection de la section 6.
-- L'administrateur, lui, peut écrire directement (SQL Editor
-- ou application admin), voir la section 8.

create or replace function public.enregistrer_verification_mecanicien(
  p_statut text,
  p_photo_url text default null,
  p_motif text default null,
  p_resume text default null
)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  if p_statut not in ('verifie', 'a_verifier', 'refuse') then
    raise exception 'Statut de vérification invalide : %', p_statut;
  end if;

  update public.mecaniciens
  set statut_verification = p_statut,
      photo_garage_url = coalesce(p_photo_url, photo_garage_url),
      motif_refus = p_motif,
      resume_verification_ia = p_resume,
      date_verification = timezone('utc', now())
  where id = auth.uid();
end;
$$;

grant execute on function public.enregistrer_verification_mecanicien(
  text, text, text, text
) to authenticated;

-- ============================================================
-- 6. Protection : personne ne peut se vérifier tout seul
-- ============================================================
-- Déclencheur qui bloque toute écriture directe sur les
-- colonnes de vérification, sauf :
--   - la fonction de la section 5 (elle tourne en postgres),
--   - l'administrateur (est_admin = true dans profils),
--   - les requêtes du tableau de bord (rôle postgres).
-- La photo (photo_garage_url) n'est pas protégée : c'est une
-- preuve, pas un verdict. La position confirmée non plus :
-- c'est le statut de vérification qui est la vraie porte, et
-- un GPS peut toujours être simulé par un téléphone rooté —
-- l'objectif ici est d'arrêter les faux comptes occasionnels,
-- pas un attaquant déterminé.

create or replace function public.proteger_verification_mecanicien()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_est_admin boolean;
begin
  -- Pas de changement sur les colonnes protégées : on laisse
  -- passer (modification du téléphone, des horaires...).
  if old.statut_verification is not distinct from new.statut_verification
    and old.date_verification is not distinct from new.date_verification
    and old.motif_refus is not distinct from new.motif_refus
    and old.resume_verification_ia is not distinct from new.resume_verification_ia then
    return new;
  end if;

  -- La fonction de vérification et le tableau de bord tournent
  -- en postgres : on laisse passer.
  if current_user = 'postgres' then
    return new;
  end if;

  -- L'administrateur peut valider ou refuser un compte.
  select p.est_admin into v_est_admin
  from public.profils p
  where p.id = auth.uid();

  if coalesce(v_est_admin, false) then
    return new;
  end if;

  raise exception 'Le statut de vérification ne peut pas être modifié directement.';
end;
$$;

drop trigger if exists proteger_verification_mecanicien
on public.mecaniciens;

create trigger proteger_verification_mecanicien
before update on public.mecaniciens
for each row
execute function public.proteger_verification_mecanicien();

-- ============================================================
-- 7. Row Level Security
-- ============================================================

-- Un mécanicien voit ses propres données, même avant d'être
-- vérifié (sinon il ne verrait plus son compte dès que la
-- politique publique ci-dessous exige la vérification).
drop policy if exists "Un mécanicien voit ses propres données"
on public.mecaniciens;

create policy "Un mécanicien voit ses propres données"
on public.mecaniciens
for select
to authenticated
using (auth.uid() = id);

-- La liste publique ne montre plus que les mécaniciens
-- vérifiés, avec position confirmée et abonnement actif.
-- (Remplace la politique de la migration 001 — attention au
-- nom exact, avec l'accent sur « mécaniciens », sinon
-- l'ancienne politique resterait active et les faux comptes
-- resteraient visibles.)
drop policy if exists "Les mécaniciens visibles sont consultables"
on public.mecaniciens;

create policy "Les mécaniciens visibles sont consultables"
on public.mecaniciens
for select
to anon, authenticated
using (
  est_visible = true
  and abonnement_actif = true
  and statut_verification = 'verifie'
  and position_confirmee = true
);

-- L'administrateur voit tous les mécaniciens, y compris ceux
-- en attente de vérification.
drop policy if exists "L'administrateur voit tous les mécaniciens"
on public.mecaniciens;

create policy "L'administrateur voit tous les mécaniciens"
on public.mecaniciens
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

-- La politique de modification de la migration 001 reste :
-- un mécanicien modifie seulement sa propre ligne. Le
-- déclencheur de la section 6 bloque en plus les colonnes
-- de vérification.

-- ============================================================
-- 8. Recherche géographique : seuls les vérifiés apparaissent
-- ============================================================
-- Remplace la version de la migration 005. Les paramètres ne
-- changent pas ; le résultat gagne deux colonnes
-- (statut_verification, position_confirmee) pour que
-- l'application puisse filtrer une deuxième fois côté client.
-- On doit supprimer la fonction avant de la recréer : ajouter
-- des colonnes au résultat change son type, et
-- CREATE OR REPLACE ne permet pas ça.

drop function if exists public.mecaniciens_a_proximite(
  double precision,
  double precision,
  double precision,
  text,
  boolean
);

create function public.mecaniciens_a_proximite(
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
  distance_km double precision,
  statut_verification text,
  position_confirmee boolean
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
      ) as distance_km,

      m.statut_verification,
      m.position_confirmee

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
      and m.statut_verification = 'verifie'
      and m.position_confirmee = true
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
-- 9. Requêtes admin (à copier dans le SQL Editor, en
--    remplaçant <id-mecanicien> par l'id du compte)
-- ============================================================
-- Lister les comptes en attente de vérification :
--   select id, nom_garage, telephone, photo_garage_url,
--          statut_verification, position_confirmee
--   from public.mecaniciens
--   where statut_verification = 'a_verifier'
--   order by created_at asc;
--
-- Valider un compte (après avoir regardé sa photo) :
--   update public.mecaniciens
--   set statut_verification = 'verifie',
--       date_verification = timezone('utc', now())
--   where id = '<id-mecanicien>';
--   (Le garage devient visible dès que sa position est
--   confirmée au garage. S'il ne l'a pas encore confirmée,
--   il doit appuyer sur le bouton dans son espace.)
--
-- Refuser un compte :
--   update public.mecaniciens
--   set statut_verification = 'refuse',
--       motif_refus = 'La photo ne montre pas un garage.',
--       date_verification = timezone('utc', now())
--   where id = '<id-mecanicien>';
--
-- Faire confiance à un mécanicien que tu connais déjà
-- (il apparaît tout de suite sur la carte) :
--   update public.mecaniciens
--   set statut_verification = 'verifie',
--       position_confirmee = true,
--       date_verification = timezone('utc', now()),
--       date_confirmation_position = timezone('utc', now())
--   where id = '<id-mecanicien>';
--   (À utiliser seulement si tu connais le mécanicien et si
--   sa position enregistrée est bien celle de son garage.
--   Sinon, laisse-le confirmer sa position lui-même.)
