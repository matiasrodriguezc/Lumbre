// POST /today con una base falsa (auditoría O6): el diario sin cupo, el contrato y el cambio de mira (L1), que rehace
// el diario sin abrir pasando por consume_credit() con el cupo `aim_change` (3 por día) y lo devuelve si falla.
//   deno test -A supabase/functions/_tests/today.test.ts

import { assert, assertEquals, assertNotEquals } from "jsr:@std/assert@1";
import { DbRaise, FakeSupabase, loadHandler, TODAY } from "./fake-supabase.ts";
import { responseValidator } from "./validate-response.ts";

const today = await loadHandler("today");
const validateToday = await responseValidator("/today", "200");

function withProject(db: FakeSupabase, userId: string, name = "Revista") {
  const [project] = db.insert("projects", [{
    user_id: userId, name, problem: "Que la lean y no la tiren", audience: null, constraints: null,
    aimed_at: null, problem_embedding_model: null, problem_embedded_text: null,
  }]);
  return project.id as string;
}

const daily = (db: FakeSupabase, userId: string) =>
  db.table("sparks").find((s) => s.user_id === userId && s.mode === "daily" && s.scheduled_for === TODAY);
const sparkCalls = (db: FakeSupabase) => db.table("llm_calls").filter((c) => c.feature === "spark").length;

Deno.test("today: genera el diario sin gastar cupos y la respuesta cumple el contrato", async () => {
  const db = new FakeSupabase();
  const { id, token } = db.user();
  const { status, body } = await db.call(today, token);
  assertEquals(status, 200);
  assert(body.spark, "hay gancho diario");
  assertEquals(body.spark.mode, "daily");
  assertEquals(body.aim, undefined, "sin aim en el pedido no hay aim en la respuesta");
  assertEquals([...db.ledger.values()].reduce((a, b) => a + b, 0), 0, "el diario no descuenta nada");
  assert(validateToday(body), JSON.stringify(validateToday.errors));
  // Abrir Hoy otra vez no vuelve a llamar al modelo.
  await db.call(today, token);
  assertEquals(sparkCalls(db), 1);
  assertEquals(daily(db, id)!.id, body.spark.id);
});

Deno.test("today: sin sesión, 401", async () => {
  const db = new FakeSupabase();
  assertEquals((await db.call(today, null)).status, 401);
});

Deno.test("today: con el tope por hora pasado, 429 rate_limited", async () => {
  const db = new FakeSupabase();
  const { token } = db.user();
  db.rpcs.set("hit_rate_limit", () => false);
  const { status, body } = await db.call(today, token);
  assertEquals(status, 429);
  assertEquals(body.error, "rate_limited");
});

Deno.test("today L1: cambiar la mira rehace el diario sin abrir hasta 3 veces por día; después la mira cambia y el gancho no", async () => {
  const db = new FakeSupabase();
  const { id, token } = db.user();
  const project = withProject(db, id);
  await db.call(today, token);
  assertEquals(sparkCalls(db), 1);

  const aims = [{ project_id: project }, { skip_today: true }, { project_id: project }];
  for (const [i, aim] of aims.entries()) {
    const { status, body } = await db.call(today, token, { aim });
    assertEquals(status, 200);
    assertEquals(body.aim, { regenerated: true, limit_reached: false }, `cambio ${i + 1}`);
    assertEquals(body.spark.aimed_project?.id ?? null, aim.project_id ?? null, `el diario va a la mira nueva (${i + 1})`);
    assert(validateToday(body), JSON.stringify(validateToday.errors));
  }
  assertEquals(db.used(id, "aim_change"), 3);
  assertEquals(sparkCalls(db), 4);

  // El cuarto: la mira cambia ("Libre por hoy" queda anotado), pero el gancho de hoy sigue siendo el del proyecto.
  const before = daily(db, id)!;
  const { body } = await db.call(today, token, { aim: { skip_today: true } });
  assertEquals(body.aim, { regenerated: false, limit_reached: true });
  assertEquals(body.spark.id, before.id);
  assertEquals(body.spark.aimed_project?.id, project);
  assertEquals(db.table("profiles").find((p) => p.id === id)!.aim_skip_date, TODAY);
  assertEquals(sparkCalls(db), 4, "sin cupo no hay otra llamada al modelo");
  await db.settle();
  assert(db.events.some((e) => e.event === "quota_reached" && e.properties.kind === "aim_change"));
});

Deno.test("today L1: alternar la mira muchas veces no pasa de 3 generaciones extra", async () => {
  const db = new FakeSupabase();
  const { id, token } = db.user({ concepts: 6 });
  const project = withProject(db, id);
  await db.call(today, token);
  for (let i = 0; i < 20; i++) {
    await db.call(today, token, { aim: i % 2 ? { skip_today: true } : { project_id: project } });
  }
  assertEquals(sparkCalls(db), 1 + 3);
  assertEquals(db.used(id, "aim_change"), 3);
});

Deno.test("today L1: si el diario ya es para esa mira o ya se abrió, no se rehace ni se cobra", async () => {
  const db = new FakeSupabase();
  const { id, token } = db.user();
  const project = withProject(db, id);
  await db.call(today, token);

  // Ya era "libre": elegir "Libre por hoy" no cambia nada.
  let { body } = await db.call(today, token, { aim: { skip_today: true } });
  assertEquals(body.aim, { regenerated: false, limit_reached: false });

  // Abierto: la mira cambia, pero lo que ya vio no se toca.
  daily(db, id)!.status = "revealed";
  ({ body } = await db.call(today, token, { aim: { project_id: project } }));
  assertEquals(body.aim, { regenerated: false, limit_reached: false });
  assertEquals(body.spark.aimed_project, null);
  assertEquals(db.used(id, "aim_change"), 0);
  assertEquals(sparkCalls(db), 1);
});

Deno.test("today L1: si rehacer el diario falla, el cupo se devuelve", async () => {
  const db = new FakeSupabase();
  const { id, token } = db.user();
  const project = withProject(db, id);
  await db.call(today, token);
  db.rpcs.set("create_spark", () => {
    throw new DbRaise("boom");
  });
  const { status, body } = await db.call(today, token, { aim: { project_id: project } });
  assertEquals(status, 200);
  assertEquals(body.aim, { regenerated: false, limit_reached: false });
  assertEquals(db.used(id, "aim_change"), 0, "devuelto");
});

Deno.test("today L1: sin consentimiento para la IA, cambiar la mira no borra el diario", async () => {
  const db = new FakeSupabase();
  const { id, token } = db.user();
  const project = withProject(db, id);
  await db.call(today, token);
  const before = daily(db, id)!.id;
  db.table("profiles").find((p) => p.id === id)!.ai_consent_at = null;
  const { body } = await db.call(today, token, { aim: { project_id: project } });
  assertEquals(body.spark.id, before);
  assertEquals(body.aim.regenerated, false);
  assertEquals(db.used(id, "aim_change"), 0);
});

Deno.test("today L1: una mira con id inválido es 400 y no toca nada", async () => {
  const db = new FakeSupabase();
  const { id, token } = db.user();
  await db.call(today, token);
  const { status } = await db.call(today, token, { aim: { project_id: "no-es-un-uuid" } });
  assertEquals(status, 400);
  assertEquals(db.used(id, "aim_change"), 0);
  assertNotEquals(daily(db, id), undefined);
});
