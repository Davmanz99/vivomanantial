"""Genera quiz_navidad.html (proyector) y quiz_navidad.sql (app) desde sesiones.json."""
import json
import random
from pathlib import Path

AQUI = Path(__file__).parent
azar = random.Random(2026)


def convertir(q):
    if "vf" in q:
        kind, opciones, correcta = "true_false", ["Verdadero", "Falso"], 0 if q["vf"] else 1
    else:
        opciones = [q["ok"], *q["no"]]
        azar.shuffle(opciones)
        kind, correcta = "multiple", opciones.index(q["ok"])
    assert len(set(opciones)) == len(opciones) and len(q["ref"]) <= 60
    return {"kind": kind, "prompt": q["p"], "options": opciones,
            "correct_index": correcta, "reference": q["ref"], "image": q["img"]}


datos = json.loads((AQUI / "sesiones.json").read_text("utf-8"))
for s in datos["sesiones"]:
    s["preguntas"] = [convertir(q) for q in s["preguntas"]]
datos["desempates"] = [convertir(q) for q in datos["desempates"]]

datos["personajes"] = json.loads((AQUI / "personajes.json").read_text("utf-8"))

datos["imagenes"] = {f.stem: f.read_text("utf-8") for f in (AQUI / "imagenes").glob("*.svg")}
URL = "https://davmanz99.github.io/vivomanantial/quiz/{}.webp"

html = (AQUI / "plantilla.html").read_text("utf-8")
proyector = {**datos, "sesiones": [s for s in datos["sesiones"] if not s.get("solo_app")]}
incrustado = json.dumps(proyector, ensure_ascii=False).replace("<", "\\u003c")
(AQUI / "quiz_navidad.html").write_text(html.replace("/*DATOS*/", incrustado), "utf-8")

quizzes = [{
    "title": s["titulo"],
    "description": s["nivel"],
    "seconds": s["segundos"],
    "questions": [{**q, "image": URL.format(q["image"])} for q in s["preguntas"]],
} for s in datos["sesiones"]]
assert all(len(q["title"]) <= 120 and len(q["description"]) <= 500 for q in quizzes)

(AQUI / "quiz_navidad.sql").write_text(f"""-- Crea las sesiones de Navidad, listas para jugar, en la cuenta indicada.
-- Cambia el correo por el de tu cuenta. Si ya existen con ese título, no las repite.
do $quiz$
declare
  v_correo text := 'TU_CORREO';
  v_owner uuid;
  v_quiz jsonb;
  v_id uuid;
begin
  select id into v_owner from auth.users where lower(email) = lower(v_correo);
  if v_owner is null then raise exception 'No hay una cuenta con ese correo'; end if;
  for v_quiz in select * from jsonb_array_elements($datos${json.dumps(quizzes, ensure_ascii=False)}$datos$::jsonb) loop
    continue when exists (select 1 from public.quizzes
      where owner_id = v_owner and title = v_quiz ->> 'title');
    insert into public.quizzes (owner_id, title, description, church, seconds_per_question, status)
    values (v_owner, v_quiz ->> 'title', v_quiz ->> 'description',
      coalesce((select church from public.profiles where user_id = v_owner), ''),
      (v_quiz ->> 'seconds')::smallint, 'ready')
    returning id into v_id;
    perform public.save_quiz_questions(v_id, v_quiz -> 'questions');
  end loop;
end;
$quiz$;
""", "utf-8")

for s in datos["sesiones"]:
    print(s["titulo"], "->", "".join("ABCD"[q["correct_index"]] for q in s["preguntas"]))
