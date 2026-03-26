create table if not exists public.whisper_entries (
  id uuid primary key default gen_random_uuid(),
  relationship_id uuid not null references public.relationships(id) on delete cascade,
  author_profile_id uuid not null references public.user_profiles(id) on delete cascade,
  visibility public.record_visibility not null default 'couple',
  content text not null,
  image_url text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.music_shares (
  id uuid primary key default gen_random_uuid(),
  relationship_id uuid not null references public.relationships(id) on delete cascade,
  author_profile_id uuid not null references public.user_profiles(id) on delete cascade,
  visibility public.record_visibility not null default 'couple',
  song_title text not null,
  source_url text not null,
  note text,
  created_at timestamptz not null default now()
);

create index if not exists idx_whisper_entries_relationship_created
on public.whisper_entries (relationship_id, created_at desc);

alter table public.whisper_entries enable row level security;
alter table public.music_shares enable row level security;

do $$
begin
  if not exists (
    select 1
    from pg_policies
    where schemaname = 'public' and tablename = 'whisper_entries'
      and policyname = 'whisper_select_visible'
  ) then
    create policy "whisper_select_visible"
    on public.whisper_entries
    for select
    using (
      public.is_relationship_member(relationship_id)
      and (
        visibility = 'couple'
        or exists (
          select 1
          from public.user_profiles up
          where up.id = author_profile_id and up.auth_user_id = auth.uid()
        )
      )
    );
  end if;
end
$$;

do $$
begin
  if not exists (
    select 1
    from pg_policies
    where schemaname = 'public' and tablename = 'whisper_entries'
      and policyname = 'whisper_insert_author'
  ) then
    create policy "whisper_insert_author"
    on public.whisper_entries
    for insert
    with check (
      public.is_relationship_member(relationship_id)
      and exists (
        select 1
        from public.user_profiles up
        where up.id = author_profile_id and up.auth_user_id = auth.uid()
      )
    );
  end if;
end
$$;

do $$
begin
  if not exists (
    select 1
    from pg_policies
    where schemaname = 'public' and tablename = 'music_shares'
      and policyname = 'music_select_visible'
  ) then
    create policy "music_select_visible"
    on public.music_shares
    for select
    using (
      public.is_relationship_member(relationship_id)
      and (
        visibility = 'couple'
        or exists (
          select 1
          from public.user_profiles up
          where up.id = author_profile_id and up.auth_user_id = auth.uid()
        )
      )
    );
  end if;
end
$$;

do $$
begin
  if not exists (
    select 1
    from pg_policies
    where schemaname = 'public' and tablename = 'music_shares'
      and policyname = 'music_insert_author'
  ) then
    create policy "music_insert_author"
    on public.music_shares
    for insert
    with check (
      public.is_relationship_member(relationship_id)
      and exists (
        select 1
        from public.user_profiles up
        where up.id = author_profile_id and up.auth_user_id = auth.uid()
      )
    );
  end if;
end
$$;
