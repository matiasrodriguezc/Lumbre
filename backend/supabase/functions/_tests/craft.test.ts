// El oficio (flag craft_levels): craft_progress() cuenta lo que la persona ya hizo para abrir las lecciones. No usa IA
// ni lee texto de la persona: este test cuida la forma de la función (columnas que lee la app, RLS y permisos).

import { assert, assertEquals } from "jsr:@std/assert@1";

const migrations = new URL("../../migrations/", import.meta.url);
let sql = "";
for await (const entry of Deno.readDir(migrations)) {
  if (entry.name.endsWith("_el_oficio.sql")) sql = await Deno.readTextFile(new URL(entry.name, migrations));
}

Deno.test("craft_progress: las columnas que decodifica la app (CraftProgress)", () => {
  assert(sql.includes("create function public.craft_progress()"), "falta la función");
  const columns = sql.match(/returns table \(([\s\S]*?)\)\s*language/)?.[1] ?? "";
  const names = [...columns.matchAll(/(\w+)\s+int/g)].map((m) => m[1]);
  assertEquals(names, ["discoveries", "hooks_opened", "hooks_saved", "hooks_let_go", "planned_ideas", "picks", "principles"]);
});

Deno.test("craft_progress: con la sesión y RLS, solo para usuarios con cuenta o invitados", () => {
  assert(sql.includes("security invoker"), "cuenta con RLS, no salta permisos");
  assert(sql.includes("auth.uid()"), "solo lo propio");
  assert(sql.includes("revoke execute on function public.craft_progress() from public, anon"));
  assert(sql.includes("grant execute on function public.craft_progress() to authenticated"));
  assert(!/raw_text|thesis|note\b/.test(sql), "no lee texto de la persona");
});
