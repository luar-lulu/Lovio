create table if not exists public.relationship_disconnect_requests (
  id uuid primary key default gen_random_uuid(),
  relationship_id uuid not null references public.relationships(id) on delete cascade,
  requester_profile_id uuid not null references public.user_profiles(id) on delete cascade,
  partner_profile_id uuid not null references public.user_profiles(id) on delete cascade,
  requested_at timestamptz not null default now(),
  confirmable_at timestamptz not null,
  canceled_at timestamptz,
  confirmed_at timestamptz
);

create index if not exists relationship_disconnect_requests_relationship_idx
on public.relationship_disconnect_requests (relationship_id, requested_at desc);
