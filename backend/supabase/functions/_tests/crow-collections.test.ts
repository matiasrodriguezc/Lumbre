// Lo que juntó el cuervo: la migración que siembra los meses tiene 6 hallazgos por mes, en español y en inglés, con
// todos los campos que lee la app y campos variados. El contenido lo escribimos nosotros (sin IA): este test cuida la
// forma, no los hechos.

import { assert, assertEquals } from "jsr:@std/assert@1";
import { FakeSupabase, loadHandler, TODAY } from "./fake-supabase.ts";

const migrations = new URL("../../migrations/", import.meta.url);
let sql = "";
for await (const entry of Deno.readDir(migrations)) {
  if (entry.name.endsWith("_lo_que_junto_el_cuervo.sql")) sql = await Deno.readTextFile(new URL(entry.name, migrations));
}

interface Item {
  title: string;
  thesis: string;
  principle: string;
  field: string;
  source: string | null;
}

const rows = [...sql.matchAll(/\('(\d{4}-\d{2}-01)', '(es|en)', \$items\$([\s\S]*?)\$items\$::jsonb\)/g)].map((m) => ({
  month: m[1],
  locale: m[2],
  items: JSON.parse(m[3]) as Item[],
}));

Deno.test("enero, febrero y marzo de 2027, en español y en inglés", () => {
  assert(sql.includes("create table public.crow_collections"), "falta la tabla");
  assert(sql.includes("grant select on public.crow_collections to authenticated"), "la leen los usuarios");
  assertEquals(rows.map((r) => `${r.month}/${r.locale}`).sort(), [
    "2027-01-01/en", "2027-01-01/es", "2027-02-01/en", "2027-02-01/es", "2027-03-01/en", "2027-03-01/es",
  ]);
});

Deno.test("seis hallazgos por mes, completos, con campos variados y sin repetir", () => {
  const titles = new Set<string>();
  for (const row of rows) {
    assertEquals(row.items.length, 6, `${row.month}/${row.locale}`);
    for (const item of row.items) {
      for (const key of ["title", "thesis", "principle", "field"] as const) {
        assert(item[key]?.trim().length > 0, `${row.month}/${row.locale}: falta ${key}`);
      }
      assert(item.source === null || item.source.trim().length > 0, "source es null o tiene texto");
      assert(item.title.length <= 60, `título corto: ${item.title}`);
      assert(item.thesis.length <= 240, `tesis en una o dos frases: ${item.title}`);
      assert(!/[!¡]/.test(item.thesis + item.principle), `sin exclamaciones: ${item.title}`);
      assert(!titles.has(`${row.locale}:${item.title}`), `repetido: ${item.title}`);
      titles.add(`${row.locale}:${item.title}`);
    }
    assert(new Set(row.items.map((i) => i.field)).size >= 5, `${row.month}/${row.locale}: campos variados`);
  }
});

Deno.test("cada mes dice lo mismo en los dos idiomas", () => {
  for (const es of rows.filter((r) => r.locale === "es")) {
    const en = rows.find((r) => r.locale === "en" && r.month === es.month)!;
    // Los mismos seis, en el mismo orden: con fuente o sin fuente en el mismo lugar.
    assertEquals(en.items.map((i) => i.source === null), es.items.map((i) => i.source === null));
    assertEquals(new Set(en.items.map((i) => i.field)).size, new Set(es.items.map((i) => i.field)).size);
  }
});

// Cada colección es un drop: durante su mes se guarda; después queda para leer. POST /capture con `crow_find` lo hace
// cumplir en el servidor, con el mes de la persona (en la base falsa, hoy es 31/12/2026).
const capture = await loadHandler("capture");
const thisMonth = `${TODAY.slice(0, 7)}-01`;

function seed(db: FakeSupabase) {
  const items = rows.find((r) => r.month === "2027-01-01" && r.locale === "es")!.items;
  db.insert("crow_collections", [
    { month: thisMonth, locale: "es", items },
    { month: "2026-11-01", locale: "es", items },
  ]);
  return items;
}

Deno.test("capture: un hallazgo del mes se guarda tal como está en la colección, sin destilar", async () => {
  const db = new FakeSupabase();
  const items = seed(db);
  const { id, token } = db.user({ concepts: 0 });
  const { status, body } = await db.call(capture, token, {
    thesis: "lo que mande la app no cuenta", category: "Otra", source_type: "text", distill: true,
    crow_find: { month: thisMonth, locale: "es", index: 2 },
  });
  assertEquals(status, 200);
  assertEquals(body.distillation, "none");
  assertEquals(db.used(id, "distill"), 0);
  const saved = db.table("concepts").filter((c) => c.user_id === id);
  assertEquals(saved.length, 1);
  assertEquals(saved[0].title, items[2].title);
  assertEquals(saved[0].thesis, items[2].thesis);
  assertEquals(saved[0].principle, items[2].principle);
  assertEquals(db.table("categories").find((c) => c.id === saved[0].category_id)?.name, items[2].field);
});

Deno.test("capture: de una colección pasada no se guarda (crow_collection_closed) y no gasta la captura", async () => {
  const db = new FakeSupabase();
  seed(db);
  const { id, token } = db.user({ concepts: 0 });
  const past = await db.call(capture, token, {
    thesis: "x", category: "Arte", source_type: "text", crow_find: { month: "2026-11-01", locale: "es", index: 0 },
  });
  assertEquals(past.status, 409);
  assertEquals(past.body.error, "crow_collection_closed");
  // Tampoco una que todavía no empezó.
  const future = await db.call(capture, token, {
    thesis: "x", category: "Arte", source_type: "text", crow_find: { month: "2027-01-01", locale: "es", index: 0 },
  });
  assertEquals(future.status, 409);
  assertEquals(db.table("concepts").filter((c) => c.user_id === id).length, 0);
  assertEquals(db.used(id, "capture"), 0);
});

Deno.test("capture: crow_find mal armado o que no existe", async () => {
  const db = new FakeSupabase();
  seed(db);
  const { token } = db.user({ concepts: 0 });
  const bad = await db.call(capture, token, {
    thesis: "x", category: "Arte", source_type: "text", crow_find: { month: thisMonth, locale: "es", index: 9 },
  });
  assertEquals(bad.status, 400);
  const link = await db.call(capture, token, {
    thesis: "x", category: "Arte", source_type: "link", source_url: "https://example.com",
    crow_find: { month: thisMonth, locale: "es", index: 0 },
  });
  assertEquals(link.status, 400);
  const missing = await db.call(capture, token, {
    thesis: "x", category: "Arte", source_type: "text", crow_find: { month: thisMonth, locale: "en", index: 0 },
  });
  assertEquals(missing.status, 404);
});
