-- Cada pregunta puede llevar una imagen: el enlace https de donde está.

alter table public.quiz_questions
  add column if not exists image text check (char_length(image) <= 300);

-- Igual que antes, guardando también la imagen.
create or replace function public.save_quiz_questions(p_quiz_id uuid, p_questions jsonb)
returns void
language plpgsql security invoker set search_path = ''
as $$
begin
  delete from public.quiz_questions where quiz_id = p_quiz_id;
  insert into public.quiz_questions
    (quiz_id, position, kind, prompt, options, correct_index, reference, image)
  select
    p_quiz_id,
    (ordinality - 1)::smallint,
    q ->> 'kind',
    q ->> 'prompt',
    array(select jsonb_array_elements_text(q -> 'options')),
    (q ->> 'correct_index')::smallint,
    nullif(q ->> 'reference', ''),
    nullif(q ->> 'image', '')
  from jsonb_array_elements(p_questions) with ordinality as t(q, ordinality);
  update public.quizzes set updated_at = now() where id = p_quiz_id;
end;
$$;

-- Igual que antes, mostrando también la imagen.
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
    'image', v_question.image,
    'correct_index', case when v_show_answer then v_question.correct_index end
  );
end;
$$;
