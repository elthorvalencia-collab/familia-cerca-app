-- Familia Cerca — esquema listo para el servidor compartido existente (proyecto consentidogs).
-- Aprobado por Héctor el 2026-12-24 («Conectamos ya, socio»). No toca ninguna tabla existente.
-- © 2026 Héctor Valencia
--
-- Diseño de privacidad:
-- * Solo miembros APROBADOS de un círculo ven datos de ese círculo (RLS por auth.uid()).
-- * Cada miembro controla share_mode: 'siempre' | 'viaje' | 'pausa'. En pausa no se
--   actualiza ni se expone ubicación nueva; queda la última conocida con su hora.
-- * El administrador (Héctor) aprueba/rechaza solicitudes de ingreso con código.

create table if not exists public.familia_circulos (
  id uuid primary key default gen_random_uuid(),
  nombre text not null,
  codigo text unique not null,
  admin_id uuid not null,
  creado_en timestamptz not null default now()
);

create table if not exists public.familia_miembros (
  id uuid primary key default gen_random_uuid(),
  circulo_id uuid not null references public.familia_circulos(id) on delete cascade,
  user_id uuid not null,
  nombre text not null,
  emoji text not null default '💙',
  rol text not null default 'familiar' check (rol in ('admin','familiar')),
  estado text not null default 'pendiente' check (estado in ('pendiente','aprobado','rechazado')),
  share_mode text not null default 'pausa' check (share_mode in ('siempre','viaje','pausa')),
  lat double precision,
  lon double precision,
  precision_m double precision,
  actualizado_en timestamptz,
  unique (circulo_id, user_id)
);

create table if not exists public.familia_alertas (
  id uuid primary key default gen_random_uuid(),
  circulo_id uuid not null references public.familia_circulos(id) on delete cascade,
  de_user_id uuid not null,
  tipo text not null check (tipo in ('sos','estoy_bien','ya_llegue','viaje','lugar','radio','ven_por_mi')),
  detalle text,
  lat double precision,
  lon double precision,
  creado_en timestamptz not null default now()
);

create table if not exists public.familia_mensajes (
  id uuid primary key default gen_random_uuid(),
  circulo_id uuid not null references public.familia_circulos(id) on delete cascade,
  de_user_id uuid not null,
  canal text not null default 'Todos',
  texto text,
  audio_url text,
  creado_en timestamptz not null default now()
);

create table if not exists public.familia_lugares (
  id uuid primary key default gen_random_uuid(),
  circulo_id uuid not null references public.familia_circulos(id) on delete cascade,
  nombre text not null,
  lat double precision not null,
  lon double precision not null,
  radio_m int not null default 200,
  creado_en timestamptz not null default now()
);

alter table public.familia_circulos enable row level security;
alter table public.familia_miembros enable row level security;
alter table public.familia_alertas  enable row level security;
alter table public.familia_mensajes enable row level security;
alter table public.familia_lugares  enable row level security;

-- Ayudante: ¿el usuario actual es miembro aprobado de este círculo?
create or replace function public.familia_es_miembro(p_circulo uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from public.familia_miembros
    where circulo_id = p_circulo and user_id = auth.uid() and estado = 'aprobado'
  );
$$;

-- Políticas: leer/escribir solo dentro de círculos propios aprobados;
-- cada quien actualiza solo su propia fila de miembro (ubicación y share_mode).
drop policy if exists familia_circulos_sel on public.familia_circulos;
create policy familia_circulos_sel on public.familia_circulos
  for select using (public.familia_es_miembro(id) or admin_id = auth.uid());

drop policy if exists familia_miembros_sel on public.familia_miembros;
create policy familia_miembros_sel on public.familia_miembros
  for select using (public.familia_es_miembro(circulo_id) or user_id = auth.uid());

drop policy if exists familia_miembros_ins on public.familia_miembros;
create policy familia_miembros_ins on public.familia_miembros
  for insert with check (user_id = auth.uid() and estado = 'pendiente');

drop policy if exists familia_miembros_upd on public.familia_miembros;
create policy familia_miembros_upd on public.familia_miembros
  for update using (user_id = auth.uid()
    or exists (select 1 from public.familia_circulos c
               where c.id = circulo_id and c.admin_id = auth.uid()));

drop policy if exists familia_alertas_rw on public.familia_alertas;
create policy familia_alertas_rw on public.familia_alertas
  for all using (public.familia_es_miembro(circulo_id))
  with check (public.familia_es_miembro(circulo_id) and de_user_id = auth.uid());

drop policy if exists familia_mensajes_rw on public.familia_mensajes;
create policy familia_mensajes_rw on public.familia_mensajes
  for all using (public.familia_es_miembro(circulo_id))
  with check (public.familia_es_miembro(circulo_id) and de_user_id = auth.uid());

drop policy if exists familia_lugares_rw on public.familia_lugares;
create policy familia_lugares_rw on public.familia_lugares
  for all using (public.familia_es_miembro(circulo_id))
  with check (public.familia_es_miembro(circulo_id));

drop policy if exists familia_circulos_ins on public.familia_circulos;
create policy familia_circulos_ins on public.familia_circulos
  for insert with check (admin_id = auth.uid());

drop policy if exists familia_circulos_upd on public.familia_circulos;
create policy familia_circulos_upd on public.familia_circulos
  for update using (admin_id = auth.uid());

-- El administrador se registra aprobado en su propio círculo;
-- cualquier otra persona solo puede insertarse como pendiente.
drop policy if exists familia_miembros_ins on public.familia_miembros;
create policy familia_miembros_ins on public.familia_miembros
  for insert with check (user_id = auth.uid() and (
    estado = 'pendiente'
    or (estado = 'aprobado' and rol = 'admin' and exists (
      select 1 from public.familia_circulos c
      where c.id = circulo_id and c.admin_id = auth.uid()))
  ));

-- Tiempo real para ubicación, alertas y mensajes del círculo.
do $$ begin
  alter publication supabase_realtime add table public.familia_miembros;
exception when duplicate_object then null; end $$;
do $$ begin
  alter publication supabase_realtime add table public.familia_alertas;
exception when duplicate_object then null; end $$;
do $$ begin
  alter publication supabase_realtime add table public.familia_mensajes;
exception when duplicate_object then null; end $$;

-- ===== v1.7 · extras que la app conectada necesita (ejecutar junto con todo) =====

-- Buscar un círculo por su código sin ser miembro todavía:
-- devuelve SOLO id y nombre, nunca el código ni datos de la familia.
create or replace function public.familia_buscar_circulo(p_codigo text)
returns table(id uuid, nombre text)
language sql stable security definer set search_path = public as $$
  select c.id, c.nombre from public.familia_circulos c
  where upper(c.codigo) = upper(trim(p_codigo))
  limit 1;
$$;
revoke all on function public.familia_buscar_circulo(text) from public;
grant execute on function public.familia_buscar_circulo(text) to anon, authenticated;

-- Nadie se aprueba a sí mismo: solo el administrador del círculo
-- puede cambiar estado/rol; cada quien sí actualiza su ubicación y share_mode.
create or replace function public.familia_proteger_miembro()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if (new.estado is distinct from old.estado or new.rol is distinct from old.rol
      or new.circulo_id is distinct from old.circulo_id
      or new.user_id is distinct from old.user_id)
     and not exists (select 1 from public.familia_circulos c
                     where c.id = old.circulo_id and c.admin_id = auth.uid()) then
    raise exception 'Solo el administrador aprueba o cambia papeles';
  end if;
  return new;
end $$;
drop trigger if exists familia_proteger_miembro_trg on public.familia_miembros;
create trigger familia_proteger_miembro_trg
  before update on public.familia_miembros
  for each row execute function public.familia_proteger_miembro();

-- Salir del círculo: cada quien borra su propia fila; el admin puede sacar a alguien.
drop policy if exists familia_miembros_del on public.familia_miembros;
create policy familia_miembros_del on public.familia_miembros
  for delete using (user_id = auth.uid()
    or exists (select 1 from public.familia_circulos c
               where c.id = circulo_id and c.admin_id = auth.uid()));

-- Alertas y mensajes: leer y enviar dentro del círculo; nadie edita ni borra lo de otros.
drop policy if exists familia_alertas_rw on public.familia_alertas;
drop policy if exists familia_alertas_sel on public.familia_alertas;
create policy familia_alertas_sel on public.familia_alertas
  for select using (public.familia_es_miembro(circulo_id));
drop policy if exists familia_alertas_ins on public.familia_alertas;
create policy familia_alertas_ins on public.familia_alertas
  for insert with check (public.familia_es_miembro(circulo_id) and de_user_id = auth.uid());

drop policy if exists familia_mensajes_rw on public.familia_mensajes;
drop policy if exists familia_mensajes_sel on public.familia_mensajes;
create policy familia_mensajes_sel on public.familia_mensajes
  for select using (public.familia_es_miembro(circulo_id));
drop policy if exists familia_mensajes_ins on public.familia_mensajes;
create policy familia_mensajes_ins on public.familia_mensajes
  for insert with check (public.familia_es_miembro(circulo_id) and de_user_id = auth.uid());

-- NOTA para quien ejecute: activar "Anonymous sign-ins" en
-- Supabase Dashboard > Authentication > Providers (la app entra sin correo,
-- con sesión persistente en cada celular; la seguridad la ponen código +
-- aprobación del administrador + estas políticas RLS).

-- ===== v3.0 · foto de perfil (opcional; la app también la comparte por mensaje) =====
alter table public.familia_miembros add column if not exists foto text;
