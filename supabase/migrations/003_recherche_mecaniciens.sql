-- ============================================================
-- MécanoBF - Recherche géographique améliorée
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
