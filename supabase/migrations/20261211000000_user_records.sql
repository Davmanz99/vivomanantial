-- Todo lo que una persona guarda en la app, sincronizado con su cuenta:
-- apuntes, "Mis guardados", el perfil de los juegos, el tema y los órdenes
-- de culto. Una sola tabla para todos, porque se sincronizan igual: un
-- registro por cosa, el cambio más reciente gana.
--
--   kind        qué es ('note', 'saved', 'game_profile', 'settings',
--               'service_order').
--   key         cuál es dentro de su tipo (la clave del apunte, el id del
--               culto...).
--   data        el registro tal como lo guarda el teléfono, en JSON. NULL
--               significa borrado: la fila queda como marca para que los
--               otros teléfonos también lo borren en vez de volver a subirlo.
--   updated_at  la hora del cambio según el teléfono que lo hizo (no la del
--               servidor), igual que en reading_progress: un cambio hecho sin
--               conexión conserva su momento real.

create table if not exists public.user_records (
  user_id    uuid        not null default auth.uid()
                         references auth.users (id) on delete cascade,
  kind       text        not null
                         check (kind in ('note', 'saved', 'game_profile', 'settings', 'service_order')),
  key        text        not null check (char_length(key) between 1 and 200),
  data       jsonb       check (data is null or pg_column_size(data) <= 262144),
  updated_at timestamptz not null default now(),
  primary key (user_id, kind, key)
);

alter table public.user_records enable row level security;

-- Ver el comentario en reading_progress: sin el grant las políticas nunca se
-- evalúan. Solo usuarios con sesión.
grant select, insert, update, delete on public.user_records to authenticated;

create policy "user_records_select_own" on public.user_records
  for select to authenticated
  using ((select auth.uid()) = user_id);

create policy "user_records_insert_own" on public.user_records
  for insert to authenticated
  with check ((select auth.uid()) = user_id);

create policy "user_records_update_own" on public.user_records
  for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

create policy "user_records_delete_own" on public.user_records
  for delete to authenticated
  using ((select auth.uid()) = user_id);

-- Un teléfono que estuvo sin conexión puede mandar tarde un cambio viejo. Si
-- la fila ya tiene uno más reciente, se ignora en vez de pisarlo.
create or replace function public.keep_newest_record()
returns trigger
language plpgsql set search_path = ''
as $$
begin
  if new.updated_at < old.updated_at then
    return old;
  end if;
  return new;
end;
$$;

drop trigger if exists user_records_keep_newest on public.user_records;
create trigger user_records_keep_newest before update on public.user_records
  for each row execute function public.keep_newest_record();

-- Lo mismo para el progreso de lectura, que tenía el mismo riesgo.
drop trigger if exists reading_progress_keep_newest on public.reading_progress;
create trigger reading_progress_keep_newest before update on public.reading_progress
  for each row execute function public.keep_newest_record();

-- ---------------------------------------------------------------------------
-- Órdenes de culto compartidos
-- ---------------------------------------------------------------------------
--
-- Quien prepara el culto lo comparte con un enlace (o QR): los músicos, quien
-- lee o quien proyecta lo abren y ven siempre la última versión, aunque no
-- tengan cuenta. Solo lectura: nadie más que el dueño lo cambia.
--
-- No hay "select" para nadie: la única forma de leer uno es pedirlo por su
-- código con get_shared_service, así no se puede listar los de otros.

create table if not exists public.shared_services (
  code       text        primary key,
  owner_id   uuid        not null default auth.uid()
                         references auth.users (id) on delete cascade,
  order_id   text        not null check (char_length(order_id) between 1 and 200),
  data       jsonb       not null check (pg_column_size(data) <= 262144),
  updated_at timestamptz not null default now(),
  unique (owner_id, order_id)
);

alter table public.shared_services enable row level security;
revoke all on public.shared_services from anon, authenticated;

-- Publica (o actualiza) un culto y devuelve su código. Siempre el mismo
-- código para el mismo culto, así el enlace que ya se mandó sigue sirviendo.
create or replace function public.share_service(p_order_id text, p_data jsonb)
returns text
language plpgsql security definer set search_path = ''
as $$
declare
  v_code text;
begin
  if auth.uid() is null or public.is_anonymous_user() then
    raise exception 'Entra con tu cuenta para compartir el culto' using errcode = 'P0001';
  end if;

  update public.shared_services
     set data = p_data, updated_at = now()
   where owner_id = auth.uid() and order_id = p_order_id
  returning code into v_code;
  if v_code is not null then
    return v_code;
  end if;

  loop
    -- Sin letras que se confunden al dictarlas (0/O, 1/I/L).
    v_code := (
      select string_agg(substr('ABCDEFGHJKMNPQRSTUVWXYZ23456789', 1 + floor(random() * 31)::int, 1), '')
      from generate_series(1, 8)
    );
    begin
      insert into public.shared_services (code, owner_id, order_id, data)
      values (v_code, auth.uid(), p_order_id, p_data);
      return v_code;
    exception when unique_violation then
      -- Código repetido (rarísimo): otro intento.
      if exists (
        select 1 from public.shared_services
        where owner_id = auth.uid() and order_id = p_order_id
      ) then
        select code into v_code from public.shared_services
        where owner_id = auth.uid() and order_id = p_order_id;
        return v_code;
      end if;
    end;
  end loop;
end;
$$;

-- Deja de compartirlo: el enlace deja de funcionar.
create or replace function public.unshare_service(p_order_id text)
returns void
language sql security definer set search_path = ''
as $$
  delete from public.shared_services
  where owner_id = auth.uid() and order_id = p_order_id;
$$;

-- Los cultos que esta cuenta tiene compartidos, para que otro teléfono de la
-- misma persona sepa cuáles actualizar.
create or replace function public.my_shared_services()
returns table (order_id text, code text)
language sql stable security definer set search_path = ''
as $$
  select s.order_id, s.code from public.shared_services s
  where s.owner_id = auth.uid();
$$;

-- Lo que ve quien abre el enlace. También sin cuenta.
create or replace function public.get_shared_service(p_code text)
returns jsonb
language sql stable security definer set search_path = ''
as $$
  select jsonb_build_object('data', s.data, 'updated_at', s.updated_at)
  from public.shared_services s
  where s.code = upper(trim(p_code));
$$;

revoke all on function public.share_service(text, jsonb) from public, anon;
revoke all on function public.unshare_service(text) from public, anon;
revoke all on function public.my_shared_services() from public, anon;
revoke all on function public.get_shared_service(text) from public;
grant execute on function public.share_service(text, jsonb) to authenticated;
grant execute on function public.unshare_service(text) to authenticated;
grant execute on function public.my_shared_services() to authenticated;
grant execute on function public.get_shared_service(text) to anon, authenticated;
