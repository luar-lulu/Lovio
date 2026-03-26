create table if not exists public.push_device_tokens (
  id uuid primary key default gen_random_uuid(),
  user_profile_id uuid not null references public.user_profiles(id) on delete cascade,
  platform text not null,
  push_token text not null,
  device_name text,
  updated_at timestamptz not null default now(),
  created_at timestamptz not null default now(),
  unique (user_profile_id, push_token)
);

create table if not exists public.voice_call_quality_logs (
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

create index if not exists idx_push_device_tokens_profile on public.push_device_tokens (user_profile_id);
create index if not exists idx_voice_call_quality_relationship_created
  on public.voice_call_quality_logs (relationship_id, created_at desc);

alter table public.push_device_tokens enable row level security;
alter table public.voice_call_quality_logs enable row level security;

do $$
begin
  if not exists (
    select 1
    from pg_policies
    where schemaname = 'public' and tablename = 'push_device_tokens'
      and policyname = 'push_tokens_self_access'
  ) then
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
  end if;
end
$$;

do $$
begin
  if not exists (
    select 1
    from pg_policies
    where schemaname = 'public' and tablename = 'voice_call_quality_logs'
      and policyname = 'voice_call_quality_member_access'
  ) then
    create policy "voice_call_quality_member_access"
    on public.voice_call_quality_logs
    for all
    using (public.is_relationship_member(relationship_id))
    with check (public.is_relationship_member(relationship_id));
  end if;
end
$$;
