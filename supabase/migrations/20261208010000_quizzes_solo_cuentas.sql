-- Los quizzes son solo para usuarios con cuenta y correo: crear y jugar.
--
-- Corrige lo que decía la migración anterior sobre invitados. El inicio de
-- sesión anónimo de Supabase queda desactivado, así que hoy no existen
-- sesiones anónimas; esto lo asegura igual por si alguien lo activa más
-- adelante.

create or replace function public.is_anonymous_user()
returns boolean
language sql stable set search_path = ''
as $$
  select coalesce((auth.jwt() ->> 'is_anonymous')::boolean, false);
$$;

alter policy "quizzes_insert_own" on public.quizzes
  with check (
    (select auth.uid()) = owner_id
    and not hidden
    and not (select public.is_anonymous_user())
  );

create or replace function public.join_quiz_session(p_code text, p_nickname text)
returns uuid
language plpgsql security definer set search_path = ''
as $$
declare
  v_session public.quiz_sessions;
begin
  if auth.uid() is null or public.is_anonymous_user() then
    raise exception 'Entra con tu cuenta para unirte a la partida';
  end if;
  select * into v_session from public.quiz_sessions
  where code = upper(trim(p_code)) and status <> 'finished';
  if v_session.id is null then
    raise exception 'No hay ninguna partida abierta con ese código';
  end if;

  insert into public.session_players (session_id, user_id, nickname)
  values (v_session.id, auth.uid(), trim(p_nickname))
  on conflict (session_id, user_id) do update set nickname = excluded.nickname;
  return v_session.id;
end;
$$;
