-- ==============================================================================
-- Migration: V2 - Add quiz_id and difficulty columns to public.question_attempts
-- ==============================================================================

alter table public.question_attempts
    add column if not exists quiz_id text,
    add column if not exists difficulty integer;

create index if not exists idx_question_attempts_user_quiz_id
    on public.question_attempts (user_id, quiz_id)
    where quiz_id is not null;
