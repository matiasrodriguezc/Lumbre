// POST /weekly-summary con la elección propia (auditoría del 31/12/2026, P7): el resumen guardado devuelve el gancho
// que la persona eligió antes de ver la recomendación, y no lo devuelve si ese gancho ya no está guardado.
//   deno test -A supabase/functions/_tests/weekly-choice.test.ts

import { assertEquals } from "jsr:@std/assert@1";
import { FakeSupabase, loadHandler } from "./fake-supabase.ts";
const weekly = await loadHandler("weekly-summary");

const WEEK_OF = "2026-12-27";

function seed(db: FakeSupabase, chosen: "first" | "second" | null) {
  const { id, token } = db.user();
  db.rpcs.set("weekly_summary_week", () => WEEK_OF);
  const sparks = db.insert("sparks", [
    { user_id: id, title: "Primera", status: "saved" },
    { user_id: id, title: "Segunda", status: "saved" },
  ]);
  const answer = (s: Record<string, unknown>) => ({ id: s.id, insight: "Algo.", idea: "Una idea.", pieces: "Tres piezas.", distinct: "Distinta." });
  db.insert("weekly_summaries", [{
    user_id: id,
    week_of: WEEK_OF,
    spark_ids: sparks.map((s) => s.id),
    recommended_spark_id: sparks[0].id,
    content: { sparks: sparks.map(answer), recommendation: { id: sparks[0].id, reasons: ["Una.", "Dos."] } },
    chosen_spark_id: chosen === "first" ? sparks[0].id : chosen === "second" ? sparks[1].id : null,
    created_at: "2026-12-27T12:00:00Z",
  }]);
  return { id, token, sparks };
}

Deno.test("weekly-summary: devuelve la elección propia guardada", async () => {
  const db = new FakeSupabase();
  const { token, sparks } = seed(db, "second");
  const { status, body } = await db.call(weekly, token, {});
  assertEquals(status, 200);
  assertEquals(body.summary.chosen_spark_id, sparks[1].id);
  assertEquals(body.summary.recommendation.spark_id, sparks[0].id);
});

Deno.test("weekly-summary: sin elección, chosen_spark_id es null", async () => {
  const db = new FakeSupabase();
  const { token } = seed(db, null);
  const { body } = await db.call(weekly, token, {});
  assertEquals(body.summary.chosen_spark_id, null);
});

Deno.test("weekly-summary: si el elegido ya no está guardado, no se devuelve", async () => {
  const db = new FakeSupabase();
  const { token, sparks } = seed(db, "second");
  sparks[1].status = "revealed";
  db.insert("sparks", [{ user_id: sparks[0].user_id, title: "Tercera", status: "saved" }]);
  const { body } = await db.call(weekly, token, {});
  assertEquals(body.summary?.chosen_spark_id ?? null, null);
});
