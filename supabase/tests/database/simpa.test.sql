-- Pruebas de base de datos de SIMPA (pgTAP): reglas de negocio y seguridad por rol.
begin;
select plan(19);

-- Usuarios de prueba (el disparador crea sus perfiles con el rol asignado)
insert into auth.users (id, email) values
  ('11111111-1111-1111-1111-111111111111', 'jefe@simpa.pe'),
  ('22222222-2222-2222-2222-222222222222', 'operador@simpa.pe'),
  ('33333333-3333-3333-3333-333333333333', 'cuadrilla@simpa.pe');

select is((select rol from perfiles where correo = 'cuadrilla@simpa.pe'), 'cuadrilla', 'El perfil se crea con el rol asignado');
select is((select cuadrilla from perfiles where correo = 'cuadrilla@simpa.pe'), 'Cuadrilla 1', 'La cuadrilla queda asociada al perfil');

-- Semáforo de 48 h por horas restantes (HU17)
select is(semaforo(30), 'verde', 'Más de 24 h restantes: verde');
select is(semaforo(24), 'ámbar', '24 h restantes: ámbar');
select is(semaforo(8), 'ámbar', '8 h restantes: ámbar');
select is(semaforo(6), 'rojo', 'Menos de 8 h restantes: rojo');
select is(semaforo(0), 'vencida', 'Sin horas restantes: vencida');

-- Balance IWA (HU08)
select is((balance_iwa(2160, 1311, 43, 650.16)->>'anf_pct')::numeric, 39.31, 'ANF del sector piloto = 39,31 %');
select throws_ok($$ select balance_iwa(2160, null, 43, 650.16) $$, 'Falta volumen facturado', 'Sin facturación no hay balance');

-- API de ingesta (HU04)
select is((ingestar_lectura('tok-q-sp01-7f3a', 'Q-SP01-ENT', '2026-12-01 03:00-05', 24.8)->>'estado')::int, 201, 'Lectura válida: 201');
select is((ingestar_lectura('tok-q-sp01-7f3a', 'Q-SP01-ENT', '2026-12-01 03:00-05', 25.1)->>'estado')::int, 422, 'Lectura duplicada: 422');
select is((ingestar_lectura('tok-vencido', 'Q-SP01-ENT', '2026-12-01 03:15-05', 24.0)->>'estado')::int, 401, 'Token inválido: 401');
select is((select count(*)::int from rechazos), 2, 'Los rechazos quedan registrados');

-- Integridad: plazo y validaciones
select is((select vence - conocida from ordenes where id = 'OT-0140'), interval '48 hours', 'Cada orden vence 48 h después de conocida la fuga');
select throws_ok($$ insert into tramos values ('T-99','SP-01','PVC', 20, 2010, '[]') $$, '23514', null, 'Diámetro fuera de 50–1200 mm se rechaza');

-- RLS: la cuadrilla solo ve las órdenes de su cuadrilla (HU21-E04)
set local role authenticated;
set local request.jwt.claim.sub = '33333333-3333-3333-3333-333333333333';
select results_eq($$ select id from ordenes order by id $$, $$ values ('OT-0140'::text) $$, 'La cuadrilla 1 solo ve OT-0140');
select is_empty($$ select id from bitacora $$, 'La cuadrilla no ve la bitácora');

-- La bitácora no se puede modificar (HU23)
reset role;
insert into bitacora (usuario, accion, detalle) values ('jefe@simpa.pe', 'prueba', 'registro inicial');
select throws_ok($$ update bitacora set detalle = 'cambio' $$, 'P0001', 'La bitácora no se puede modificar', 'La bitácora es inmutable');
select throws_ok($$ update ordenes set estado = 'cerrada', cierre = null where id = 'OT-0141' $$, '23514', null, 'Una orden no se cierra sin evidencia');

select * from finish();
rollback;
