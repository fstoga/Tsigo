-- ============================================================================
-- Tsigo — Self-Service Account Deletion RPC
-- Migration: 20261222_002_delete_own_account.sql
--
-- Lets an authenticated user permanently delete their own auth.users record.
-- Foreign keys with ON DELETE CASCADE remove all rows in public.habits and
-- public.habit_completions atomically.
-- ============================================================================

create or replace function public.delete_own_account()
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
begin
  if v_uid is null then
    raise exception 'Not authenticated';
  end if;

  delete from auth.users where id = v_uid;
end;
$$;

revoke all on function public.delete_own_account() from public;
revoke all on function public.delete_own_account() from anon;
grant execute on function public.delete_own_account() to authenticated;
