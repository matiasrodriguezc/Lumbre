// POST /spark con una base falsa (auditoría O6): la segunda chance por consume_credit() y sin carrera (L2), y la
// devolución del cupo cuando la IA falla o no hay par, en retry, extra y "Estoy trabado".
//   deno test -A supabase/functions/_tests/spark.test.ts

import { assert, assertEquals } from "jsr:@std/assert@1";
import { FakeSupabase, loadHandler } from "./fake-supabase.ts";

const spark = await loadHandler("spark");

/** Un gancho ya hecho, con el estado que se pide. */
function pastSpark(db: FakeSupabase, userId: string, status: string) {
  const concepts = db.table("concepts").filter((c) => c.user_id === userId);
  const taken = db.table("sparks").filter((s) => s.user_id === userId).length;
  const [a, b] = [concepts[2 * taken], concepts[2 * taken + 1]];
  db.insert("sparks", [{
    user_id: userId, concept_lo: a.id < b.id ? a.id : b.id, concept_hi: a.id < b.id ? b.id : a.id, mode: "daily",
    title: "A × B", body: "Cuerpo.", status, scheduled_for: "2026-12-30", aimed_project_id: null, project_id: null,
  }]);
}

const sparksOf = (db: FakeSupabase, userId: string) => db.table("sparks").filter((s) => s.user_id === userId);

// ---------------------------------------------------------------
// Segunda chance (L2)
// ---------------------------------------------------------------
Deno.test("spark retry: con el primer gancho descartado sale otro y descuenta first_retry, también al invitado", async () => {
  const db = new FakeSupabase();
  const { id, token } = db.user({ anonymous: true, concepts: 6 });
  pastSpark(db, id, "discarded");
  const { status, body } = await db.call(spark, token, { mode: "retry" });
  assertEquals(status, 200);
  assertEquals(body.spark.mode, "extra");
  assertEquals(db.used(id, "first_retry"), 1);
  assertEquals(db.used(id, "spark_extra"), 0, "no toca el cupo de extras");
  assert(db.rpcCalls.some((c) => c.fn === "claim_first_retry"), "pasa por claim_first_retry (consume_credit)");
  await db.settle();
  assert(db.events.some((e) => e.event === "first_spark_retry"));
});

Deno.test("spark retry: dos pedidos simultáneos no pasan los dos", async () => {
  const db = new FakeSupabase();
  const { id, token } = db.user({ concepts: 6 });
  pastSpark(db, id, "discarded");
  db.rpcDelayMs = 5;
  const results = await Promise.all([db.call(spark, token, { mode: "retry" }), db.call(spark, token, { mode: "retry" })]);
  assertEquals(results.map((r) => r.status).sort(), [200, 429]);
  assertEquals(db.used(id, "first_retry"), 1);
  assertEquals(sparksOf(db, id).length, 2, "un solo gancho nuevo");
});

Deno.test("spark retry: dos reintentos como mucho, y nunca si un gancho sirvió", async () => {
  const db = new FakeSupabase();
  const { id, token } = db.user({ concepts: 6 });
  pastSpark(db, id, "discarded");
  assertEquals((await db.call(spark, token, { mode: "retry" })).status, 200);
  sparksOf(db, id).forEach((s) => (s.status = "discarded"));
  assertEquals((await db.call(spark, token, { mode: "retry" })).status, 200);
  sparksOf(db, id).forEach((s) => (s.status = "discarded"));
  const third = await db.call(spark, token, { mode: "retry" });
  assertEquals(third.status, 429);
  assertEquals(third.body.error, "quota_exceeded");
  assertEquals(db.used(id, "first_retry"), 2);

  const other = new FakeSupabase();
  const saved = other.user({ concepts: 6 });
  pastSpark(other, saved.id, "saved");
  assertEquals((await other.call(spark, saved.token, { mode: "retry" })).status, 429);
  assertEquals(other.used(saved.id, "first_retry"), 0);
});

Deno.test("spark retry: si la IA falla devuelve el reintento", async () => {
  const db = new FakeSupabase();
  const { id, token } = db.user({ concepts: 6 });
  pastSpark(db, id, "discarded");
  db.aiDown = true;
  const { status, body } = await db.call(spark, token, { mode: "retry" });
  assertEquals(status, 503);
  assertEquals(body.error, "ai_unavailable");
  assertEquals(db.used(id, "first_retry"), 0);
  assertEquals(sparksOf(db, id).length, 1);
  // Y se puede volver a pedir.
  db.aiDown = false;
  assertEquals((await db.call(spark, token, { mode: "retry" })).status, 200);
});

Deno.test("spark retry: sin par posible devuelve el reintento", async () => {
  const db = new FakeSupabase();
  const { id, token } = db.user({ concepts: 2 });
  pastSpark(db, id, "discarded");
  const { status } = await db.call(spark, token, { mode: "retry" });
  assertEquals(status, 409);
  assertEquals(db.used(id, "first_retry"), 0);
});

Deno.test("spark retry: sin consentimiento, 403 antes de cobrar", async () => {
  const db = new FakeSupabase();
  const { id, token } = db.user({ consent: false, concepts: 6 });
  pastSpark(db, id, "discarded");
  assertEquals((await db.call(spark, token, { mode: "retry" })).body.error, "ai_consent_required");
  assertEquals(db.used(id, "first_retry"), 0);
});

// ---------------------------------------------------------------
// Extra
// ---------------------------------------------------------------
Deno.test("spark extra: Pro descuenta una extra y, si la IA falla, la devuelve", async () => {
  const db = new FakeSupabase();
  const { id, token } = db.user({ plan: "pro" });
  assertEquals((await db.call(spark, token, { mode: "extra" })).status, 200);
  assertEquals(db.used(id, "spark_extra"), 1);
  db.aiDown = true;
  const { status, body } = await db.call(spark, token, { mode: "extra" });
  assertEquals(status, 503);
  assertEquals(body.error, "ai_unavailable");
  assertEquals(db.used(id, "spark_extra"), 1, "la que falló se devolvió");
});

Deno.test("spark extra: sin par posible devuelve el crédito", async () => {
  const db = new FakeSupabase();
  const { id, token } = db.user({ plan: "pro", concepts: 1 });
  const { status, body } = await db.call(spark, token, { mode: "extra" });
  assertEquals(status, 409);
  assertEquals(body.error, "not_enough_concepts");
  assertEquals(db.used(id, "spark_extra"), 0);
});

Deno.test("spark extra: el invitado no tiene extras y no se le descuenta nada", async () => {
  const db = new FakeSupabase();
  const { id, token } = db.user({ anonymous: true });
  const { status, body } = await db.call(spark, token, { mode: "extra" });
  assertEquals(status, 403);
  assertEquals(body.error, "account_required");
  assertEquals(db.ledger.size, 0);
  assertEquals(sparksOf(db, id).length, 0);
});

Deno.test("spark pick: ids inválidos o repetidos son 400", async () => {
  const db = new FakeSupabase();
  const { token } = db.user({ plan: "pro" });
  for (const concept_ids of [["x", "y"], [crypto.randomUUID()], Array(2).fill("11111111-1111-4111-8111-111111111111")]) {
    assertEquals((await db.call(spark, token, { mode: "pick", concept_ids })).status, 400);
  }
});

// ---------------------------------------------------------------
// "Estoy trabado"
// ---------------------------------------------------------------
function project(db: FakeSupabase, userId: string): string {
  return db.insert("projects", [{
    user_id: userId, name: "Charla", problem: "Que la charla deje algo para hacer", audience: null, constraints: null,
    aimed_at: null, problem_embedding_model: null, problem_embedded_text: null,
  }])[0].id;
}

Deno.test("spark stuck: con IA, si falla devuelve el cupo de la semana", async () => {
  const db = new FakeSupabase();
  const { id, token } = db.user();
  const projectId = project(db, id);
  db.aiDown = true;
  const failed = await db.call(spark, token, { mode: "stuck", project_id: projectId, reason: "none_fit" });
  assertEquals(failed.status, 503);
  assertEquals(db.used(id, "stuck"), 0);
  db.aiDown = false;
  const ok = await db.call(spark, token, { mode: "stuck", project_id: projectId, reason: "other", note: "No sé por dónde arrancar" });
  assertEquals(ok.status, 200);
  assertEquals(ok.body.spark.aimed_project?.id, projectId);
  assertEquals(db.used(id, "stuck"), 1);
  assertEquals((await db.call(spark, token, { mode: "stuck", project_id: projectId, reason: "start" })).status, 429, "free: 1 por semana");
});

Deno.test("spark stuck: start da una consigna sin IA y es la misma ese día", async () => {
  const db = new FakeSupabase();
  const { id, token } = db.user({ plan: "pro" });
  const projectId = project(db, id);
  const first = await db.call(spark, token, { mode: "stuck", project_id: projectId, reason: "start" });
  const second = await db.call(spark, token, { mode: "stuck", project_id: projectId, reason: "start" });
  assertEquals(first.body.prompt, second.body.prompt);
  assertEquals(db.table("llm_calls").length, 0);
  assertEquals(db.used(id, "stuck"), 2);
});

Deno.test("spark stuck: un proyecto ajeno es 404 y no cobra", async () => {
  const db = new FakeSupabase();
  const owner = db.user();
  const other = db.user();
  const projectId = project(db, owner.id);
  const { status } = await db.call(spark, other.token, { mode: "stuck", project_id: projectId, reason: "none_fit" });
  assertEquals(status, 404);
  assertEquals(db.used(other.id, "stuck"), 0);
});
