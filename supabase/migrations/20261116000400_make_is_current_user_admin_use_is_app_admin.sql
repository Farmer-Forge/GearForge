-- v0.2.1: one admin rule. forge.is_current_user_admin(), which the API calls to
-- ask "am I an admin?", now asks forge_private.is_app_admin(), the helper the
-- row level security policies use, so the two answers can never drift apart.
-- Same signature, attributes and grants (create or replace keeps the grants);
-- only the body changes.
create or replace function forge.is_current_user_admin()
returns boolean
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  -- Authorization: answers only about the caller; no signed-in user means false.
  if auth.uid() is null then
    return false;
  end if;
  return forge_private.is_app_admin();
end;
$$;
