-- ============================================================
-- Migration 008 — Nouvelles spécialités : collage à chaud et lavage
-- ============================================================
--
-- Deux nouvelles spécialités, avec leur prix mensuel :
-- - collage à chaud (pneus voiture et moto) : 1 750 FCFA/mois ;
-- - lavage : 450 FCFA/mois.
-- La règle reste la même : un mécanicien avec plusieurs
-- spécialités paie le prix de sa spécialité la plus chère
-- (camion 6 500 > voiture 4 500 > moto 2 000 > collage à chaud
-- 1 750 > lavage 450 FCFA/mois). Voir ConstantesApplication.
--
-- 1. La contrainte CHECK de la migration 001 n'autorisait que
--    'moto', 'voiture' et 'camion' : elle est remplacée pour
--    autoriser les cinq spécialités.
-- 2. La fonction creer_abonnement_essai (migration 005) est mise
--    à jour avec les cinq prix, pour les futurs inscrits.
-- Les abonnements déjà créés ne changent pas : aucun mécanicien
-- existant ne peut avoir les nouvelles spécialités (la contrainte
-- CHECK les bloquait jusqu'ici).

-- 1. Contrainte sur mecaniciens.specialites : autoriser les 5 valeurs.
-- La contrainte créée par la migration 001 n'a pas de nom explicite
-- (nom automatique Postgres) : on la retrouve par sa définition.
do $$
declare
  nom_contrainte text;
begin
  select conname into nom_contrainte
  from pg_constraint
  where conrelid = 'public.mecaniciens'::regclass
    and contype = 'c'
    and pg_get_constraintdef(oid) like '%specialites%'
    and pg_get_constraintdef(oid) like '%camion%';

  if nom_contrainte is not null then
    execute format(
      'alter table public.mecaniciens drop constraint %I',
      nom_contrainte
    );
  end if;
end
$$;

alter table public.mecaniciens
  drop constraint if exists mecaniciens_specialites_check;

alter table public.mecaniciens
  add constraint mecaniciens_specialites_check check (
    cardinality(specialites) >= 1
    and specialites <@ array[
      'moto', 'voiture', 'camion', 'collage_chaud', 'lavage'
    ]::text[]
  );

-- 2. Prix de l'essai gratuit pour les futurs inscrits.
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
    when 'moto' = any (new.specialites) then 2000
    when 'collage_chaud' = any (new.specialites) then 1750
    when 'lavage' = any (new.specialites) then 450
    else 450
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

-- Le déclencheur declencheur_abonnement_essai (migration 005) appelle
-- déjà cette fonction : il continue de fonctionner sans changement.

comment on column public.abonnements.prix_fcfa is
'Prix mensuel en FCFA au moment de l''abonnement : 6 500 (camion),
4 500 (voiture), 2 000 (moto), 1 750 (collage à chaud),
450 (lavage) — celui de la spécialité la plus chère du
mécanicien. Voir ConstantesApplication.';
