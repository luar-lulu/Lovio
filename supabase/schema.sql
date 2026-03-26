create extension if not exists "pgcrypto";

create type public.relationship_type as enum ('couple');
create type public.relationship_status as enum ('pending', 'active', 'archived');
create type public.record_visibility as enum ('self', 'couple');
create type public.list_item_status as enum ('wishlist', 'done');
create type public.recommendation_category as enum ('restaurant', 'travel');
create type public.calendar_event_type as enum ('anniversary', 'birthday', 'meeting_day', 'period', 'custom');

create table public.user_profiles (
  id uuid primary key default gen_random_uuid(),
  auth_user_id uuid not null unique references auth.users(id) on delete cascade,
  nickname text not null,
  avatar_url text,
  city text,
  gender text,
  birthday text,
  wallpaper_url text,
  timezone text default 'Asia/Shanghai',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.relationships (
  id uuid primary key default gen_random_uuid(),
  type public.relationship_type not null default 'couple',
  status public.relationship_status not null default 'pending',
  invite_code text not null unique,
  start_date date,
  created_by uuid not null references public.user_profiles(id) on delete restrict,
  created_at timestamptz not null default now()
);

create table public.relationship_members (
  id uuid primary key default gen_random_uuid(),
  relationship_id uuid not null references public.relationships(id) on delete cascade,
  user_profile_id uuid not null references public.user_profiles(id) on delete cascade,
  role text not null default 'member',
  joined_at timestamptz not null default now(),
  unique (relationship_id, user_profile_id)
);

create table public.diary_entries (
  id uuid primary key default gen_random_uuid(),
  relationship_id uuid not null references public.relationships(id) on delete cascade,
  author_profile_id uuid not null references public.user_profiles(id) on delete cascade,
  visibility public.record_visibility not null default 'couple',
  content text not null,
  image_url text,
  tags text[] not null default '{}',
  is_sweet_moment boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.whisper_entries (
  id uuid primary key default gen_random_uuid(),
  relationship_id uuid not null references public.relationships(id) on delete cascade,
  author_profile_id uuid not null references public.user_profiles(id) on delete cascade,
  visibility public.record_visibility not null default 'couple',
  content text not null,
  image_url text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.mood_entries (
  id uuid primary key default gen_random_uuid(),
  relationship_id uuid not null references public.relationships(id) on delete cascade,
  author_profile_id uuid not null references public.user_profiles(id) on delete cascade,
  visibility public.record_visibility not null default 'couple',
  mood_key text not null,
  custom_label text,
  note text,
  audio_url text,
  created_at timestamptz not null default now()
);

create table public.music_shares (
  id uuid primary key default gen_random_uuid(),
  relationship_id uuid not null references public.relationships(id) on delete cascade,
  author_profile_id uuid not null references public.user_profiles(id) on delete cascade,
  visibility public.record_visibility not null default 'couple',
  song_title text not null,
  source_url text not null,
  note text,
  created_at timestamptz not null default now()
);

create table public.movie_items (
  id uuid primary key default gen_random_uuid(),
  relationship_id uuid not null references public.relationships(id) on delete cascade,
  creator_profile_id uuid not null references public.user_profiles(id) on delete cascade,
  title text not null,
  reason text,
  status public.list_item_status not null default 'wishlist',
  created_at timestamptz not null default now()
);

create table public.movie_reviews (
  id uuid primary key default gen_random_uuid(),
  movie_item_id uuid not null references public.movie_items(id) on delete cascade,
  reviewer_profile_id uuid not null references public.user_profiles(id) on delete cascade,
  score numeric(2,1) check (score >= 0 and score <= 5),
  review text,
  created_at timestamptz not null default now(),
  unique (movie_item_id, reviewer_profile_id)
);

create table public.recommendation_items (
  id uuid primary key default gen_random_uuid(),
  relationship_id uuid not null references public.relationships(id) on delete cascade,
  creator_profile_id uuid not null references public.user_profiles(id) on delete cascade,
  category public.recommendation_category not null,
  title text not null,
  reason text,
  status public.list_item_status not null default 'wishlist',
  created_at timestamptz not null default now()
);

create table public.recommendation_reviews (
  id uuid primary key default gen_random_uuid(),
  recommendation_item_id uuid not null references public.recommendation_items(id) on delete cascade,
  reviewer_profile_id uuid not null references public.user_profiles(id) on delete cascade,
  score numeric(2,1) check (score >= 0 and score <= 5),
  review text,
  created_at timestamptz not null default now(),
  unique (recommendation_item_id, reviewer_profile_id)
);

create table public.calendar_events (
  id uuid primary key default gen_random_uuid(),
  relationship_id uuid not null references public.relationships(id) on delete cascade,
  creator_profile_id uuid not null references public.user_profiles(id) on delete cascade,
  type public.calendar_event_type not null,
  title text not null,
  event_date date not null,
  is_shared boolean not null default true,
  note text,
  reminder_enabled boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.experience_logs (
  id uuid primary key default gen_random_uuid(),
  user_profile_id uuid not null references public.user_profiles(id) on delete cascade,
  action_type text not null,
  points integer not null,
  created_at timestamptz not null default now()
);

create table public.user_levels (
  user_profile_id uuid primary key references public.user_profiles(id) on delete cascade,
  total_points integer not null default 0,
  level integer not null default 1,
  updated_at timestamptz not null default now()
);

create table public.push_device_tokens (
  id uuid primary key default gen_random_uuid(),
  user_profile_id uuid not null references public.user_profiles(id) on delete cascade,
  platform text not null,
  push_token text not null,
  device_name text,
  updated_at timestamptz not null default now(),
  created_at timestamptz not null default now(),
  unique (user_profile_id, push_token)
);

create table public.voice_call_quality_logs (
  id uuid primary key default gen_random_uuid(),
  relationship_id uuid not null references public.relationships(id) on delete cascade,
  caller_profile_id uuid references public.user_profiles(id) on delete set null,
  callee_profile_id uuid references public.user_profiles(id) on delete set null,
  call_id text,
  avg_score numeric(5,2),
  avg_rtt_ms numeric(8,2),
  avg_jitter_ms numeric(8,2),
  avg_packet_loss_rate numeric(8,5),
  sample_count integer not null default 0,
  created_at timestamptz not null default now()
);

create index idx_relationship_members_user on public.relationship_members (user_profile_id);
create index idx_diary_entries_relationship_created on public.diary_entries (relationship_id, created_at desc);
create index idx_whisper_entries_relationship_created on public.whisper_entries (relationship_id, created_at desc);
create index idx_mood_entries_relationship_created on public.mood_entries (relationship_id, created_at desc);
create index idx_calendar_events_relationship_date on public.calendar_events (relationship_id, event_date);
create index idx_push_device_tokens_profile on public.push_device_tokens (user_profile_id);
create index idx_voice_call_quality_relationship_created on public.voice_call_quality_logs (relationship_id, created_at desc);

alter table public.user_profiles enable row level security;
alter table public.relationships enable row level security;
alter table public.relationship_members enable row level security;
alter table public.diary_entries enable row level security;
alter table public.whisper_entries enable row level security;
alter table public.mood_entries enable row level security;
alter table public.music_shares enable row level security;
alter table public.movie_items enable row level security;
alter table public.movie_reviews enable row level security;
alter table public.recommendation_items enable row level security;
alter table public.recommendation_reviews enable row level security;
alter table public.calendar_events enable row level security;
alter table public.experience_logs enable row level security;
alter table public.user_levels enable row level security;
alter table public.push_device_tokens enable row level security;
alter table public.voice_call_quality_logs enable row level security;

create or replace function public.is_relationship_member(target_relationship_id uuid)
returns boolean
language sql
stable
as $$
  select exists (
    select 1
    from public.relationship_members rm
    join public.user_profiles up on up.id = rm.user_profile_id
    where rm.relationship_id = target_relationship_id
      and up.auth_user_id = auth.uid()
  );
$$;

create policy "profiles_select_self"
on public.user_profiles
for select
using (auth.uid() = auth_user_id);

create policy "profiles_insert_self"
on public.user_profiles
for insert
with check (auth.uid() = auth_user_id);

create policy "profiles_update_self"
on public.user_profiles
for update
using (auth.uid() = auth_user_id);

create policy "relationship_member_access"
on public.relationships
for select
using (public.is_relationship_member(id));

create policy "relationship_creator_insert"
on public.relationships
for insert
with check (
  exists (
    select 1
    from public.user_profiles up
    where up.id = created_by and up.auth_user_id = auth.uid()
  )
);

create policy "relationship_members_select"
on public.relationship_members
for select
using (public.is_relationship_member(relationship_id));

create policy "relationship_members_insert_self"
on public.relationship_members
for insert
with check (
  exists (
    select 1
    from public.user_profiles up
    where up.id = user_profile_id and up.auth_user_id = auth.uid()
  )
);

create policy "diary_select_visible"
on public.diary_entries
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

create policy "diary_insert_author"
on public.diary_entries
for insert
with check (
  public.is_relationship_member(relationship_id)
  and exists (
    select 1
    from public.user_profiles up
    where up.id = author_profile_id and up.auth_user_id = auth.uid()
  )
);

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

create policy "mood_select_visible"
on public.mood_entries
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

create policy "mood_insert_author"
on public.mood_entries
for insert
with check (
  public.is_relationship_member(relationship_id)
  and exists (
    select 1
    from public.user_profiles up
    where up.id = author_profile_id and up.auth_user_id = auth.uid()
  )
);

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

create policy "movie_items_member_access"
on public.movie_items
for all
using (public.is_relationship_member(relationship_id))
with check (public.is_relationship_member(relationship_id));

create policy "movie_reviews_member_access"
on public.movie_reviews
for all
using (
  exists (
    select 1
    from public.movie_items mi
    where mi.id = movie_item_id
      and public.is_relationship_member(mi.relationship_id)
  )
)
with check (
  exists (
    select 1
    from public.movie_items mi
    where mi.id = movie_item_id
      and public.is_relationship_member(mi.relationship_id)
  )
);

create policy "recommendation_items_member_access"
on public.recommendation_items
for all
using (public.is_relationship_member(relationship_id))
with check (public.is_relationship_member(relationship_id));

create policy "recommendation_reviews_member_access"
on public.recommendation_reviews
for all
using (
  exists (
    select 1
    from public.recommendation_items ri
    where ri.id = recommendation_item_id
      and public.is_relationship_member(ri.relationship_id)
  )
)
with check (
  exists (
    select 1
    from public.recommendation_items ri
    where ri.id = recommendation_item_id
      and public.is_relationship_member(ri.relationship_id)
  )
);

create policy "calendar_member_access"
on public.calendar_events
for all
using (public.is_relationship_member(relationship_id))
with check (public.is_relationship_member(relationship_id));

create policy "experience_self_access"
on public.experience_logs
for all
using (
  exists (
    select 1
    from public.user_profiles up
    where up.id = user_profile_id and up.auth_user_id = auth.uid()
  )
)
with check (
  exists (
    select 1
    from public.user_profiles up
    where up.id = user_profile_id and up.auth_user_id = auth.uid()
  )
);

create policy "level_self_access"
on public.user_levels
for all
using (
  exists (
    select 1
    from public.user_profiles up
    where up.id = user_profile_id and up.auth_user_id = auth.uid()
  )
)
with check (
  exists (
    select 1
    from public.user_profiles up
    where up.id = user_profile_id and up.auth_user_id = auth.uid()
  )
);

create policy "push_tokens_self_access"
on public.push_device_tokens
for all
using (
  exists (
    select 1
    from public.user_profiles up
    where up.id = user_profile_id and up.auth_user_id = auth.uid()
  )
)
with check (
  exists (
    select 1
    from public.user_profiles up
    where up.id = user_profile_id and up.auth_user_id = auth.uid()
  )
);

create policy "voice_call_quality_member_access"
on public.voice_call_quality_logs
for all
using (public.is_relationship_member(relationship_id))
with check (public.is_relationship_member(relationship_id));
