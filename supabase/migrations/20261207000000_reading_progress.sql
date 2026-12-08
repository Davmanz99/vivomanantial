-- Progreso de lectura de la Biblia, sincronizado entre dispositivos.
--
-- Una fila por capítulo tocado. `read` permite desmarcar sin borrar la fila,
-- y `updated_at` lo fija el cliente con la hora del cambio (no la del servidor):
-- así un cambio hecho sin conexión conserva su momento real y, al combinar
-- dispositivos, gana el cambio más reciente de cada capítulo.

create table if not exists public.reading_progress (
  user_id    uuid        not null default auth.uid()
                         references auth.users (id) on delete cascade,
  book       text        not null,
  chapter    smallint    not null check (chapter > 0),
  read       boolean     not null default true,
  updated_at timestamptz not null default now(),
  primary key (user_id, book, chapter)
);

alter table public.reading_progress enable row level security;

-- Los proyectos nuevos de Supabase ya no dan acceso automático a las tablas
-- de `public`: sin esto, las políticas de abajo nunca llegan a evaluarse y
-- toda consulta falla con "permission denied". Solo usuarios con sesión;
-- `anon` no recibe nada.
grant select, insert, update, delete on public.reading_progress to authenticated;

-- Cada usuario solo ve y modifica sus propias filas.
create policy "reading_progress_select_own" on public.reading_progress
  for select to authenticated
  using ((select auth.uid()) = user_id);

create policy "reading_progress_insert_own" on public.reading_progress
  for insert to authenticated
  with check ((select auth.uid()) = user_id);

create policy "reading_progress_update_own" on public.reading_progress
  for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

create policy "reading_progress_delete_own" on public.reading_progress
  for delete to authenticated
  using ((select auth.uid()) = user_id);
