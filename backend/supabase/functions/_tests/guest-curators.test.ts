// Curadores invitados: algunos meses de Lo que juntó el cuervo los elige alguien de afuera. La migración suma el nombre
// y una línea (los dos o ninguno) y no le pone curador a ningún mes: enero a marzo de 2027 los eligió el cuervo.

import { assert } from "jsr:@std/assert@1";

const migrations = new URL("../../migrations/", import.meta.url);
let sql = "";
for await (const entry of Deno.readDir(migrations)) {
  if (entry.name.endsWith("_curadores_invitados.sql")) sql = await Deno.readTextFile(new URL(entry.name, migrations));
}

Deno.test("curadores: columnas opcionales, los dos juntos o ninguno, una sola línea", () => {
  assert(sql, "falta la migración");
  assert(/add column curator_name text check \(curator_name is null or/.test(sql));
  assert(/add column curator_note text check \(curator_note is null or/.test(sql));
  assert(sql.includes("(curator_name is null) = (curator_note is null)"), "nombre y nota van juntos");
  assert(sql.includes("position(E'\\n' in curator_note) = 0"), "la nota es una sola línea");
  assert(!/not null/.test(sql.replace(/is not null|is null/g, "")), "nada obligatorio: sin curador no cambia nada");
});

Deno.test("curadores: no se inventan; enero a marzo de 2027 quedan sin curador", () => {
  assert(!/update\s+public\.crow_collections/i.test(sql), "la migración no le pone curador a ningún mes");
  assert(!/insert\s+into\s+public\.crow_collections/i.test(sql), "ni suma meses con curador");
});
