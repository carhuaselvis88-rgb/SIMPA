// Conexión con la base de datos en Supabase (PostgreSQL + Auth + Realtime).
// Si no hay variables de entorno, la app funciona solo con el repositorio local.
import { createClient, type SupabaseClient } from "@supabase/supabase-js";
import type { Estado, Alerta, Orden, Hallazgo, PruebaPasos, Evento } from "./store";
import type { Sector, Tramo, LecturaSerie } from "./gemelo";
import type { Rol } from "../domain/seguridad";

const URL = import.meta.env.VITE_SUPABASE_URL as string | undefined;
const KEY = import.meta.env.VITE_SUPABASE_ANON_KEY as string | undefined;
export const nube: SupabaseClient | null = URL && KEY ? createClient(URL, KEY) : null;
export const conNube = !!nube;

export interface Perfil { correo: string; nombre: string; rol: Rol; cuadrilla?: string }
let estadoNube: "sin configurar" | "conectado" | "error" = conNube ? "conectado" : "sin configurar";
let ultimoError = "";
export const infoNube = () => ({ estado: estadoNube, error: ultimoError, url: URL ?? "" });
const fallo = (e: { message: string } | null) => { if (e) { estadoNube = "error"; ultimoError = e.message; console.warn("[SIMPA] Supabase:", e.message); } else estadoNube = "conectado"; };

export async function entrarNube(correo: string, clave: string): Promise<Perfil | string> {
  if (!nube) return "Base de datos no configurada";
  const { data, error } = await nube.auth.signInWithPassword({ email: correo, password: clave });
  if (error || !data.user) return "Correo o contraseña incorrectos.";
  const { data: p, error: e2 } = await nube.from("perfiles").select("correo,nombre,rol,cuadrilla,activo").eq("id", data.user.id).single();
  if (e2 || !p || !p.activo) { await nube.auth.signOut(); return "La cuenta no tiene un perfil activo."; }
  return { correo: p.correo, nombre: p.nombre, rol: p.rol, cuadrilla: p.cuadrilla ?? undefined };
}
export async function salirNube() { if (nube) await nube.auth.signOut(); }

// ---------- Conversión entre filas de la base y el modelo de la app ----------
const t = (ms: number) => new Date(ms).toISOString();
const ms = (iso: string) => new Date(iso).getTime();
const filaSector = (s: Sector) => ({ id: s.id, codigo: s.codigo, nombre: s.nombre, piloto: s.piloto, longitud_km: s.redKm, conexiones: s.conexiones, presion_media_m: s.presionMedia, horas_servicio: s.continuo24h ? 24 : 12, anillo: s.anillo });
const deSector = (r: any): Sector => ({ id: r.id, codigo: r.codigo, nombre: r.nombre, piloto: r.piloto, redKm: Number(r.longitud_km), conexiones: r.conexiones, presionMedia: Number(r.presion_media_m), continuo24h: r.horas_servicio === 24, anillo: r.anillo });
const filaTramo = (x: Tramo) => ({ id: x.id, sector_id: x.sector, material: x.material, diametro_mm: x.diametroMm, anio: x.anio, linea: x.linea });
const deTramo = (r: any, prev?: Tramo): Tramo => ({ id: r.id, sector: r.sector_id, material: r.material, diametroMm: r.diametro_mm, anio: r.anio, estado: prev?.estado ?? "operativo", linea: r.linea });
const filaAlerta = (a: Alerta) => ({ id: a.id, sector_id: a.sector, tipo: a.tipo, prioridad: a.prioridad, m3_dia: a.m3Dia, creada: t(a.creada), estado: a.estado, motivo: a.motivo ?? null, detalle: a.detalle, tramos: a.tramos ?? null });
const deAlerta = (r: any): Alerta => ({ id: r.id, sector: r.sector_id, tipo: r.tipo, prioridad: r.prioridad, m3Dia: Number(r.m3_dia), creada: ms(r.creada), estado: r.estado, motivo: r.motivo ?? undefined, detalle: r.detalle, tramos: r.tramos ?? undefined });
const filaOrden = (o: Orden) => ({ id: o.id, alerta_id: o.alerta ?? null, origen: o.origen, sector_id: o.sector, tramo_id: o.tramo ?? null, lat: o.pos[0], lng: o.pos[1], conocida: t(o.conocida), cuadrilla: o.cuadrilla ?? null, estado: o.estado, descripcion: o.descripcion, reportante: o.reportante ?? null, cierre: o.cierre ?? null });
const deOrden = (r: any): Orden => ({ id: r.id, alerta: r.alerta_id ?? undefined, origen: r.origen, sector: r.sector_id, tramo: r.tramo_id ?? undefined, pos: [Number(r.lat), Number(r.lng)], conocida: ms(r.conocida), vence: ms(r.vence), cuadrilla: r.cuadrilla ?? undefined, estado: r.estado, descripcion: r.descripcion, reportante: r.reportante ?? undefined, cierre: r.cierre ?? undefined });
const filaHallazgo = (h: Hallazgo) => ({ id: h.id, orden_id: h.orden, metodo: h.metodo, tipo: h.tipo, lat: h.pos[0], lng: h.pos[1], precision_m: h.precision, fotos: h.fotos, ts: t(h.ts) });
const deHallazgo = (r: any): Hallazgo => ({ id: r.id, orden: r.orden_id, metodo: r.metodo, tipo: r.tipo, pos: [Number(r.lat), Number(r.lng)], precision: Number(r.precision_m ?? 0), fotos: r.fotos, ts: ms(r.ts), sincronizado: true });
const filaPrueba = (p: PruebaPasos) => ({ id: p.id, sector_id: p.sector, orden: p.orden, pasos: p.pasos, estado: p.estado });
const dePrueba = (r: any): PruebaPasos => ({ id: r.id, sector: r.sector_id, orden: r.orden, pasos: r.pasos, estado: r.estado });
const deEvento = (r: any): Evento => ({ id: "E-" + r.id, ts: ms(r.ts), usuario: r.usuario, accion: r.accion, detalle: r.detalle });
const deLectura = (r: any): LecturaSerie => ({ punto: r.punto_id, ts: ms(r.ts), valor: Number(r.valor), origen: r.origen });

/** Trae los datos de la base al repositorio local después de iniciar sesión. */
export async function descargar(rol: Rol): Promise<Partial<Estado>> {
  if (!nube) return {};
  const desde = new Date(Date.now() - 14 * 864e5).toISOString();
  const q = await Promise.all([
    nube.from("sectores").select("*").order("id"),
    nube.from("tramos").select("*").order("id"),
    nube.from("alertas").select("*").order("creada", { ascending: false }),
    nube.from("ordenes").select("*").order("conocida", { ascending: false }),
    nube.from("hallazgos").select("*").order("ts", { ascending: false }),
    rol === "jefe" ? nube.from("bitacora").select("*").order("id", { ascending: false }).limit(300) : Promise.resolve({ data: [], error: null }),
    rol !== "cuadrilla" ? nube.from("lecturas").select("punto_id,ts,valor,origen").gte("ts", desde).neq("origen", "simulador").limit(5000) : Promise.resolve({ data: [], error: null }),
    nube.from("facturacion").select("*").eq("sector_id", "SP-01"),
    rol === "jefe" ? nube.from("pruebas_pasos").select("*") : Promise.resolve({ data: [], error: null }),
    rol === "jefe" || rol === "operador" ? nube.from("rechazos").select("*").order("id", { ascending: false }).limit(100) : Promise.resolve({ data: [], error: null }),
  ]);
  const err = q.find((r) => r.error); fallo(err ? (err.error as { message: string }) : null);
  const [sec, tra, ale, ord, hal, bit, lec, fac, pru, rec] = q.map((r) => (r.data ?? []) as any[]);
  const facturado: Record<string, number | null> = { "2026-11": null, "2026-12": null };
  fac.forEach((f) => { facturado[f.periodo] = f.volumen_m3 === null ? null : Number(f.volumen_m3); });
  const parcial: Partial<Estado> = { alertas: ale.map(deAlerta), ordenes: ord.map(deOrden), hallazgos: hal.map(deHallazgo), bitacora: bit.map(deEvento), lecturasExtra: lec.map(deLectura), facturado, pruebas: pru.map(dePrueba), rechazos: rec.map((r) => ({ ts: ms(r.ts), punto: r.punto_id ?? "", motivo: r.motivo })) };
  if (sec.length) parcial.sectores = sec.map(deSector);
  if (tra.length) parcial.tramos = tra.map((r) => deTramo(r));
  instantanea = null;
  return parcial;
}

// ---------- Envío de cambios: compara el estado anterior con el nuevo ----------
let instantanea: Record<string, Map<string, string>> | null = null;
const colecciones: [keyof Estado, string, (x: any) => any][] = [
  ["sectores", "sectores", filaSector], ["tramos", "tramos", filaTramo], ["alertas", "alertas", filaAlerta],
  ["ordenes", "ordenes", filaOrden], ["hallazgos", "hallazgos", filaHallazgo], ["pruebas", "pruebas_pasos", filaPrueba],
];
const firma = (e: Estado) => Object.fromEntries(colecciones.map(([k]) => [k as string, new Map((e[k] as { id: string }[]).map((x) => [x.id, JSON.stringify(x)]))]));
let bitacoraVista = new Set<string>(); let lecturasVistas = new Set<string>(); let facturadoVisto = "";
let activo = false;

export function iniciarSincronizacion(e: Estado) {
  instantanea = firma(e); activo = true;
  bitacoraVista = new Set(e.bitacora.map((b) => b.id));
  lecturasVistas = new Set(e.lecturasExtra.map((l) => l.punto + l.ts));
  facturadoVisto = JSON.stringify(e.facturado);
}
export function detenerSincronizacion() { activo = false; instantanea = null; }

export async function enviarCambios(e: Estado) {
  if (!nube || !activo || !instantanea) return;
  const nueva = firma(e); const previa = instantanea; instantanea = nueva;
  // Lo registrado «sin señal» espera en la cola del celular: se envía al sincronizar.
  const enCola = new Set(e.cola.map((c) => (c.payload as { id?: string })?.id).filter(Boolean) as string[]);
  const espera = (k: string, x: { id: string; sincronizado?: boolean }) => enCola.has(x.id) || (k === "hallazgos" && x.sincronizado === false);
  for (const [k, tabla, fila] of colecciones) {
    const cambios = (e[k] as { id: string }[]).filter((x) => {
      if (previa[k as string].get(x.id) === nueva[k as string].get(x.id)) return false;
      if (espera(k as string, x)) { const v = previa[k as string].get(x.id); if (v === undefined) nueva[k as string].delete(x.id); else nueva[k as string].set(x.id, v); return false; }
      return true;
    });
    // Filas nuevas: insert. Filas existentes: update (la cuadrilla puede actualizar su orden pero no crear órdenes).
    const nuevos = cambios.filter((x) => !previa[k as string].has(x.id));
    const existentes = cambios.filter((x) => previa[k as string].has(x.id));
    if (nuevos.length) { const { error } = await nube.from(tabla).upsert(nuevos.map(fila)); fallo(error); }
    for (const x of existentes) { const { id, ...resto } = fila(x); const { error } = await nube.from(tabla).update(resto).eq("id", id); fallo(error); }
  }
  const nuevosEv = e.bitacora.filter((b) => !bitacoraVista.has(b.id));
  nuevosEv.forEach((b) => bitacoraVista.add(b.id));
  if (nuevosEv.length) { const { error } = await nube.from("bitacora").insert(nuevosEv.reverse().map((b) => ({ ts: t(b.ts), usuario: b.usuario, accion: b.accion, detalle: b.detalle }))); fallo(error); }
  const nuevasL = e.lecturasExtra.filter((l) => !lecturasVistas.has(l.punto + l.ts) && l.origen !== "api");
  e.lecturasExtra.forEach((l) => lecturasVistas.add(l.punto + l.ts));
  if (nuevasL.length) { const { error } = await nube.from("lecturas").upsert(nuevasL.map((l) => ({ punto_id: l.punto, ts: t(l.ts), valor: l.valor, origen: l.origen })), { onConflict: "punto_id,ts", ignoreDuplicates: true }); fallo(error); }
  const fac = JSON.stringify(e.facturado);
  if (fac !== facturadoVisto) {
    facturadoVisto = fac;
    const filas = Object.entries(e.facturado).filter(([, v]) => v !== null).map(([periodo, v]) => ({ periodo, sector_id: "SP-01", volumen_m3: v }));
    if (filas.length) { const { error } = await nube.from("facturacion").upsert(filas); fallo(error); }
  }
}

/** API de ingesta real (función ingestar_lectura en la base). */
export async function ingestar(token: string, punto: string, ts: number, valor: number) {
  if (!nube) return null;
  const { data, error } = await nube.rpc("ingestar_lectura", { p_token: token, p_punto: punto, p_ts: t(ts), p_valor: valor });
  fallo(error);
  return error ? { estado: 500, error: error.message } : (data as { estado: number; error?: string; id?: number });
}

/** Cambios hechos por otros usuarios llegan en vivo (Supabase Realtime). */
export function escucharCambios(alCambiar: (tabla: string, fila: any) => void) {
  if (!nube) return () => {};
  const canal = nube.channel("simpa").on("postgres_changes", { event: "*", schema: "public" }, (p) => alCambiar(p.table, p.new)).subscribe();
  return () => { nube.removeChannel(canal); };
}
export const convertir = { deAlerta, deOrden, deHallazgo, deLectura, deEvento };
