// POST /capture con una base falsa (auditoría O6): cuándo se cobra y cuándo se devuelve la destilación, el
// consentimiento y que los logs no lleven lo que escribió la persona.
//   deno test -A supabase/functions/_tests/capture.test.ts

import { assert, assertEquals } from "jsr:@std/assert@1";
import { captureLogs, DbRaise, FakeSupabase, loadHandler } from "./fake-supabase.ts";

const capture = await loadHandler("capture");

// Una nota de 40 palabras: alcanza para destilar (30 o más) y el proveedor local la destila con confianza media.
const SECRET = "Mi abuela guardaba las semillas del tomate en sobres de papel madera";
const LONG = `${SECRET}. ${"Cada sobre tenía la fecha y el nombre de la huerta donde había crecido la planta, y así sabía cuál sembrar primero. ".repeat(2)}`;

const body = (extra: Record<string, unknown> = {}) => ({ thesis: LONG.trim(), category: "Huerta", source_type: "text", distill: true, ...extra });

Deno.test("capture: destila una nota larga, cobra la destilación y guarda", async () => {
  const db = new FakeSupabase();
  const { id, token } = db.user({ concepts: 0 });
  const { status, body: res } = await db.call(capture, token, body());
  assertEquals(status, 200);
  assertEquals(res.distillation, "medium");
  assertEquals(db.used(id, "distill"), 1);
  assertEquals(db.used(id, "capture"), 1);
  assert(res.concepts.length >= 1);
});

Deno.test("capture: si la IA falla, devuelve la destilación y guarda con la idea de la persona, sin contenido en los logs", async () => {
  const db = new FakeSupabase();
  const { id, token } = db.user({ concepts: 0 });
  db.aiDown = true;
  const { result, logs } = await captureLogs(() => db.call(capture, token, body()));
  assertEquals(result.status, 200);
  assertEquals(result.body.distillation, "unavailable");
  assertEquals(db.used(id, "distill"), 0, "devuelta");
  assertEquals(db.table("concepts").filter((c) => c.user_id === id).length, 1);
  assert(logs.length > 0, "hubo logs (el aviso de la falla)");
  for (const line of logs) {
    assert(!line.includes("abuela") && !line.includes("semillas"), `un log lleva texto de la nota: ${line.slice(0, 120)}`);
  }
  await db.settle();
  for (const e of db.events) assert(!JSON.stringify(e).includes("abuela"), "un evento lleva texto de la nota");
});

Deno.test("capture: sin consentimiento para la IA no destila ni cobra", async () => {
  const db = new FakeSupabase();
  const { id, token } = db.user({ concepts: 0, consent: false });
  const { status, body: res } = await db.call(capture, token, body());
  assertEquals(status, 200);
  assertEquals(res.distillation, "consent_required");
  assertEquals(db.used(id, "distill"), 0);
  assertEquals(db.table("llm_calls").filter((c) => c.feature === "distill").length, 0, "no salió nada hacia el modelo");
});

Deno.test("capture: sin destilaciones en el mes guarda con la idea y avisa quota_exceeded", async () => {
  const db = new FakeSupabase();
  const { id, token } = db.user({ concepts: 0 });
  db.ledger.set(`${id}|distill|month`, 5);
  const { status, body: res } = await db.call(capture, token, body());
  assertEquals(status, 200);
  assertEquals(res.distillation, "quota_exceeded");
  assertEquals(db.used(id, "distill"), 5);
  await db.settle();
  assert(db.events.some((e) => e.event === "quota_reached" && e.properties.kind === "distill"));
});

Deno.test("capture: si no se pudo guardar nada después de destilar, la destilación se devuelve", async () => {
  const db = new FakeSupabase();
  const { id, token } = db.user({ concepts: 0 });
  db.rpcs.set("capture_concept", () => {
    throw new DbRaise("quota_exceeded");
  });
  const { status, body: res } = await db.call(capture, token, body());
  assertEquals(status, 429);
  assertEquals(res.error, "quota_exceeded");
  assertEquals(db.used(id, "distill"), 0);
});

Deno.test("capture: sin idea y sin nada para destilar, invalid_thesis o needs_thesis", async () => {
  const db = new FakeSupabase();
  const { token } = db.user({ concepts: 0 });
  assertEquals((await db.call(capture, token, { category: "Huerta", source_type: "text" })).body.error, "invalid_thesis");
  assertEquals((await db.call(capture, token, { category: "Huerta", source_type: "text", distill: true })).body.error, "needs_thesis");
  assertEquals((await db.call(capture, token, { thesis: "x", category: "", source_type: "text" })).body.error, "invalid_category");
});

Deno.test("capture: un adjunto fuera de la carpeta de la persona es invalid_source", async () => {
  const db = new FakeSupabase();
  const { token } = db.user({ concepts: 0 });
  const other = crypto.randomUUID();
  const { status, body: res } = await db.call(capture, token, {
    thesis: "Idea", category: "Huerta", source_type: "image", attachment: { path: `${other}/foto.jpg`, mime_type: "image/jpeg" },
  });
  assertEquals(status, 400);
  assertEquals(res.error, "invalid_source");
});
