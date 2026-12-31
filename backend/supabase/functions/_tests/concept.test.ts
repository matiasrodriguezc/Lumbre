// POST /concept (auditoría del 31/12/2026, P5): corregir el principio de un hallazgo recalcula su embedding, solo con
// los hallazgos propios y pasando por consume_credit() con el cupo `concept_edit`.
//   deno test -A supabase/functions/_tests/concept.test.ts

import { assert, assertEquals, assertNotEquals } from "jsr:@std/assert@1";
import { captureLogs, FakeSupabase, loadHandler } from "./fake-supabase.ts";
const concept = await loadHandler("concept");

const conceptOf = (db: FakeSupabase, userId: string) => db.table("concepts").find((c) => c.user_id === userId)!;

Deno.test("concept: guarda el principio y recalcula el embedding en el momento", async () => {
  const db = new FakeSupabase();
  const { id, token } = db.user();
  const target = conceptOf(db, id);
  target.embedding = "[0.1]";
  const { status, body } = await db.call(concept, token, { concept_id: target.id, principle: "  Lo escaso  se cuida más. " });
  assertEquals(status, 200);
  assertEquals(body.concept.principle, "Lo escaso se cuida más.");
  assertEquals(body.embedded, true);
  assertNotEquals(target.embedding, "[0.1]", "el vector se recalculó");
  assert(target.embedding_model, "con el modelo actual");
  assertEquals(db.used(id, "concept_edit"), 1);
});

Deno.test("concept: vacío borra el principio", async () => {
  const db = new FakeSupabase();
  const { id, token } = db.user();
  const target = conceptOf(db, id);
  const { status, body } = await db.call(concept, token, { concept_id: target.id, principle: "   " });
  assertEquals(status, 200);
  assertEquals(body.concept.principle, null);
});

Deno.test("concept: el hallazgo de otra persona da 404, no se toca y no gasta cupo", async () => {
  const db = new FakeSupabase();
  const owner = db.user();
  const other = db.user();
  const target = conceptOf(db, owner.id);
  const before = target.principle;
  const { status, body } = await db.call(concept, other.token, { concept_id: target.id, principle: "Otra cosa." });
  assertEquals(status, 404);
  assertEquals(body.error, "not_found");
  assertEquals(target.principle, before);
  assertEquals(db.used(other.id, "concept_edit"), 0);
});

Deno.test("concept: sin sesión 401; id o texto inválidos 400", async () => {
  const db = new FakeSupabase();
  const { id, token } = db.user();
  assertEquals((await db.call(concept, null, {})).status, 401);
  assertEquals((await db.call(concept, token, { concept_id: "no", principle: "x" })).status, 400);
  assertEquals((await db.call(concept, token, { concept_id: conceptOf(db, id).id })).status, 400);
  assertEquals((await db.call(concept, token, { concept_id: conceptOf(db, id).id, principle: "x".repeat(601) })).status, 400);
  assertEquals(db.used(id, "concept_edit"), 0);
});

Deno.test("concept: con los 30 del día usados, 429 y no guarda", async () => {
  const db = new FakeSupabase();
  const { id, token } = db.user();
  db.ledger.set(`${id}|concept_edit|day`, 30);
  const target = conceptOf(db, id);
  const before = target.principle;
  const { status, body } = await db.call(concept, token, { concept_id: target.id, principle: "Nuevo." });
  assertEquals(status, 429);
  assertEquals(body.error, "quota_exceeded");
  assertEquals(target.principle, before);
});

Deno.test("concept: los logs no llevan el principio", async () => {
  const db = new FakeSupabase();
  const { id, token } = db.user();
  const { logs } = await captureLogs(() => db.call(concept, token, { concept_id: conceptOf(db, id).id, principle: "Secreto del cuaderno." }));
  assert(!logs.some((l) => l.includes("Secreto")));
});
