-- El organizador puede dirigir una pregunta a una sola persona de la partida.
-- Solo ella puede contestarla; los demás la ven. Sin nadie elegido, la
-- pregunta es para todos, como hasta ahora.

alter table public.quiz_sessions
  add column if not exists target_user_id uuid references auth.users (id) on delete set null;

-- Abre la siguiente pregunta para una sola persona.
create or replace function public.ask_quiz_player(p_session uuid, p_player uuid)
returns public.quiz_sessions
language plpgsql security definer set search_path = ''
as $$
declare
  v_session public.quiz_sessions;
begin
  select * into v_session from public.quiz_sessions where id = p_session for update;
  if v_session.id is null or v_session.host_id is distinct from auth.uid() then
    raise exception 'Solo el organizador puede avanzar la partida';
  end if;
  if not exists (
    select 1 from public.session_players
    where session_id = p_session and user_id = p_player
  ) then
    raise exception 'Esa persona no está en la partida';
  end if;
  if v_session.status not in ('lobby', 'reveal')
     or v_session.current_index + 1 >= v_session.question_count then
    raise exception 'Ahora no se puede abrir otra pregunta';
  end if;

  update public.quiz_sessions
  set status = 'question',
      current_index = current_index + 1,
      question_started_at = now(),
      target_user_id = p_player
  where id = p_session
  returning * into v_session;
  return v_session;
end;
$$;

revoke execute on function public.ask_quiz_player(uuid, uuid) from public, anon;
grant execute on function public.ask_quiz_player(uuid, uuid) to authenticated;

-- Igual que antes, pero la pregunta que abre es para todos.
create or replace function public.advance_quiz_session(p_session uuid)
returns public.quiz_sessions
language plpgsql security definer set search_path = ''
as $$
declare
  v_session public.quiz_sessions;
begin
  select * into v_session from public.quiz_sessions where id = p_session for update;
  if v_session.id is null or v_session.host_id <> auth.uid() then
    raise exception 'Solo el organizador puede avanzar la partida';
  end if;

  if v_session.status = 'question' then
    update public.quiz_sessions set status = 'reveal' where id = p_session
    returning * into v_session;
  elsif v_session.status in ('lobby', 'reveal') then
    if v_session.current_index + 1 >= v_session.question_count then
      update public.quiz_sessions set status = 'finished' where id = p_session
      returning * into v_session;
    else
      update public.quiz_sessions
      set status = 'question',
          current_index = current_index + 1,
          question_started_at = now(),
          target_user_id = null
      where id = p_session
      returning * into v_session;
    end if;
  end if;
  return v_session;
end;
$$;

-- Igual que antes, pero una pregunta dirigida solo la contesta su destinatario.
create or replace function public.answer_quiz_question(p_session uuid, p_index smallint, p_choice smallint)
returns void
language plpgsql security definer set search_path = ''
as $$
declare
  v_session public.quiz_sessions;
  v_correct_index smallint;
  v_elapsed double precision;
  v_correct boolean;
  v_points integer := 0;
begin
  if not exists (
    select 1 from public.session_players
    where session_id = p_session and user_id = auth.uid()
  ) then
    raise exception 'No estás en esta partida';
  end if;
  select * into v_session from public.quiz_sessions where id = p_session;
  if v_session.status <> 'question' or v_session.current_index <> p_index then
    raise exception 'Esa pregunta ya se cerró';
  end if;
  if v_session.target_user_id is not null and v_session.target_user_id <> auth.uid() then
    raise exception 'Esta pregunta es para otra persona';
  end if;

  v_elapsed := extract(epoch from now() - v_session.question_started_at);
  -- Dos segundos de gracia por la demora de la red.
  if v_elapsed > v_session.seconds_per_question + 2 then
    raise exception 'Se acabó el tiempo';
  end if;

  select correct_index into v_correct_index from public.quiz_questions
  where quiz_id = v_session.quiz_id and position = p_index;
  v_correct := p_choice = v_correct_index;
  if v_correct then
    v_points := 500 + round(500 * greatest(0, 1 - v_elapsed / v_session.seconds_per_question))::int;
  end if;

  insert into public.session_answers (session_id, user_id, question_index, choice, correct, points)
  values (p_session, auth.uid(), p_index, p_choice, v_correct, v_points)
  on conflict do nothing;
  if found then
    update public.session_players set score = score + v_points
    where session_id = p_session and user_id = auth.uid();
  end if;
end;
$$;
