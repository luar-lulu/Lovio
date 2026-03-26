alter table public.list_collections
add column if not exists sort_order integer not null default 0;

with ordered as (
  select
    id,
    row_number() over (
      partition by relationship_id
      order by created_at asc, id asc
    ) - 1 as next_sort_order
  from public.list_collections
)
update public.list_collections lc
set sort_order = ordered.next_sort_order
from ordered
where lc.id = ordered.id;
