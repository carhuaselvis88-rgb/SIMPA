-- SIMPA · Esquema de base de datos (Supabase / PostgreSQL 15+)
-- Tablas, restricciones, funciones y seguridad por rol (RLS).

create extension if not exists pgcrypto;

-- ---------- Usuarios y roles ----------
create table public.roles_iniciales (
  correo text primary key,
  rol text not null check (rol in ('jefe','operador','cuadrilla','gerencia')),
  cuadrilla text,
  nombre text not null
);

create table public.perfiles (
  id uuid primary key references auth.users(id) on delete cascade,
  correo text not null unique,
  nombre text not null,
  rol text not null check (rol in ('jefe','operador','cuadrilla','gerencia')),
  cuadrilla text,
  activo boolean not null default true,
  check (rol <> 'cuadrilla' or cuadrilla is not null)
);

-- Al crear un usuario en Supabase Auth se crea su perfil con el rol asignado.
create or replace function public.crear_perfil() returns trigger
language plpgsql security definer set search_path = public as $$
declare r public.roles_iniciales;
begin
  select * into r from public.roles_iniciales where correo = new.email;
  insert into public.perfiles (id, correo, nombre, rol, cuadrilla)
  values (new.id, new.email, coalesce(r.nombre, new.email), coalesce(r.rol, 'gerencia'), r.cuadrilla);
  return new;
end $$;
create trigger al_crear_usuario after insert on auth.users
  for each row execute function public.crear_perfil();

create or replace function public.rol_actual() returns text
language sql stable security definer set search_path = public as $$
  select rol from public.perfiles where id = auth.uid() and activo
$$;
create or replace function public.cuadrilla_actual() returns text
language sql stable security definer set search_path = public as $$
  select cuadrilla from public.perfiles where id = auth.uid() and activo
$$;

-- ---------- Red ----------
create table public.sectores (
  id text primary key,
  codigo text not null unique,
  nombre text not null,
  piloto boolean not null default false,
  longitud_km numeric(8,2) check (longitud_km > 0),
  conexiones int check (conexiones >= 0),
  presion_media_m numeric(6,2) check (presion_media_m > 0),
  horas_servicio int check (horas_servicio between 0 and 24),
  anillo jsonb not null
);

create table public.puntos (
  id text primary key,
  sector_id text not null references public.sectores(id),
  tipo text not null check (tipo in ('caudal','presion')),
  lat numeric(9,6) not null, lng numeric(9,6) not null,
  entrada boolean not null default false
);

-- Tokens de ingesta: sin políticas RLS, nadie los lee desde la app.
create table public.tokens_ingesta (
  punto_id text primary key references public.puntos(id),
  token text not null unique
);

create table public.tramos (
  id text primary key,
  sector_id text not null references public.sectores(id),
  material text not null,
  diametro_mm int not null check (diametro_mm between 50 and 1200),
  anio int not null check (anio >= 1900 and anio <= extract(year from now())),
  linea jsonb not null
);

-- ---------- Telemetría ----------
create table public.lecturas (
  id bigint generated always as identity primary key,
  punto_id text not null references public.puntos(id),
  ts timestamptz not null,
  valor numeric(8,2) not null check (valor >= 0),
  origen text not null check (origen in ('api','simulador','csv','manual')),
  registrado timestamptz not null default now(),
  unique (punto_id, ts)
);
create index lecturas_punto_ts on public.lecturas (punto_id, ts desc);

create table public.rechazos (
  id bigint generated always as identity primary key,
  ts timestamptz not null default now(),
  punto_id text,
  motivo text not null
);

create table public.facturacion (
  periodo text not null check (periodo ~ '^\d{4}-\d{2}$'),
  sector_id text not null references public.sectores(id),
  volumen_m3 numeric(12,2) check (volumen_m3 >= 0),
  primary key (periodo, sector_id)
);

-- ---------- Atención de fugas ----------
create table public.alertas (
  id text primary key,
  sector_id text not null references public.sectores(id),
  tipo text not null,
  prioridad text not null check (prioridad in ('crítica','alta','media','baja')),
  m3_dia numeric(10,2) not null default 0,
  creada timestamptz not null default now(),
  estado text not null default 'abierta' check (estado in ('abierta','en orden','descartada')),
  motivo text,
  detalle text not null,
  tramos jsonb,
  check (estado <> 'descartada' or coalesce(length(trim(motivo)),0) > 0)
);

create table public.ordenes (
  id text primary key,
  alerta_id text references public.alertas(id),
  origen text not null check (origen in ('alerta','ciudadano','contratista')),
  sector_id text not null references public.sectores(id),
  tramo_id text references public.tramos(id),
  lat numeric(9,6) not null, lng numeric(9,6) not null,
  conocida timestamptz not null,
  vence timestamptz not null,
  cuadrilla text,
  estado text not null default 'registrada' check (estado in ('registrada','asignada','en atención','cerrada')),
  descripcion text not null check (length(trim(descripcion)) > 0),
  reportante jsonb,
  cierre jsonb,
  constraint ordenes_reportante_check check (reportante is null or coalesce((reportante->>'consentimiento')::boolean, false)),
  -- Una orden solo se cierra con evidencia: foto, tipo de reparación y caudal recuperado (el NULL no pasa la regla).
  constraint ordenes_cierre_check check (estado <> 'cerrada' or (cierre is not null and cierre ? 'foto' and cierre ? 'tipo' and coalesce((cierre->>'lps')::numeric, -1) >= 0))
);

-- El plazo de atención es fijo: 48 h desde que se conoce la fuga (HU17).
create or replace function public.fijar_vencimiento() returns trigger language plpgsql as $$
begin new.vence := new.conocida + interval '48 hours'; return new; end $$;
create trigger ordenes_vencimiento before insert or update of conocida on public.ordenes
  for each row execute function public.fijar_vencimiento();

create table public.hallazgos (
  id text primary key,
  orden_id text not null references public.ordenes(id),
  metodo text not null check (metodo in ('acústico','térmico','visual')),
  tipo text not null,
  lat numeric(9,6) not null, lng numeric(9,6) not null,
  precision_m numeric(6,1),
  fotos jsonb not null check (jsonb_array_length(fotos) >= 1),
  ts timestamptz not null default now()
);

create table public.pruebas_pasos (
  id text primary key,
  sector_id text not null references public.sectores(id),
  orden jsonb not null,
  pasos jsonb not null default '[]',
  estado text not null check (estado in ('planificada','en curso','finalizada'))
);

create table public.bitacora (
  id bigint generated always as identity primary key,
  ts timestamptz not null default now(),
  usuario text not null,
  accion text not null,
  detalle text not null default ''
);

-- La bitácora no se edita ni se borra.
create or replace function public.bitacora_inmutable() returns trigger language plpgsql as $$
begin raise exception 'La bitácora no se puede modificar'; end $$;
create trigger bitacora_sin_cambios before update or delete on public.bitacora
  for each row execute function public.bitacora_inmutable();

-- ---------- Reglas de negocio en la base ----------
-- Semáforo del plazo de 48 h por horas restantes (HU17).
create or replace function public.semaforo(horas_restantes numeric) returns text
language sql immutable as $$
  select case when horas_restantes <= 0 then 'vencida'
              when horas_restantes < 8 then 'rojo'
              when horas_restantes <= 24 then 'ámbar'
              else 'verde' end
$$;

create or replace view public.ordenes_semaforo with (security_invoker = true) as
  select o.*, round(extract(epoch from (o.vence - now())) / 3600, 1) as horas_restantes,
         case when o.estado = 'cerrada' then null
              else public.semaforo(extract(epoch from (o.vence - now())) / 3600) end as semaforo
  from public.ordenes o;

-- API de ingesta de telemetría (HU04): POST /rest/v1/rpc/ingestar_lectura
create or replace function public.ingestar_lectura(p_token text, p_punto text, p_ts timestamptz, p_valor numeric, p_origen text default 'api')
returns jsonb language plpgsql security definer set search_path = public as $$
declare v_tipo text; v_id bigint;
begin
  if not exists (select 1 from tokens_ingesta where punto_id = p_punto and token = p_token) then
    insert into rechazos(punto_id, motivo) values (p_punto, '401 token inválido o ausente');
    return jsonb_build_object('estado', 401, 'error', 'token inválido o ausente');
  end if;
  select tipo into v_tipo from puntos where id = p_punto;
  if p_valor is null or p_valor < 0 or (v_tipo = 'presion' and p_valor > 150) or (v_tipo = 'caudal' and p_valor > 500) then
    insert into rechazos(punto_id, motivo) values (p_punto, '422 valor fuera de rango: ' || coalesce(p_valor::text, 'nulo'));
    return jsonb_build_object('estado', 422, 'error', 'valor fuera de rango');
  end if;
  if exists (select 1 from lecturas where punto_id = p_punto and ts = p_ts) then
    insert into rechazos(punto_id, motivo) values (p_punto, '422 lectura duplicada ' || p_ts::text);
    return jsonb_build_object('estado', 422, 'error', 'lectura duplicada para el mismo punto y hora');
  end if;
  insert into lecturas(punto_id, ts, valor, origen) values (p_punto, p_ts, p_valor, coalesce(p_origen, 'api')) returning id into v_id;
  return jsonb_build_object('estado', 201, 'id', v_id, 'punto', p_punto, 'ts', p_ts, 'valor', p_valor);
end $$;
grant execute on function public.ingestar_lectura(text, text, timestamptz, numeric, text) to anon, authenticated;

-- Balance hídrico IWA de un sector y periodo (HU08).
create or replace function public.balance_iwa(p_ingresado numeric, p_facturado numeric, p_autorizado_nf numeric, p_reales numeric)
returns jsonb language plpgsql immutable as $$
begin
  if p_facturado is null then raise exception 'Falta volumen facturado'; end if;
  return jsonb_build_object(
    'anf_m3', p_ingresado - p_facturado,
    'anf_pct', round((p_ingresado - p_facturado) / p_ingresado * 100, 2),
    'perdidas_reales_m3', p_reales,
    'perdidas_aparentes_m3', p_ingresado - p_facturado - p_autorizado_nf - p_reales);
end $$;

-- ---------- Seguridad por rol (RLS) ----------
alter table public.roles_iniciales enable row level security;
alter table public.perfiles enable row level security;
alter table public.sectores enable row level security;
alter table public.puntos enable row level security;
alter table public.tokens_ingesta enable row level security;
alter table public.tramos enable row level security;
alter table public.lecturas enable row level security;
alter table public.rechazos enable row level security;
alter table public.facturacion enable row level security;
alter table public.alertas enable row level security;
alter table public.ordenes enable row level security;
alter table public.hallazgos enable row level security;
alter table public.pruebas_pasos enable row level security;
alter table public.bitacora enable row level security;

create policy perfil_propio on public.perfiles for select to authenticated using (id = auth.uid() or public.rol_actual() = 'jefe');
create policy perfil_jefe on public.perfiles for update to authenticated using (public.rol_actual() = 'jefe');

create policy red_lectura on public.sectores for select to authenticated using (true);
create policy red_jefe on public.sectores for all to authenticated using (public.rol_actual() = 'jefe') with check (public.rol_actual() = 'jefe');
create policy puntos_lectura on public.puntos for select to authenticated using (true);
create policy puntos_jefe on public.puntos for all to authenticated using (public.rol_actual() = 'jefe') with check (public.rol_actual() = 'jefe');
create policy tramos_lectura on public.tramos for select to authenticated using (true);
create policy tramos_jefe on public.tramos for all to authenticated using (public.rol_actual() = 'jefe') with check (public.rol_actual() = 'jefe');

create policy lecturas_ver on public.lecturas for select to authenticated using (public.rol_actual() in ('jefe','operador','gerencia'));
create policy lecturas_manual on public.lecturas for insert to authenticated with check (public.rol_actual() in ('jefe','operador','cuadrilla'));
create policy rechazos_ver on public.rechazos for select to authenticated using (public.rol_actual() in ('jefe','operador'));

create policy facturacion_ver on public.facturacion for select to authenticated using (public.rol_actual() in ('jefe','operador','gerencia'));
create policy facturacion_jefe on public.facturacion for all to authenticated using (public.rol_actual() = 'jefe') with check (public.rol_actual() = 'jefe');

create policy alertas_ver on public.alertas for select to authenticated using (public.rol_actual() in ('jefe','operador','gerencia'));
create policy alertas_gestion on public.alertas for all to authenticated using (public.rol_actual() in ('jefe','operador')) with check (public.rol_actual() in ('jefe','operador'));

create policy ordenes_ver on public.ordenes for select to authenticated
  using (public.rol_actual() in ('jefe','operador','gerencia') or (public.rol_actual() = 'cuadrilla' and cuadrilla = public.cuadrilla_actual()));
create policy ordenes_crear on public.ordenes for insert to authenticated with check (public.rol_actual() in ('jefe','operador'));
create policy ordenes_gestion on public.ordenes for update to authenticated
  using (public.rol_actual() in ('jefe','operador') or (public.rol_actual() = 'cuadrilla' and cuadrilla = public.cuadrilla_actual()))
  with check (public.rol_actual() in ('jefe','operador') or (public.rol_actual() = 'cuadrilla' and cuadrilla = public.cuadrilla_actual()));

create policy hallazgos_ver on public.hallazgos for select to authenticated
  using (public.rol_actual() in ('jefe','operador','gerencia')
         or exists (select 1 from public.ordenes o where o.id = orden_id and o.cuadrilla = public.cuadrilla_actual()));
create policy hallazgos_crear on public.hallazgos for insert to authenticated
  with check (public.rol_actual() = 'jefe'
         or exists (select 1 from public.ordenes o where o.id = orden_id and o.cuadrilla = public.cuadrilla_actual()));

create policy pasos_jefe on public.pruebas_pasos for all to authenticated using (public.rol_actual() = 'jefe') with check (public.rol_actual() = 'jefe');

create policy bitacora_ver on public.bitacora for select to authenticated using (public.rol_actual() = 'jefe');
create policy bitacora_registrar on public.bitacora for insert to authenticated with check (auth.uid() is not null);

grant usage on schema public to anon, authenticated;
grant select, insert, update, delete on all tables in schema public to authenticated;
grant usage, select on all sequences in schema public to authenticated;

-- Cambios en vivo (Supabase Realtime) para órdenes, alertas, hallazgos y lecturas.
do $$ begin
  if exists (select 1 from pg_publication where pubname = 'supabase_realtime') then
    alter publication supabase_realtime add table public.ordenes, public.alertas, public.hallazgos, public.lecturas;
  end if;
end $$;
