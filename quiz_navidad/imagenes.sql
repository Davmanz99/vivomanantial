-- Pone las imágenes en las sesiones ya cargadas. Cambia el correo por el tuyo.
update public.quiz_questions x
set image = 'https://davmanz99.github.io/vivomanantial/quiz/' || (m.value ->> x.position) || '.webp'
from public.quizzes q, auth.users u, jsonb_each($img${"Navidad 1: El nacimiento de Jesús": ["pueblo", "angel", "viaje", "ovejas", "camellos", "camellos", "cofres", "hombre", "pesebre", "viaje"], "Navidad 2: Personajes de la Navidad": ["corona", "rollo", "mujer", "templo", "templo", "lampara", "viaje", "angel", "casa", "camellos"], "Navidad 3: Profecías y detalles": ["pueblo", "rollo", "pesebre", "lampara", "templo", "casa", "columnas", "mujer", "corona", "libro"], "Adivina el personaje con una palabra": ["mudo", "mujer", "langosta", "rollo", "cantaro", "arpa", "arbol", "cuervo", "tunica", "zarza", "espigas", "pregunta"]}$img$::jsonb) m
where x.quiz_id = q.id and q.owner_id = u.id and q.title = m.key
  and lower(u.email) = lower('TU_CORREO');
