# SIMPA · Sistema Inteligente de Monitoreo de Pérdidas de Agua

Prototipo funcional (PWA) del proyecto SIMPA — Taller de Proyectos 2, Universidad Continental.
Caso de estudio: SEDACUSCO S.A., sector piloto SP-01 Wanchaq Norte (datos de un gemelo digital).

## Cuentas de demostración (contraseña `Simpa2026!`)

| Cuenta | Módulos |
|---|---|
| jefe@simpa.pe | Todos |
| operador@simpa.pe | Tablero, mapa, monitoreo, alertas y órdenes |
| cuadrilla@simpa.pe | App de cuadrilla (Cuadrilla 1) |
| gerencia@simpa.pe | Tablero, balance y rendimiento |

## Comandos

```bash
npm ci
npm run dev          # http://localhost:5173
npm test             # 27 pruebas unitarias + cobertura (Vitest)
npx playwright install chromium
npm run test:e2e     # 16 pruebas de aceptación y calidad (Playwright + axe-core)
npm run build        # versión de producción en dist/
```

## Estructura

- `src/domain` — reglas de negocio puras (balance IWA, ILI, caudal nocturno, semáforo 48 h, validaciones, permisos).
- `src/data` — gemelo digital, simulador y repositorio local (se reemplaza por Supabase).
- `src/ui`, `src/pages` — 17 vistas en React.
- `tests/e2e` — pruebas de aceptación de HU01, HU02, HU04 y HU21 y pruebas de calidad.
- `reports/` — evidencias (capturas, Lighthouse, axe, mediciones).

## Publicar en Cloudflare Pages (gratis)

1. Cloudflare → Workers & Pages → Create → Pages → Connect to Git → elegir el repositorio.
2. Framework preset: **Vite** · Build command: `npm run build` · Output directory: `dist` · Variable `NODE_VERSION=22`.

<<<<<<< Updated upstream
=======

## Base de datos (Supabase)

1. Crear un proyecto gratis en https://supabase.com (región São Paulo).
2. En **SQL Editor**, ejecutar en orden `supabase/migrations/20261208000000_esquema.sql` y `supabase/seed.sql`.
3. En **Authentication → Users → Add user**, crear con contraseña `Simpa2026!` y «Auto confirm»:
   jefe@simpa.pe, operador@simpa.pe, cuadrilla@simpa.pe, cuadrilla2@simpa.pe y gerencia@simpa.pe.
   Cada perfil y su rol se crean solos (tabla `perfiles`).
4. Copiar `.env.example` como `.env.local` y pegar la **Project URL** y la **anon public key** (Settings → API).
5. En Cloudflare Pages → Settings → Environment variables, agregar las mismas dos variables y volver a desplegar.

Pruebas de la base: `supabase test db` (pgTAP, 19 pruebas). Prueba de carga: `k6 run -e SUPABASE_URL=... -e ANON_KEY=... tests/carga/ingesta.js`.
API de ingesta: `POST {SUPABASE_URL}/rest/v1/rpc/ingestar_lectura` con `{"p_token","p_punto","p_ts","p_valor"}`.
>>>>>>> Stashed changes
