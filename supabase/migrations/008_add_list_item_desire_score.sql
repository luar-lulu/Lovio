alter table public.movie_items
add column if not exists desire_score numeric(2,1) not null default 3.0;

alter table public.recommendation_items
add column if not exists desire_score numeric(2,1) not null default 3.0;
