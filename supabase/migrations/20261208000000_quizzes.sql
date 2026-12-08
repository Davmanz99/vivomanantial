-- Quizzes creados por los usuarios y partidas en vivo a las que se entra con QR.
--
-- Quién puede qué:
--   * Cualquier persona crea quizzes, también un invitado (sesión anónima);
--     solo él ve y edita los suyos.
--   * Un admin (marcado a mano en "profiles") ve, oculta o elimina cualquiera.
--   * Una partida la lanza el dueño del quiz. Los jugadores entran con el
--     código del QR, aunque sean invitados (sesión anónima de Supabase).
--   * Todo lo que mueve una partida (entrar, responder, avanzar) pasa por
--     funciones del servidor: el jugador nunca lee la respuesta correcta antes
--     de tiempo y los puntos se calculan aquí, no en el teléfono.

-- ---------------------------------------------------------------------------
-- Perfiles
-- ---------------------------------------------------------------------------

create table if not exists public.profiles (
  user_id    uuid        primary key default auth.uid()
                         references auth.users (id) on delete cascade,
  church     text        check (char_length(church) <= 80),
  is_admin   boolean     not null default false,
  updated_at timestamptz not null default now()
);

alter table public.profiles enable row level security;

-- Solo por columnas: nadie puede darse "is_admin" desde la app.
grant select on public.profiles to authenticated;
grant insert (user_id, church, updated_at) on public.profiles to authenticated;
grant update (church, updated_at) on public.profiles to authenticated;

create policy "profiles_select_own" on public.profiles
  for select to authenticated using ((select auth.uid()) = user_id);
create policy "profiles_insert_own" on public.profiles
  for insert to authenticated with check ((select auth.uid()) = user_id);
create policy "profiles_update_own" on public.profiles
  for update to authenticated
  using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);

create or replace function public.is_admin()
returns boolean
language sql stable security definer set search_path = ''
as $$
  select coalesce(
    (select p.is_admin from public.profiles p where p.user_id = auth.uid()),
    false
  );
$$;

-- ---------------------------------------------------------------------------
-- Quizzes y preguntas
-- ---------------------------------------------------------------------------

create table if not exists public.quizzes (
  id                   uuid        primary key default gen_random_uuid(),
  owner_id             uuid        not null default auth.uid()
                                   references auth.users (id) on delete cascade,
  title                text        not null check (char_length(title) between 1 and 120),
  description          text        not null default '' check (char_length(description) <= 500),
  church               text        not null default '' check (char_length(church) <= 80),
  seconds_per_question smallint    not null default 20 check (seconds_per_question between 5 and 120),
  status               text        not null default 'draft' check (status in ('draft', 'ready')),
  hidden               boolean     not null default false,
  created_at           timestamptz not null default now(),
  updated_at           timestamptz not null default now()
);

create index if not exists quizzes_owner_idx on public.quizzes (owner_id);

alter table public.quizzes enable row level security;
grant select, insert, update, delete on public.quizzes to authenticated;

create policy "quizzes_select_own_or_admin" on public.quizzes
  for select to authenticated
  using ((select auth.uid()) = owner_id or (select public.is_admin()));
create policy "quizzes_insert_own" on public.quizzes
  for insert to authenticated
  with check (
    (select auth.uid()) = owner_id
    and not hidden
  );
create policy "quizzes_update_own_or_admin" on public.quizzes
  for update to authenticated
  using ((select auth.uid()) = owner_id or (select public.is_admin()))
  with check ((select auth.uid()) = owner_id or (select public.is_admin()));
create policy "quizzes_delete_own_or_admin" on public.quizzes
  for delete to authenticated
  using ((select auth.uid()) = owner_id or (select public.is_admin()));

-- Solo un admin oculta o vuelve a mostrar; el dueño no puede deshacerlo.
create or replace function public.quizzes_guard()
returns trigger
language plpgsql set search_path = ''
as $$
begin
  if new.hidden is distinct from old.hidden and not public.is_admin() then
    raise exception 'Solo un administrador puede ocultar un quiz';
  end if;
  new.updated_at := now();
  return new;
end;
$$;

drop trigger if exists quizzes_guard on public.quizzes;
create trigger quizzes_guard before update on public.quizzes
  for each row execute function public.quizzes_guard();

create table if not exists public.quiz_questions (
  quiz_id       uuid     not null references public.quizzes (id) on delete cascade,
  position      smallint not null check (position >= 0),
  kind          text     not null check (kind in ('multiple', 'true_false')),
  prompt        text     not null check (char_length(prompt) between 1 and 300),
  options       text[]   not null,
  correct_index smallint not null,
  reference     text     check (char_length(reference) <= 60),
  primary key (quiz_id, position),
  check (
    (kind = 'multiple' and cardinality(options) between 2 and 4)
    or (kind = 'true_false' and cardinality(options) = 2)
  ),
  check (correct_index >= 0 and correct_index < cardinality(options))
);

alter table public.quiz_questions enable row level security;
grant select, insert, update, delete on public.quiz_questions to authenticated;

create policy "quiz_questions_select" on public.quiz_questions
  for select to authenticated
  using (exists (
    select 1 from public.quizzes q
    where q.id = quiz_id
      and (q.owner_id = (select auth.uid()) or (select public.is_admin()))
  ));
create policy "quiz_questions_write_own" on public.quiz_questions
  for all to authenticated
  using (exists (
    select 1 from public.quizzes q
    where q.id = quiz_id and q.owner_id = (select auth.uid())
  ))
  with check (exists (
    select 1 from public.quizzes q
    where q.id = quiz_id and q.owner_id = (select auth.uid())
  ));

-- Reemplaza todas las preguntas de un quiz en una sola transacción, para que
-- un corte a mitad de guardado no deje el quiz con la mitad de las preguntas.
-- Corre con los permisos de quien llama, así que las políticas de arriba
-- siguen mandando.
create or replace function public.save_quiz_questions(p_quiz_id uuid, p_questions jsonb)
returns void
language plpgsql security invoker set search_path = ''
as $$
begin
  delete from public.quiz_questions where quiz_id = p_quiz_id;
  insert into public.quiz_questions
    (quiz_id, position, kind, prompt, options, correct_index, reference)
  select
    p_quiz_id,
    (ordinality - 1)::smallint,
    q ->> 'kind',
    q ->> 'prompt',
    array(select jsonb_array_elements_text(q -> 'options')),
    (q ->> 'correct_index')::smallint,
    nullif(q ->> 'reference', '')
  from jsonb_array_elements(p_questions) with ordinality as t(q, ordinality);
  update public.quizzes set updated_at = now() where id = p_quiz_id;
end;
$$;

grant execute on function public.save_quiz_questions(uuid, jsonb) to authenticated;

-- ---------------------------------------------------------------------------
-- Partidas en vivo
-- ---------------------------------------------------------------------------

create table if not exists public.quiz_sessions (
  id                   uuid        primary key default gen_random_uuid(),
  quiz_id              uuid        not null references public.quizzes (id) on delete cascade,
  host_id              uuid        not null default auth.uid()
                                   references auth.users (id) on delete cascade,
  code                 text        not null unique,
  status               text        not null default 'lobby'
                                   check (status in ('lobby', 'question', 'reveal', 'finished')),
  current_index        smallint    not null default -1,
  question_count       smallint    not null,
  seconds_per_question smallint    not null,
  question_started_at  timestamptz,
  created_at           timestamptz not null default now()
);

create table if not exists public.session_players (
  session_id uuid        not null references public.quiz_sessions (id) on delete cascade,
  user_id    uuid        not null default auth.uid()
                         references auth.users (id) on delete cascade,
  nickname   text        not null check (char_length(nickname) between 1 and 30),
  score      integer     not null default 0,
  joined_at  timestamptz not null default now(),
  primary key (session_id, user_id)
);

create table if not exists public.session_answers (
  session_id     uuid        not null references public.quiz_sessions (id) on delete cascade,
  user_id        uuid        not null references auth.users (id) on delete cascade,
  question_index smallint    not null,
  choice         smallint    not null,
  correct        boolean     not null,
  points         integer     not null,
  answered_at    timestamptz not null default now(),
  primary key (session_id, user_id, question_index)
);

alter table public.quiz_sessions enable row level security;
alter table public.session_players enable row level security;
alter table public.session_answers enable row level security;

-- Solo lectura desde la app: toda escritura pasa por las funciones de abajo.
grant select on public.quiz_sessions, public.session_players, public.session_answers
  to authenticated;

-- Fuera de las políticas para no consultarse a sí mismas en bucle.
create or replace function public.is_session_member(p_session uuid)
returns boolean
language sql stable security definer set search_path = ''
as $$
  select exists (
    select 1 from public.quiz_sessions s
    where s.id = p_session and s.host_id = auth.uid()
  ) or exists (
    select 1 from public.session_players p
    where p.session_id = p_session and p.user_id = auth.uid()
  );
$$;

create or replace function public.is_session_host(p_session uuid)
returns boolean
language sql stable security definer set search_path = ''
as $$
  select exists (
    select 1 from public.quiz_sessions s
    where s.id = p_session and s.host_id = auth.uid()
  );
$$;

create policy "quiz_sessions_select_members" on public.quiz_sessions
  for select to authenticated using ((select public.is_session_member(id)));
create policy "session_players_select_members" on public.session_players
  for select to authenticated using ((select public.is_session_member(session_id)));
create policy "session_answers_select_own_or_host" on public.session_answers
  for select to authenticated
  using (user_id = (select auth.uid()) or (select public.is_session_host(session_id)));

-- El organizador lanza una partida de uno de sus quizzes listos.
create or replace function public.start_quiz_session(p_quiz_id uuid)
returns public.quiz_sessions
language plpgsql security definer set search_path = ''
as $$
declare
  v_quiz public.quizzes;
  v_count smallint;
  v_code text;
  v_session public.quiz_sessions;
begin
  select * into v_quiz from public.quizzes where id = p_quiz_id;
  if v_quiz.id is null or v_quiz.owner_id <> auth.uid() then
    raise exception 'Ese quiz no es tuyo';
  end if;
  if v_quiz.hidden then
    raise exception 'Este quiz fue ocultado por un administrador';
  end if;
  select count(*) into v_count from public.quiz_questions where quiz_id = p_quiz_id;
  if v_count = 0 then
    raise exception 'El quiz no tiene preguntas';
  end if;

  -- Seis caracteres sin los que se confunden al leerlos en voz alta (0/O, 1/I).
  loop
    v_code := (
      select string_agg(substr('ABCDEFGHJKLMNPQRSTUVWXYZ23456789', (floor(random() * 32) + 1)::int, 1), '')
      from generate_series(1, 6)
    );
    exit when not exists (select 1 from public.quiz_sessions where code = v_code);
  end loop;

  insert into public.quiz_sessions (quiz_id, host_id, code, question_count, seconds_per_question)
  values (p_quiz_id, auth.uid(), v_code, v_count, v_quiz.seconds_per_question)
  returning * into v_session;
  return v_session;
end;
$$;

-- Un jugador entra con el código del QR y el nombre con que quiere aparecer.
create or replace function public.join_quiz_session(p_code text, p_nickname text)
returns uuid
language plpgsql security definer set search_path = ''
as $$
declare
  v_session public.quiz_sessions;
begin
  if auth.uid() is null then
    raise exception 'Hace falta una sesión para entrar';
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

-- La pregunta en curso, sin la respuesta correcta mientras se está jugando.
create or replace function public.quiz_session_question(p_session uuid)
returns jsonb
language plpgsql stable security definer set search_path = ''
as $$
declare
  v_session public.quiz_sessions;
  v_question public.quiz_questions;
  v_show_answer boolean;
begin
  if not public.is_session_member(p_session) then
    raise exception 'No estás en esta partida';
  end if;
  select * into v_session from public.quiz_sessions where id = p_session;
  if v_session.current_index < 0 then
    return null;
  end if;
  select * into v_question from public.quiz_questions
  where quiz_id = v_session.quiz_id and position = v_session.current_index;

  v_show_answer := v_session.status in ('reveal', 'finished') or v_session.host_id = auth.uid();
  return jsonb_build_object(
    'index', v_session.current_index,
    'kind', v_question.kind,
    'prompt', v_question.prompt,
    'options', to_jsonb(v_question.options),
    'reference', v_question.reference,
    'correct_index', case when v_show_answer then v_question.correct_index end
  );
end;
$$;

-- Responde la pregunta en curso. Los puntos dependen de acertar y de lo rápido
-- que se contestó (de 500 a 1000), medidos con el reloj del servidor.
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

-- El organizador mueve la partida: sala → pregunta → respuesta → siguiente
-- pregunta … → final.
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
          question_started_at = now()
      where id = p_session
      returning * into v_session;
    end if;
  end if;
  return v_session;
end;
$$;

create or replace function public.finish_quiz_session(p_session uuid)
returns void
language plpgsql security definer set search_path = ''
as $$
begin
  update public.quiz_sessions set status = 'finished'
  where id = p_session and host_id = auth.uid();
end;
$$;

revoke execute on function
  public.start_quiz_session(uuid),
  public.join_quiz_session(text, text),
  public.quiz_session_question(uuid),
  public.answer_quiz_question(uuid, smallint, smallint),
  public.advance_quiz_session(uuid),
  public.finish_quiz_session(uuid)
from public, anon;

grant execute on function
  public.start_quiz_session(uuid),
  public.join_quiz_session(text, text),
  public.quiz_session_question(uuid),
  public.answer_quiz_question(uuid, smallint, smallint),
  public.advance_quiz_session(uuid),
  public.finish_quiz_session(uuid)
to authenticated;

-- Para que la sala, las preguntas y el marcador lleguen al instante a todos.
alter publication supabase_realtime add table public.quiz_sessions, public.session_players;
