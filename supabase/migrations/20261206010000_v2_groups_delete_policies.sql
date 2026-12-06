-- ==============================================================================
-- Migration: V2 - Allow Last Member to Delete Groups and Group Challenges
-- Description: Adds SECURITY DEFINER helpers is_last_group_member(uuid/text) and
-- DELETE RLS policies on public.groups and public.group_challenges so the
-- last-member leaveGroup flow works cleanly when a non-creator leaves last.
-- ==============================================================================

create or replace function public.is_last_group_member(p_group_id uuid)
returns boolean
language sql
security definer
set search_path = public
stable
as $$
  select exists (
    select 1 from public.group_members gm_self
    where gm_self.group_id = p_group_id
      and gm_self.user_id = auth.uid()
  )
  and not exists (
    select 1 from public.group_members gm_other
    where gm_other.group_id = p_group_id
      and gm_other.user_id <> auth.uid()
  );
$$;

create or replace function public.is_last_group_member(p_group_id text)
returns boolean
language sql
security definer
set search_path = public
stable
as $$
  select exists (
    select 1 from public.group_members gm_self
    where gm_self.group_id::text = p_group_id
      and gm_self.user_id = auth.uid()
  )
  and not exists (
    select 1 from public.group_members gm_other
    where gm_other.group_id::text = p_group_id
      and gm_other.user_id <> auth.uid()
  );
$$;

grant execute on function public.is_last_group_member(uuid) to authenticated, anon;
grant execute on function public.is_last_group_member(text) to authenticated, anon;

drop policy if exists "Last member can delete study groups" on public.groups;
create policy "Last member can delete study groups"
    on public.groups
    for delete
    to authenticated
    using (
        public.is_last_group_member(public.groups.id)
    );

drop policy if exists "Creators can delete their own group challenges" on public.group_challenges;
drop policy if exists "Creators or last member can delete group challenges" on public.group_challenges;
create policy "Creators or last member can delete group challenges"
    on public.group_challenges
    for delete
    to authenticated
    using (
        auth.uid()::text = creator_id
        or public.is_last_group_member(public.group_challenges.group_id)
    );
