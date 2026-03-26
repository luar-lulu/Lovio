insert into storage.buckets (id, name, public)
values ('diary-images', 'diary-images', true)
on conflict (id) do nothing;

do $$
begin
  if not exists (
    select 1
    from pg_policies
    where schemaname = 'storage'
      and tablename = 'objects'
      and policyname = 'diary_images_public_read'
  ) then
    create policy "diary_images_public_read"
    on storage.objects
    for select
    using (bucket_id = 'diary-images');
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
      and policyname = 'diary_images_auth_insert'
  ) then
    create policy "diary_images_auth_insert"
    on storage.objects
    for insert
    to authenticated
    with check (bucket_id = 'diary-images');
  end if;
end
$$;
