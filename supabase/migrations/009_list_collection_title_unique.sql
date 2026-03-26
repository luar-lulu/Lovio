create unique index if not exists list_collections_relationship_title_unique
on public.list_collections (relationship_id, lower(title));
