-- ============================================================
-- Migration 007 — Disponibilité automatique et manuelle
-- (étape 11)
-- ============================================================
-- Problème : le mécanicien n'avait qu'un interrupteur
-- « Disponible maintenant », sans horaires automatiques.
-- Quand il oubliait de l'éteindre le soir, les clients le
-- voyaient disponible toute la nuit ; quand il oubliait de
-- l'allumer le matin, ils le voyaient indisponible alors
-- qu'il travaillait.
--
-- Nouveau réglage, dans les paramètres du mécanicien
-- (nulle part ailleurs : pas d'interrupteur rapide sur
-- l'accueil) :
--   - Mode 'manuel' (défaut) : un interrupteur
--     « Je suis disponible » que le mécanicien allume quand
--     il arrive au travail et éteint quand il part. Pour
--     les mécaniciens dont les horaires ne sont pas fixes.
--   - Mode 'auto' : le mécanicien indique une heure
--     d'ouverture et une heure de fermeture (par exemple
--     07:00 et 18:00). L'application calcule toute seule :
--     dans les horaires -> « Disponible », en dehors ->
--     « Pas disponible ». Si la fermeture est après minuit
--     (par exemple 18:00 à 02:00), l'intervalle passe
--     minuit.
--
-- Pour les mécaniciens déjà inscrits, rien ne change : le
-- mode reste 'manuel' et l'interrupteur reprend leur
-- disponibilité actuelle (colonne est_disponible).
--
-- Les heures sont comparées à l'heure du serveur
-- (localtime), qui est en UTC : c'est aussi l'heure locale
-- au Burkina Faso (UTC+0), donc le calcul est juste pour
-- les utilisateurs du pays.
--
-- Pour appliquer cette migration dans Supabase :
--   Tableau de bord Supabase > SQL Editor > coller ce fichier
--   > Run.
-- ============================================================

-- ============================================================
-- 1. Nouvelles colonnes dans la table 'mecaniciens'
-- ============================================================

alter table public.mecaniciens
add column if not exists mode_disponibilite text not null
  default 'manuel'
  check (mode_disponibilite in ('manuel', 'auto'));

comment on column public.mecaniciens.mode_disponibilite is
'Mode de disponibilité (étape 11) : manuel (interrupteur Je suis disponible) ou auto (horaires d ouverture et de fermeture).';

alter table public.mecaniciens
add column if not exists heure_ouverture time not null
  default '07:00';

comment on column public.mecaniciens.heure_ouverture is
'Heure d ouverture en mode auto (étape 11), par exemple 07:00.';

alter table public.mecaniciens
add column if not exists heure_fermeture time not null
  default '18:00';

comment on column public.mecaniciens.heure_fermeture is
'Heure de fermeture en mode auto (étape 11), par exemple 18:00. Si elle est avant ou égale à l heure d ouverture, l intervalle passe minuit (exemple : 18:00 à 02:00).';

alter table public.mecaniciens
add column if not exists disponible_manuel boolean not null
  default true;

comment on column public.mecaniciens.disponible_manuel is
'Valeur de l interrupteur Je suis disponible en mode manuel (étape 11).';

-- ============================================================
-- 2. Mécaniciens existants : mode manuel, avec leur
--    disponibilité actuelle
-- ============================================================
-- Le mode reste 'manuel' (défaut) et l'interrupteur reprend
-- la valeur de est_disponible : un mécanicien qui était
-- disponible le reste, un indisponible le reste aussi.

update public.mecaniciens
set disponible_manuel = est_disponible;

-- ============================================================
-- 3. Recherche géographique : la disponibilité calculée
-- ============================================================
-- Remplace la version de la migration 006. Les paramètres ne
-- changent pas ; le résultat gagne quatre colonnes
-- (mode_disponibilite, heure_ouverture, heure_fermeture,
-- disponible_manuel) pour que l'application puisse calculer
-- la disponibilité côté client, et le filtre
-- 'seulement_disponibles' utilise la disponibilité calculée
-- (mode auto : dans les horaires ; mode manuel :
-- l'interrupteur) au lieu de la simple colonne
-- est_disponible.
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
  position_confirmee boolean,
  mode_disponibilite text,
  heure_ouverture time,
  heure_fermeture time,
  disponible_manuel boolean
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
      m.position_confirmee,
      m.mode_disponibilite,
      m.heure_ouverture,
      m.heure_fermeture,
      m.disponible_manuel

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
        or
        -- Disponibilité calculée (étape 11) : en mode auto,
        -- dans les horaires d'ouverture (avec passage de
        -- minuit si la fermeture est avant ou égale à
        -- l'ouverture) ; en mode manuel, l'interrupteur.
        case
          when m.mode_disponibilite = 'auto' then
            case
              when m.heure_fermeture <= m.heure_ouverture then
                (localtime >= m.heure_ouverture
                  or localtime <= m.heure_fermeture)
              else
                (localtime >= m.heure_ouverture
                  and localtime <= m.heure_fermeture)
            end
          else
            m.disponible_manuel
        end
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
