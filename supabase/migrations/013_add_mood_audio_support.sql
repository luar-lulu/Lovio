alter table if exists public.mood_entries
  add column if not exists audio_url text;

insert into storage.buckets (id, name, public)
values ('mood-audios', 'mood-audios', true)
on conflict (id) do nothing;

do $$
begin
  if not exists (
    select 1
    from pg_policies
    where schemaname = 'storage'
      and tablename = 'objects'
      and policyname = 'mood_audios_public_read'
  ) then
    create policy "mood_audios_public_read"
    on storage.objects
    for select
    using (bucket_id = 'mood-audios');
  end if;
end
$$;

do $$
begin
  if not exists (
    select 1
    from pg_policies
    where schemaname = 'storage'
      and tablename = 'objects'
      and policyname = 'mood_audios_auth_insert'
  ) then
    create policy "mood_audios_auth_insert"
    on storage.objects
    for insert
    to authenticated
    with check (bucket_id = 'mood-audios');
  end if;
end
$$;
