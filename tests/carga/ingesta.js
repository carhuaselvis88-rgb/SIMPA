// CP-07 · Prueba de carga de la API de ingesta con k6.
// Uso: k6 run -e SUPABASE_URL=https://xxxx.supabase.co -e ANON_KEY=xxxx tests/carga/ingesta.js
import http from "k6/http";
import { check } from "k6";

export const options = {
  scenarios: {
    lecturas: { executor: "ramping-arrival-rate", startRate: 50, timeUnit: "1m", preAllocatedVUs: 20, maxVUs: 60,
      stages: [{ target: 1000, duration: "2m" }, { target: 1000, duration: "2m" }] },
  },
  thresholds: { http_req_duration: ["p(95)<2000"], http_req_failed: ["rate<0.05"], checks: ["rate>0.95"] },
};

const PUNTOS = [["Q-SP01-ENT", "tok-q-sp01-7f3a", 25], ["P-SP01-01", "tok-p1-21bd", 35], ["P-SP01-02", "tok-p2-9c44", 33], ["P-SP01-03", "tok-p3-e017", 30], ["P-SP01-04", "tok-p4-55aa", 34]];

export default function () {
  const [punto, token, base] = PUNTOS[Math.floor(Math.random() * PUNTOS.length)];
  // marca de tiempo única para no chocar con la regla de duplicados
  const ts = new Date(Date.UTC(2030, 0, 1) + (__VU * 1e9 + __ITER * 1000 + Math.floor(Math.random() * 1000))).toISOString();
  const r = http.post(`${__ENV.SUPABASE_URL}/rest/v1/rpc/ingestar_lectura`,
    JSON.stringify({ p_token: token, p_punto: punto, p_ts: ts, p_valor: +(base + Math.random()).toFixed(2), p_origen: "simulador" }),
    { headers: { apikey: __ENV.ANON_KEY, Authorization: `Bearer ${__ENV.ANON_KEY}`, "Content-Type": "application/json" } });
  check(r, { "respuesta 200": (x) => x.status === 200, "lectura aceptada (201)": (x) => x.json("estado") === 201 });
}
