// Lo que juntó el cuervo: la migración que siembra los meses tiene 6 hallazgos por mes, en español y en inglés, con
// todos los campos que lee la app y campos variados. El contenido lo escribimos nosotros (sin IA): este test cuida la
// forma, no los hechos.

import { assert, assertEquals } from "jsr:@std/assert@1";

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
