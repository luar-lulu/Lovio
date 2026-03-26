create table if not exists public.list_collections (
  id uuid primary key default gen_random_uuid(),
  relationship_id uuid not null references public.relationships(id) on delete cascade,
  title text not null,
  kind text not null check (kind in ('movie', 'recommendation')),
  created_at timestamptz not null default now()
);

alter table public.list_collections enable row level security;

alter table public.movie_items
add column if not exists collection_id uuid references public.list_collections(id) on delete cascade;

alter table public.recommendation_items
add column if not exists collection_id uuid references public.list_collections(id) on delete cascade;

insert into public.list_collections (relationship_id, title, kind)
select distinct relationship_id, '电影清单', 'movie'
from public.movie_items mi
where not exists (
  select 1
  from public.list_collections lc
  where lc.relationship_id = mi.relationship_id
    and lc.kind = 'movie'
);

insert into public.list_collections (relationship_id, title, kind)
select distinct relationship_id, '种草餐厅', 'recommendation'
from public.recommendation_items ri
where not exists (
  select 1
  from public.list_collections lc
  where lc.relationship_id = ri.relationship_id
    and lc.kind = 'recommendation'
);

update public.movie_items mi
set collection_id = lc.id
from public.list_collections lc
where mi.collection_id is null
  and lc.relationship_id = mi.relationship_id
  and lc.kind = 'movie';

update public.recommendation_items ri
set collection_id = lc.id
from public.list_collections lc
where ri.collection_id is null
  and lc.relationship_id = ri.relationship_id
  and lc.kind = 'recommendation';

create policy "list_collections_member_access"
on public.list_collections
for all
using (public.is_relationship_member(relationship_id))
with check (public.is_relationship_member(relationship_id));
