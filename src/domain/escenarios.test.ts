// CP-13 · Cinco escenarios de fuga del gemelo digital: se detectan por caudal nocturno
// y el tramo real queda entre los 3 más probables.
import { evaluarMNF, tramosProbables } from "./alertas";
import { PUNTOS } from "../data/gemelo";

const BASE = 9.8;
const vecinos = Object.fromEntries(PUNTOS.map((p) => [p.id, p.tramos]));
// La caída de presión es mayor en el punto más cercano a la fuga.
const ESCENARIOS = [
  { nombre: "E1 fuga en T-12", caudal: 2.7, punto: "P-SP01-03" },
  { nombre: "E2 fuga mayor", caudal: 4.0, punto: "P-SP01-02" },
  { nombre: "E3 fuga en el límite", caudal: 2.1, punto: "P-SP01-04" },
  { nombre: "E4 fuga cerca de la entrada", caudal: 3.2, punto: "P-SP01-01" },
  { nombre: "E5 fuga lenta acumulada", caudal: 2.5, punto: "P-SP01-03" },
];

describe("CP-13 · detección de fugas en 5 escenarios del gemelo", () => {
  for (const e of ESCENARIOS) {
    it(`${e.nombre}: genera alerta y ubica el tramo`, () => {
      const r = evaluarMNF(BASE + e.caudal, BASE);
      expect(r.alerta).toBe(true);
      const caidas = PUNTOS.filter((p) => p.tipo === "presion").map((p) => ({ punto: p.id, caidaPct: p.id === e.punto ? 30 : 4 }));
      const top = tramosProbables(caidas, vecinos).map((t) => t.tramo);
      expect(top).toContain(vecinos[e.punto][0]);
    });
  }
  it("una variación normal (+10 %) no genera alerta", () => expect(evaluarMNF(BASE * 1.1, BASE).alerta).toBe(false));
});
