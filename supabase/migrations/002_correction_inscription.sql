-- ============================================================
-- MécanoBF - Correction de la création des profils
-- ============================================================

create or replace function public.creer_profil_apres_inscription()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  type_compte_inscrit public.type_compte;
begin
  begin
    type_compte_inscrit := coalesce(
      new.raw_user_meta_data ->> 'type_compte',
      'client'
    )::public.type_compte;
  exception
    when invalid_text_representation then
      type_compte_inscrit := 'client'::public.type_compte;
  end;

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
    coalesce(
      new.phone,
      new.raw_user_meta_data ->> 'telephone'
    ),
    type_compte_inscrit,
    coalesce(
      new.raw_user_meta_data ->> 'langue',
      'fr'
    ),
    new.raw_user_meta_data ->> 'ville_principale'
  )
  on conflict (id) do update set
    email = excluded.email,
    nom_complet = excluded.nom_complet,
    telephone = excluded.telephone,
    type_compte = excluded.type_compte,
    langue = excluded.langue,
    ville_principale = excluded.ville_principale,
    updated_at = timezone('utc', now());

  return new;
end;
$$;

drop trigger if exists declencheur_creer_profil_apres_inscription
on auth.users;

create trigger declencheur_creer_profil_apres_inscription
after insert on auth.users
for each row
execute function public.creer_profil_apres_inscription();
