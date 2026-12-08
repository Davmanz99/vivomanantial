-- Lets a signed-in person delete their own account from inside the app, as
-- Google Play requires of any app where an account can be created.
--
-- Deleting the auth.users row is enough: every table that holds something of
-- theirs (reading_progress, profiles, quizzes and their questions, the games
-- they hosted, their places and answers in other people's games) references
-- auth.users with "on delete cascade".
--
-- Security definer because only the database owner may delete from
-- auth.users; it deletes nobody but the caller.

create or replace function public.delete_my_account()
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if auth.uid() is null then
    raise exception 'Entra con tu cuenta para eliminarla' using errcode = 'P0001';
  end if;
  delete from auth.users where id = auth.uid();
end;
$$;

revoke all on function public.delete_my_account() from public, anon;
grant execute on function public.delete_my_account() to authenticated;
