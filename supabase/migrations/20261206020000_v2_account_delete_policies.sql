-- ==============================================================================
-- Migration: V2 Account Delete RLS Policies
-- Allows authenticated users to delete their own rows during self-service
-- account deletion across all user-owned public tables.
-- ==============================================================================

drop policy if exists "Users can delete own profile" on public.profiles;
create policy "Users can delete own profile"
    on public.profiles
    for delete
    to authenticated
    using (auth.uid() = id);

drop policy if exists "Users can delete own quiz scores" on public.quiz_scores;
create policy "Users can delete own quiz scores"
    on public.quiz_scores
    for delete
    to authenticated
    using (auth.uid() = user_id);

drop policy if exists "Users can delete own question attempts" on public.question_attempts;
create policy "Users can delete own question attempts"
    on public.question_attempts
    for delete
    to authenticated
    using (auth.uid() = user_id);

drop policy if exists "Users can delete own topic mastery" on public.topic_mastery;
create policy "Users can delete own topic mastery"
    on public.topic_mastery
    for delete
    to authenticated
    using (auth.uid() = user_id);

drop policy if exists "Users can delete own group messages" on public.group_messages;
create policy "Users can delete own group messages"
    on public.group_messages
    for delete
    to authenticated
    using (auth.uid() = sender_id);

drop policy if exists "Users can delete own group invites" on public.group_invites;
create policy "Users can delete own group invites"
    on public.group_invites
    for delete
    to authenticated
    using (auth.uid() = inviter_id or auth.uid() = invitee_id);
