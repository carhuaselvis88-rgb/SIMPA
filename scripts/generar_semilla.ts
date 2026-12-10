// Genera supabase/seed.sql a partir del gemelo digital del sector piloto.
import { writeFileSync } from "node:fs";
import { SECTORES, PUNTOS, TRAMOS } from "../src/data/gemelo";
const q = (s: string) => `'${s.replace(/'/g, "''")}'`;
const j = (o: unknown) => `${q(JSON.stringify(o))}::jsonb`;
const TOKENS: Record<string, string> = { "Q-SP01-ENT": "tok-q-sp01-7f3a", "P-SP01-01": "tok-p1-21bd", "P-SP01-02": "tok-p2-9c44", "P-SP01-03": "tok-p3-e017", "P-SP01-04": "tok-p4-55aa", "Q-SP02-ENT": "tok-q-sp02-31c0" };
const L: string[] = ["-- Datos iniciales de SIMPA (generado por scripts/generar_semilla.ts)", ""];
L.push("insert into public.roles_iniciales (correo, rol, cuadrilla, nombre) values",
  "  ('jefe@simpa.pe','jefe',null,'Jefe de Control de Pérdidas'),",
  "  ('operador@simpa.pe','operador',null,'Operador de Monitoreo'),",
  "  ('cuadrilla@simpa.pe','cuadrilla','Cuadrilla 1','Técnico de Cuadrilla 1'),",
  "  ('cuadrilla2@simpa.pe','cuadrilla','Cuadrilla 2','Técnico de Cuadrilla 2'),",
  "  ('gerencia@simpa.pe','gerencia',null,'Gerencia de Operaciones')",
  "on conflict (correo) do nothing;", "");
for (const s of SECTORES) L.push(`insert into public.sectores values (${q(s.id)}, ${q(s.codigo)}, ${q(s.nombre)}, ${s.piloto}, ${s.redKm}, ${s.conexiones}, ${s.presionMedia}, ${s.continuo24h ? 24 : 12}, ${j(s.anillo)}) on conflict do nothing;`);
for (const p of PUNTOS) L.push(`insert into public.puntos values (${q(p.id)}, ${q(p.sector)}, ${q(p.tipo)}, ${p.pos[0]}, ${p.pos[1]}, ${p.rol === "entrada"}) on conflict do nothing;`);
for (const [k, v] of Object.entries(TOKENS)) if (PUNTOS.some((p) => p.id === k)) L.push(`insert into public.tokens_ingesta values (${q(k)}, ${q(v)}) on conflict do nothing;`);
for (const t of TRAMOS) L.push(`insert into public.tramos values (${q(t.id)}, ${q(t.sector)}, ${q(t.material)}, ${t.diametroMm}, ${t.anio}, ${j(t.linea)}) on conflict do nothing;`);
L.push("", "insert into public.facturacion values ('2026-09','SP-01',39330), ('2026-10','SP-01',40641) on conflict do nothing;");
L.push("", "insert into public.alertas (id, sector_id, tipo, prioridad, m3_dia, creada, estado, detalle, tramos) values",
  "  ('AL-0001','SP-01','posible fuga','alta',121,now() - interval '5 hours','abierta','Caudal mínimo nocturno 12,5 L/s vs línea base 9,8 L/s (+27,6 %)','[{\"tramo\":\"T-12\",\"probabilidad\":0.43},{\"tramo\":\"T-03\",\"probabilidad\":0.22},{\"tramo\":\"T-08\",\"probabilidad\":0.14}]'),",
  "  ('AL-0002','SP-01','caída de presión','alta',0,now() - interval '28 hours','abierta','P-SP01-03 cayó 30 % fuera de la banda μ ± 3σ',null)",
  "on conflict do nothing;",
  "insert into public.ordenes (id, origen, sector_id, lat, lng, conocida, cuadrilla, estado, descripcion, reportante) values",
  "  ('OT-0140','ciudadano','SP-01',-13.5262,-71.9702,now() - interval '46 hours','Cuadrilla 1','en atención','Vecino reporta agua aflorando en la vereda (Av. Garcilaso 812)','{\"nombre\":\"María Quispe\",\"telefono\":\"984 512 377\",\"consentimiento\":true}'),",
  "  ('OT-0141','contratista','SP-02',-13.5369,-71.9661,now() - interval '30 hours','Cuadrilla 2','asignada','Contratista de obra rompió conexión domiciliaria',null),",
  "  ('OT-0142','ciudadano','SP-01',-13.5301,-71.9648,now() - interval '10 hours',null,'registrada','Humedad constante en la pista frente al mercado','{\"nombre\":\"Jorge Huallpa\",\"telefono\":\"974 220 118\",\"consentimiento\":true}')",
  "on conflict do nothing;");
writeFileSync("supabase/seed.sql", L.join("\n") + "\n");
console.log("seed.sql:", L.length, "líneas");
