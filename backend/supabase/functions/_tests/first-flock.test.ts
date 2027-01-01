// Primera bandada: la fila guarda, si la persona quiere, su nombre para los créditos de la app. El nombre se limpia
// (hasta 40 caracteres, sin links), nunca va a los logs ni a analytics, y se puede cambiar o sacar desde la página de la
// fila. La migración marca a los miembros en su perfil con el email verificado y expone solo los nombres.

import { assert, assertEquals } from "jsr:@std/assert@1";
import { captureLogs, FakeSupabase, loadHandler, type Row } from "./fake-supabase.ts";
import { creditsName, readCredits } from "../_web/waitlist.ts";

Deno.test("nombre de créditos: recortado, hasta 40, sin links", () => {
  assertEquals(creditsName("  Ana   Pérez \n"), "Ana Pérez");
  assertEquals(creditsName("x".repeat(60))?.length, 40);
  assertEquals(creditsName(""), null);
  assertEquals(creditsName("   "), null);
  assertEquals(creditsName(42), null);
  assertEquals(creditsName("https://spam.example"), null);
  assertEquals(creditsName("mirá www.algo.test"), null);
  assertEquals(creditsName("compra en tienda.com"), null);
  assertEquals(creditsName("tienda.com/oferta"), null);
  // Un punto en un nombre no es un link.
  assertEquals(creditsName("J. R. Tolkien"), "J. R. Tolkien");
});

Deno.test("créditos: acepta los campos sueltos y el formato de la landing; sin casilla no hay nombre", () => {
  assertEquals(readCredits({ founder_credits: true, credits_name: " Ana " }), { optIn: true, name: "Ana" });
  assertEquals(readCredits({ credits: { opt_in: true, name: "Beto" } }), { optIn: true, name: "Beto" });
  assertEquals(readCredits({ credits: { opt_in: true, name: null } }), { optIn: true, name: null });
  assertEquals(readCredits({ credits_name: "Caro" }), { optIn: false, name: null });
  assertEquals(readCredits({ founder_credits: "true", credits_name: "Dani" }), { optIn: false, name: null });
  assertEquals(readCredits({}), { optIn: false, name: null });
});

// ---------------------------------------------------------------
// POST /waitlist
// ---------------------------------------------------------------
const waitlist = await loadHandler("waitlist");

function setup() {
  const db = new FakeSupabase();
  db.insert("app_config", [{ key: "web_waitlist_enabled", value: true }, { key: "waitlist_referral_boost", value: 10 }]);
  db.rpcs.set("web_rate_hit", () => true);
  const joins: Row[] = [];
  db.rpcs.set("waitlist_join", (args) => {
    joins.push(args);
    return { id: "w1", created: true, referral_code: "abcdefg", position: 1, total: 1, referrals: 0, confirmed: false };
  });
  db.rpcs.set("waitlist_set_credits", (args) => args.p_token_hash !== "0".repeat(64));
  return { db, joins };
}

const TOKEN = "A".repeat(43);

Deno.test("join: con la casilla guarda el nombre limpio y no lo loguea ni lo manda a analytics", async () => {
  const { db, joins } = setup();
  const { result, logs } = await captureLogs(() =>
    db.call(waitlist, null, { action: "join", email: "ana@ejemplo.test", credits: { opt_in: true, name: "  Ana Secreta  " } })
  );
  assertEquals(result.status, 200);
  assertEquals(joins[0].p_founder_credits, true);
  assertEquals(joins[0].p_credits_name, "Ana Secreta");
  assert(!logs.join("\n").includes("Ana Secreta"), "el nombre no va a los logs");
  await db.settle();
  assert(!JSON.stringify(db.events).includes("Ana Secreta"), "el nombre no va a analytics");
});

Deno.test("join: sin la casilla la llamada queda como antes (anda con la base sin migrar)", async () => {
  const { db, joins } = setup();
  const { status } = await db.call(waitlist, null, { action: "join", email: "beto@ejemplo.test", credits_name: "Beto" });
  assertEquals(status, 200);
  assertEquals("p_founder_credits" in joins[0], false);
  assertEquals("p_credits_name" in joins[0], false);
});

Deno.test("credits: desde la página de la fila se cambia el nombre o se saca", async () => {
  const { db } = setup();
  const saved = await db.call(waitlist, null, { action: "credits", token: TOKEN, founder_credits: true, credits_name: "Caro" });
  assertEquals(saved.status, 200);
  assertEquals(saved.body.status, "saved");
  const call = db.rpcCalls.find((c) => c.fn === "waitlist_set_credits")!;
  assertEquals(call.args.p_founder_credits, true);
  assertEquals(call.args.p_credits_name, "Caro");
  assertEquals(call.args.p_token_hash.length, 64);

  const out = await db.call(waitlist, null, { action: "credits", token: TOKEN, founder_credits: false, credits_name: "Caro" });
  assertEquals(out.status, 200);
  const last = db.rpcCalls.filter((c) => c.fn === "waitlist_set_credits").at(-1)!;
  assertEquals(last.args.p_founder_credits, false);
  assertEquals(last.args.p_credits_name, null);

  const bad = await db.call(waitlist, null, { action: "credits", token: "corto", founder_credits: true });
  assertEquals(bad.status, 400);
});

// ---------------------------------------------------------------
// La migración
// ---------------------------------------------------------------
const migrations = new URL("../../migrations/", import.meta.url);
let sql = "";
for await (const entry of Deno.readDir(migrations)) {
  if (entry.name.endsWith("_primera_bandada.sql")) sql = await Deno.readTextFile(new URL(entry.name, migrations));
}

Deno.test("migración: miembros por email verificado, columna que el usuario no escribe y créditos solo con nombres", () => {
  assert(sql.includes("add column founder_credits boolean not null default false"));
  assert(sql.includes("char_length(credits_name) between 1 and 40"));
  assert(sql.includes("add column founding_member boolean not null default false"));
  assert(!/grant update \([^)]*founding_member/.test(sql), "el usuario no puede marcarse solo");
  // El reclamo exige email verificado, cuenta no anónima y fila confirmada.
  assert(sql.includes("u.email_confirmed_at is not null"));
  assert(sql.includes("not coalesce(u.is_anonymous, false)"));
  assert(sql.includes("w.confirmed_at is not null"));
  assert(sql.includes("grant execute on function public.claim_founding_member() to authenticated"));
  // La vista: security_invoker, solo nombre y orden; la fila sigue cerrada.
  const view = sql.match(/create view public\.founding_credits[\s\S]*?;/)?.[0] ?? "";
  assert(view.includes("security_invoker = true"));
  assert(!/email|seq|\bid\b/.test(view.replace("security_invoker", "")), "la vista no expone emails ni ids");
  assert(sql.includes("grant select on public.founding_credits to authenticated"));
  assert(!/grant [^;]* on public\.waitlist to/.test(sql), "la fila no se abre a nadie");
  // La firma vieja se borra: una sobrecarga haría ambiguas las llamadas.
  assert(sql.includes("drop function public.waitlist_join(text, text, text, text, text, text, text, text, text);"));
});
