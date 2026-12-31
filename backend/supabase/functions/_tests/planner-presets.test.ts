// Atajos del planificador (auditoría del 31/12/2026, P3): sirven para cualquier campo y ninguno da un veredicto (D24).
//   deno test -A supabase/functions/_tests/planner-presets.test.ts

import { assert, assertEquals } from "jsr:@std/assert@1";
import { localPlanner } from "../_shared/ai/providers/local.ts";
import { detectPreset, PLANNER_SYSTEM, PRESET_MESSAGES } from "../_shared/ai/prompts/planner.v1.ts";
import type { ConceptBrief, PlannerPreset } from "../_shared/ai/types.ts";

const A: ConceptBrief = { id: "a", title: "Arqueología urbana", thesis: "Cada ciudad guarda capas de historia.", principle: null };
const B: ConceptBrief = { id: "b", title: "Podcasts narrativos", thesis: "Una historia por capítulos retiene más.", principle: null };

// Los textos que manda la app (PlannerSupport.swift), en los dos idiomas.
const APP: Record<string, PlannerPreset> = {
  "¿Cuál es la prueba más chica que puedo hacer esta semana para saber si esta idea funciona?": "smallest_test",
  "¿A quién le mostrarías esta idea primero, y qué le preguntarías?": "who_to_ask",
  "Haceme la pregunta más difícil sobre esta idea, sin darme tu veredicto.": "hard_question",
  "What's the smallest test I can run this week to know if this idea works?": "smallest_test",
  "Who would you show this idea to first, and what would you ask them?": "who_to_ask",
  "Ask me the hardest question about this idea, without giving me your verdict.": "hard_question",
};

Deno.test("los atajos de la app se reconocen en español y en inglés", () => {
  for (const [message, preset] of Object.entries(APP)) assertEquals(detectPreset(message), preset, message);
  for (const [preset, message] of Object.entries(PRESET_MESSAGES)) assertEquals(detectPreset(message), preset);
  assertEquals(detectPreset("¿Qué te parece?"), null);
});

Deno.test("el prompt pide atajos para cualquier campo y que el abogado del diablo pregunte en vez de dictaminar", () => {
  assert(PLANNER_SYSTEM.includes("Sirve para cualquier campo"));
  assert(PLANNER_SYSTEM.includes("sin responderla ni dar tu veredicto"));
  assert(PLANNER_SYSTEM.includes("abogado del diablo\": no des un veredicto"));
});

Deno.test("el proveedor local responde cada atajo nuevo, y la pregunta difícil es una sola pregunta", () => {
  const base = { kind: "planner" as const, deep: false, message: "", spark: { title: "Excavar la ciudad", body: "" }, a: A, b: B, project: null };
  for (const preset of ["smallest_test", "who_to_ask", "hard_question"] as const) {
    const text = localPlanner({ ...base, preset });
    assert(text.length > 20, preset);
    assert(!/stack|backlog/i.test(text), `${preset} no habla de software`);
  }
  const hard = localPlanner({ ...base, preset: "hard_question" });
  assertEquals((hard.match(/\?/g) ?? []).length, 1);
});
