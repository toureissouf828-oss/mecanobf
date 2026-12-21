-- ============================================================
-- MécanoBF - Contacts, avis et espace mécanicien
-- ============================================================

-- ============================================================
-- Table des contacts
--
-- Elle sert à vérifier qu'un client a effectivement contacté
-- un mécanicien avant de pouvoir publier un avis.
-- ============================================================

create table if not exists public.contacts_mecaniciens (
  id uuid primary key default gen_random_uuid(),

  client_id uuid not null references public.profils(id)
    on delete cascade,

  mecanicien_id uuid not null references public.mecaniciens(id)
    on delete cascade,

  canal text not null
    check (canal in ('telephone', 'whatsapp')),

  contacte_le timestamptz not null default timezone('utc', now()),

  created_at timestamptz not null default timezone('utc', now()),
  updated_at timestamptz not null default timezone('utc', now()),

  constraint un_contact_client_mecanicien
    unique (client_id, mecanicien_id)
);

create index if not exists index_contacts_client
on public.contacts_mecaniciens(client_id);

create index if not exists index_contacts_mecanicien
on public.contacts_mecaniciens(mecanicien_id);

-- ============================================================
-- Trigger updated_at
-- ============================================================

drop trigger if exists declencheur_contacts_updated_at
on public.contacts_mecaniciens;

create trigger declencheur_contacts_updated_at
before update on public.contacts_mecaniciens
for each row
execute function public.mettre_a_jour_updated_at();

-- ============================================================
-- RLS
-- ============================================================

alter table public.contacts_mecaniciens enable row level security;

-- Un client peut enregistrer uniquement un contact effectué
-- avec son propre compte.
drop policy if exists "Un client peut enregistrer un contact"
on public.contacts_mecaniciens;

create policy "Un client peut enregistrer un contact"
on public.contacts_mecaniciens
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

-- Un client peut mettre à jour son contact existant.
drop policy if exists "Un client peut mettre a jour son contact"
on public.contacts_mecaniciens;

create policy "Un client peut mettre a jour son contact"
on public.contacts_mecaniciens
for update
to authenticated
using (auth.uid() = client_id)
with check (auth.uid() = client_id);

-- Un client peut voir ses propres contacts.
drop policy if exists "Un client peut voir ses contacts"
on public.contacts_mecaniciens;

create policy "Un client peut voir ses contacts"
on public.contacts_mecaniciens
for select
to authenticated
using (auth.uid() = client_id);

-- ============================================================
-- Autorisation de publication des avis
-- ============================================================

drop policy if exists "Un client peut creer un avis apres contact"
on public.avis;

create policy "Un client peut creer un avis apres contact"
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
  and exists (
    select 1
    from public.contacts_mecaniciens c
    where c.client_id = auth.uid()
      and c.mecanicien_id = avis.mecanicien_id
  )
);

-- ============================================================
-- Mise à jour des permissions
-- ============================================================

grant select, insert, update
on public.contacts_mecaniciens
to authenticated;

grant select, insert, update, delete
on public.avis
to authenticated;

-- ============================================================
-- Fonction permettant de savoir si un client peut laisser un avis
-- ============================================================

create or replace function public.client_peut_laisser_avis(
  identifiant_mecanicien uuid
)
returns boolean
language sql
security invoker
set search_path = public
as $$
  select exists (
    select 1
    from public.contacts_mecaniciens c
    where c.client_id = auth.uid()
      and c.mecanicien_id = identifiant_mecanicien
  );
$$;

grant execute on function public.client_peut_laisser_avis(uuid)
to authenticated;
