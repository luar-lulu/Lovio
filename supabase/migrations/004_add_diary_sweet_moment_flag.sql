alter table public.diary_entries
add column if not exists is_sweet_moment boolean not null default false;
