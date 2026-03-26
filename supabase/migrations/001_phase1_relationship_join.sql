create or replace function public.join_relationship_by_code(input_invite_code text)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  target_relationship_id uuid;
  current_profile_id uuid;
begin
  select id
  into current_profile_id
  from public.user_profiles
  where auth_user_id = auth.uid();

  if current_profile_id is null then
    raise exception 'profile_not_found';
  end if;

  select id
  into target_relationship_id
  from public.relationships
  where invite_code = upper(trim(input_invite_code))
  limit 1;

  if target_relationship_id is null then
    raise exception 'relationship_not_found';
  end if;

  insert into public.relationship_members (relationship_id, user_profile_id, role)
  values (target_relationship_id, current_profile_id, 'member')
  on conflict (relationship_id, user_profile_id) do nothing;

  update public.relationships
  set status = 'active'
  where id = target_relationship_id
    and status = 'pending';

  return target_relationship_id;
end;
$$;

grant execute on function public.join_relationship_by_code(text) to authenticated;
