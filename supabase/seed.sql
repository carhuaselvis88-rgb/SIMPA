-- Datos iniciales de SIMPA (generado por scripts/generar_semilla.ts)

insert into public.roles_iniciales (correo, rol, cuadrilla, nombre) values
  ('jefe@simpa.pe','jefe',null,'Jefe de Control de Pérdidas'),
  ('operador@simpa.pe','operador',null,'Operador de Monitoreo'),
  ('cuadrilla@simpa.pe','cuadrilla','Cuadrilla 1','Técnico de Cuadrilla 1'),
  ('cuadrilla2@simpa.pe','cuadrilla','Cuadrilla 2','Técnico de Cuadrilla 2'),
  ('gerencia@simpa.pe','gerencia',null,'Gerencia de Operaciones')
on conflict (correo) do nothing;

insert into public.sectores values ('SP-01', 'SP-01', 'Sector piloto Wanchaq Norte', true, 18, 2400, 35, 24, '[[-13.5227,-71.9745],[-13.5227,-71.9595],[-13.5327,-71.9585],[-13.5337,-71.9735],[-13.5227,-71.9745]]'::jsonb) on conflict do nothing;
insert into public.sectores values ('SP-02', 'SP-02', 'Wanchaq Sur', false, 14, 1850, 32, 24, '[[-13.5337,-71.9735],[-13.5327,-71.9585],[-13.5417,-71.9595],[-13.5417,-71.9745],[-13.5337,-71.9735]]'::jsonb) on conflict do nothing;
insert into public.sectores values ('SP-03', 'SP-03', 'Magisterio', false, 11, 1320, 41, 12, '[[-13.5227,-71.9595],[-13.5217,-71.9475],[-13.5317,-71.9465],[-13.5327,-71.9585],[-13.5227,-71.9595]]'::jsonb) on conflict do nothing;
insert into public.puntos values ('Q-SP01-ENT', 'SP-01', 'caudal', -13.5229, -71.9743, true) on conflict do nothing;
insert into public.puntos values ('P-SP01-01', 'SP-01', 'presion', -13.5242, -71.9725, false) on conflict do nothing;
insert into public.puntos values ('P-SP01-02', 'SP-01', 'presion', -13.527, -71.9687, false) on conflict do nothing;
insert into public.puntos values ('P-SP01-03', 'SP-01', 'presion', -13.5298, -71.9611, false) on conflict do nothing;
insert into public.puntos values ('P-SP01-04', 'SP-01', 'presion', -13.5326, -71.9649, false) on conflict do nothing;
insert into public.puntos values ('Q-SP02-ENT', 'SP-02', 'caudal', -13.5342, -71.973, true) on conflict do nothing;
insert into public.tokens_ingesta values ('Q-SP01-ENT', 'tok-q-sp01-7f3a') on conflict do nothing;
insert into public.tokens_ingesta values ('P-SP01-01', 'tok-p1-21bd') on conflict do nothing;
insert into public.tokens_ingesta values ('P-SP01-02', 'tok-p2-9c44') on conflict do nothing;
insert into public.tokens_ingesta values ('P-SP01-03', 'tok-p3-e017') on conflict do nothing;
insert into public.tokens_ingesta values ('P-SP01-04', 'tok-p4-55aa') on conflict do nothing;
insert into public.tokens_ingesta values ('Q-SP02-ENT', 'tok-q-sp02-31c0') on conflict do nothing;
insert into public.tramos values ('T-01', 'SP-01', 'PVC', 110, 2018, '[[-13.5242,-71.973],[-13.5242,-71.96]]'::jsonb) on conflict do nothing;
insert into public.tramos values ('T-02', 'SP-01', 'Fierro fundido', 160, 1995, '[[-13.527,-71.973],[-13.527,-71.96]]'::jsonb) on conflict do nothing;
insert into public.tramos values ('T-03', 'SP-01', 'Fierro fundido', 200, 1986, '[[-13.5298,-71.973],[-13.5298,-71.96]]'::jsonb) on conflict do nothing;
insert into public.tramos values ('T-04', 'SP-01', 'PEAD', 200, 1983, '[[-13.5326,-71.973],[-13.5326,-71.96]]'::jsonb) on conflict do nothing;
insert into public.tramos values ('T-05', 'SP-01', 'Asbesto-cemento', 160, 1988, '[[-13.5237,-71.9725],[-13.5325,-71.9725]]'::jsonb) on conflict do nothing;
insert into public.tramos values ('T-06', 'SP-01', 'PVC', 200, 1983, '[[-13.5237,-71.9687],[-13.5325,-71.9687]]'::jsonb) on conflict do nothing;
insert into public.tramos values ('T-07', 'SP-01', 'PVC', 110, 1999, '[[-13.5237,-71.9649],[-13.5325,-71.9649]]'::jsonb) on conflict do nothing;
insert into public.tramos values ('T-08', 'SP-01', 'PVC', 200, 1999, '[[-13.5237,-71.9611],[-13.5325,-71.9611]]'::jsonb) on conflict do nothing;
insert into public.tramos values ('T-09', 'SP-01', 'Fierro fundido', 90, 2018, '[[-13.5242,-71.9706],[-13.5256,-71.9706]]'::jsonb) on conflict do nothing;
insert into public.tramos values ('T-10', 'SP-01', 'PEAD', 90, 2013, '[[-13.527,-71.9706],[-13.5284,-71.9706]]'::jsonb) on conflict do nothing;
insert into public.tramos values ('T-11', 'SP-01', 'PVC', 90, 1994, '[[-13.5298,-71.9706],[-13.5312,-71.9706]]'::jsonb) on conflict do nothing;
insert into public.tramos values ('T-12', 'SP-01', 'PVC', 90, 1983, '[[-13.5326,-71.9706],[-13.534,-71.9706]]'::jsonb) on conflict do nothing;
insert into public.tramos values ('T-13', 'SP-01', 'Asbesto-cemento', 90, 1997, '[[-13.5242,-71.963],[-13.5256,-71.963]]'::jsonb) on conflict do nothing;
insert into public.tramos values ('T-14', 'SP-01', 'PEAD', 90, 2008, '[[-13.527,-71.963],[-13.5284,-71.963]]'::jsonb) on conflict do nothing;
insert into public.tramos values ('T-15', 'SP-01', 'Asbesto-cemento', 90, 1994, '[[-13.5298,-71.963],[-13.5312,-71.963]]'::jsonb) on conflict do nothing;
insert into public.tramos values ('T-16', 'SP-01', 'PVC', 90, 2016, '[[-13.5326,-71.963],[-13.534,-71.963]]'::jsonb) on conflict do nothing;

insert into public.facturacion values ('2026-09','SP-01',39330), ('2026-10','SP-01',40641) on conflict do nothing;

insert into public.alertas (id, sector_id, tipo, prioridad, m3_dia, creada, estado, detalle, tramos) values
  ('AL-0001','SP-01','posible fuga','alta',121,now() - interval '5 hours','abierta','Caudal mínimo nocturno 12,5 L/s vs línea base 9,8 L/s (+27,6 %)','[{"tramo":"T-12","probabilidad":0.43},{"tramo":"T-03","probabilidad":0.22},{"tramo":"T-08","probabilidad":0.14}]'),
  ('AL-0002','SP-01','caída de presión','alta',0,now() - interval '28 hours','abierta','P-SP01-03 cayó 30 % fuera de la banda μ ± 3σ',null)
on conflict do nothing;
insert into public.ordenes (id, origen, sector_id, lat, lng, conocida, cuadrilla, estado, descripcion, reportante) values
  ('OT-0140','ciudadano','SP-01',-13.5262,-71.9702,now() - interval '46 hours','Cuadrilla 1','en atención','Vecino reporta agua aflorando en la vereda (Av. Garcilaso 812)','{"nombre":"María Quispe","telefono":"984 512 377","consentimiento":true}'),
  ('OT-0141','contratista','SP-02',-13.5369,-71.9661,now() - interval '30 hours','Cuadrilla 2','asignada','Contratista de obra rompió conexión domiciliaria',null),
  ('OT-0142','ciudadano','SP-01',-13.5301,-71.9648,now() - interval '10 hours',null,'registrada','Humedad constante en la pista frente al mercado','{"nombre":"Jorge Huallpa","telefono":"974 220 118","consentimiento":true}')
on conflict do nothing;
