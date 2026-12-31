// Push del gancho (auditoría G4 y G5): textos que rotan con la voz del cuervo y la categoría como pista, "volver sin
// culpa" una vez por semana después de 5 avisos sin abrir, y la semana liviana sin IA. Con una base falsa y un APNs
// falso; los textos nunca van al log.
//   deno test -A supabase/functions/_tests/send-pushes.test.ts

import { assert, assertEquals, assertFalse, assertMatch } from "jsr:@std/assert@1";
import { allCopies, categoryHint, comebackCopy, dailyCopy, DAILY_FIXED, nudgeCopy, unopenedStreak } from "../_shared/push-copy.ts";
import { captureLogs, FakeSupabase, loadHandler, type Row, TODAY } from "./fake-supabase.ts";

// Una clave de APNs de prueba (Apple firma con ES256): así se arma el pedido entero y se lee lo que saldría.
const keys = await crypto.subtle.generateKey({ name: "ECDSA", namedCurve: "P-256" }, true, ["sign", "verify"]);
const pkcs8 = new Uint8Array(await crypto.subtle.exportKey("pkcs8", keys.privateKey));
Deno.env.set("APNS_PRIVATE_KEY", `-----BEGIN PRIVATE KEY-----\n${btoa(String.fromCharCode(...pkcs8))}\n-----END PRIVATE KEY-----`);
Deno.env.set("APNS_KEY_ID", "KEY123");
Deno.env.set("APNS_TEAM_ID", "TEAM123");
Deno.env.set("APNS_BUNDLE_ID", "app.lumbre.ios");

const sendPushes = await loadHandler("send-pushes");
const SERVICE = "service-key";

/** Un usuario con token de push y su diario de hoy pendiente; `recent` son los estados de sus avisos anteriores. */
function dueUser(db: FakeSupabase, opts: { recent?: string[]; category?: string | null; locale?: string } = {}) {
  const { id } = db.user({ concepts: 0, locale: opts.locale });
  const [spark] = db.insert("sparks", [{ user_id: id, mode: "daily", status: "pending", scheduled_for: TODAY, notified_at: null }]);
  db.insert("push_tokens", [{ token: `device-${id}`, user_id: id, platform: "ios", sandbox: true }]);
  const due: Row = {
    spark_id: spark.id, user_id: id, spark_hour: "08:00:00", locale: opts.locale ?? "es",
    category_name: opts.category ?? null, recent_statuses: opts.recent ?? [],
  };
  return { id, spark, due };
}

function setup() {
  const db = new FakeSupabase();
  const due: Row[] = [];
  const nudges: Row[] = [];
  db.rpcs.set("due_spark_pushes", () => due);
  db.rpcs.set("due_weekly_summary_pushes", () => []);
  db.rpcs.set("due_followup_pushes", () => []);
  db.rpcs.set("due_weekly_nudge_pushes", () => nudges);
  // claim_comeback_push(): un solo update condicional sobre profiles.comeback_push_at.
  db.rpcs.set("claim_comeback_push", ({ p_user, p_days }) => {
    const profile = db.table("profiles").find((p) => p.id === p_user)!;
    const last = profile.comeback_push_at ? Date.parse(profile.comeback_push_at) : 0;
    if (last && Date.now() - last < p_days * 86_400_000) return false;
    profile.comeback_push_at = new Date().toISOString();
    return true;
  });
  return { db, due, nudges };
}

const alertOf = (db: FakeSupabase, device: string) => db.apns.find((p) => p.device === device)?.body;

// ---------------------------------------------------------------
// Textos
// ---------------------------------------------------------------
Deno.test("push: los textos van en voz calma, sin exclamaciones ni emojis, y entran en una alerta", () => {
  const copies = allCopies();
  assert(copies.length >= 20);
  for (const c of copies) {
    assertFalse(/[!¡]/.test(c.title + c.body), `${c.locale} ${c.id}: sin exclamaciones`);
    assertFalse(/\p{Extended_Pictographic}/u.test(c.title + c.body), `${c.locale} ${c.id}: sin emojis`);
    assert(c.title.length <= 40 && c.body.length <= 180, `${c.locale} ${c.id}: entra en la alerta`);
  }
  // Voseo y vocabulario de la marca.
  const es = copies.filter((c) => c.locale === "es").map((c) => c.body).join(" ");
  assertFalse(/\b(tú|tienes|abre|mira)\b/i.test(es), "en español, voseo");
  assertFalse(/neurona|chispa|bóveda/i.test(es), "vocabulario de la interfaz: hallazgo y gancho");
  // Del cuervo, solo lo que tiene fuente.
  const crow = copies.filter((c) => /cuervo|crow/i.test(c.body)).map((c) => c.body).join(" ");
  assert(/nudo|knot|pandano|pandanus|pata|foot/i.test(crow));
  assertFalse(/brill|shiny|espejo|mirror|fuego|fire|enseña|teach/i.test(crow), "nada de la lista No decimos");
});

Deno.test("push: el texto diario rota por gancho, es estable y usa la categoría como pista", () => {
  const ids = Array.from({ length: 40 }, (_, i) => `00000000-0000-4000-8000-${String(i).padStart(12, "0")}`);
  const variants = new Set(ids.map((id) => dailyCopy("es", id, null).id));
  assert(variants.size >= 3, "rota entre varios textos");
  assertEquals(dailyCopy("es", ids[0], null), dailyCopy("es", ids[0], null));
  const withCategory = dailyCopy("es", ids[1], "Cocina");
  assertMatch(withCategory.id, /^daily\.c/);
  assert(withCategory.body.includes("«Cocina»"));
  assert(dailyCopy("en", ids[1], "Cooking").body.includes("“Cooking”"));
  assertEquals(categoryHint("  «Diseño»  "), "Diseño");
  assertEquals(categoryHint(""), null);
  assert(categoryHint("x".repeat(80))!.length <= 30);
});

Deno.test("push: la racha de avisos sin abrir se corta con el primero abierto", () => {
  assertEquals(unopenedStreak([]), 0);
  assertEquals(unopenedStreak(["pending", "pending", "pending", "pending", "pending"]), 5);
  assertEquals(unopenedStreak(["pending", "revealed", "pending", "pending", "pending"]), 1);
  assertEquals(unopenedStreak(["saved", "pending"]), 0);
  assertEquals(nudgeCopy("es", 1).body, "Esta semana tus hallazgos hicieron un gancho. Sigue ahí, sin apuro.");
  assert(nudgeCopy("en", 3).body.includes("3 hooks"));
  assert(comebackCopy("es", "x").title.length > 0);
});

// ---------------------------------------------------------------
// La función
// ---------------------------------------------------------------
Deno.test("send-pushes: sin la clave de servicio, 401", async () => {
  const { db } = setup();
  assertEquals((await db.call(sendPushes, "otra-clave")).status, 401);
});

Deno.test("send-pushes G4: la diaria rota, lleva la categoría y nada de eso va al log", async () => {
  const { db, due } = setup();
  const a = dueUser(db, { category: "Jardinería secreta" });
  const b = dueUser(db, { locale: "en" });
  due.push(a.due, b.due);
  const { result, logs } = await captureLogs(() => db.call(sendPushes, SERVICE));
  assertEquals(result.status, 200);
  assertEquals(result.body.sent, 2);
  const alertA = alertOf(db, `device-${a.id}`)!;
  assertEquals(alertA.type, "daily_spark");
  assertEquals(alertA.spark_id, a.spark.id);
  assertEquals(alertA.aps.alert, (({ title, body }) => ({ title, body }))(dailyCopy("es", a.spark.id, "Jardinería secreta")));
  assert(alertA.aps.alert.body.includes("Jardinería secreta"));
  assertEquals(alertOf(db, `device-${b.id}`)!.aps.alert.title, dailyCopy("en", b.spark.id, null).title);
  assert(db.table("sparks").every((s) => s.notified_at), "quedan marcados");
  for (const line of logs) assertFalse(line.includes("Jardinería"), `el log lleva la categoría: ${line}`);
  await db.settle();
  const sent = db.events.filter((e) => e.event === "spark_notification_sent");
  assertEquals(sent.length, 2);
  assert(sent.every((e) => typeof e.properties.copy === "string" && !String(e.properties.copy).includes(" ")));
});

Deno.test("send-pushes G4: después de 5 avisos sin abrir, una sola push de volver sin culpa por semana", async () => {
  const { db, due } = setup();
  const quiet = ["pending", "pending", "pending", "pending", "pending"];
  const first = dueUser(db, { recent: quiet });
  due.push(first.due);
  let res = await db.call(sendPushes, SERVICE);
  assertEquals(res.body.sent, 1);
  const alert = alertOf(db, `device-${first.id}`)!;
  assertEquals(alert.type, "comeback");
  assertEquals(alert.aps.alert.title, comebackCopy("es", first.spark.id).title);
  assert(db.table("profiles").find((p) => p.id === first.id)!.comeback_push_at);

  // Al día siguiente sigue sin abrir: no se avisa, pero el diario queda marcado.
  due.length = 0;
  const [next] = db.insert("sparks", [{ user_id: first.id, mode: "daily", status: "pending", scheduled_for: "2027-01-01", notified_at: null }]);
  due.push({ ...first.due, spark_id: next.id });
  res = await db.call(sendPushes, SERVICE);
  assertEquals(res.body.sent, 0);
  assertEquals(res.body.quiet, 1);
  assertEquals(db.apns.length, 1);
  assert(db.table("sparks").find((s) => s.id === next.id)!.notified_at);
});

Deno.test("send-pushes G4: si abrió uno de los últimos 5, vuelve el aviso diario", async () => {
  const { db, due } = setup();
  const back = dueUser(db, { recent: ["revealed", "pending", "pending", "pending", "pending"] });
  due.push(back.due);
  await db.call(sendPushes, SERVICE);
  assertEquals(alertOf(db, `device-${back.id}`)!.type, "daily_spark");
});

Deno.test("send-pushes G5: la semana liviana sale una vez, con la cantidad y sin nada de lo guardado", async () => {
  const { db, nudges } = setup();
  const { id } = db.user({ concepts: 0 });
  db.insert("push_tokens", [{ token: `device-${id}`, user_id: id, platform: "ios", sandbox: false }]);
  nudges.push({ user_id: id, week_of: "2027-01-03", locale: "es", waiting: 4 });
  let res = await db.call(sendPushes, SERVICE);
  assertEquals(res.body.nudges_due, 1);
  const alert = alertOf(db, `device-${id}`)!;
  assertEquals(alert.type, "weekly_nudge");
  assertEquals(alert.aps.alert, (({ title, body }) => ({ title, body }))(nudgeCopy("es", 4)));
  assertEquals(alert.spark_id, undefined, "abre Hoy");
  assertEquals(db.table("weekly_summary_notices").length, 1);
  assertEquals(db.table("llm_calls").length, 0, "sin IA");
  // Otra corrida el mismo domingo no la repite.
  res = await db.call(sendPushes, SERVICE);
  assertEquals(db.apns.length, 1);
});

Deno.test("send-pushes G5: si esta corrida ya mandó volver sin culpa, la semana liviana no sale", async () => {
  const { db, due, nudges } = setup();
  const user = dueUser(db, { recent: ["pending", "pending", "pending", "pending", "pending"] });
  due.push(user.due);
  nudges.push({ user_id: user.id, week_of: "2027-01-03", locale: "es", waiting: 6 });
  await db.call(sendPushes, SERVICE);
  assertEquals(db.apns.map((p) => p.body.type), ["comeback"]);
});

// Va al final: deja en la caché de app_config (un minuto) el flag apagado.
Deno.test("send-pushes G4: con push_rotation_enabled en false sale el texto fijo de antes", async () => {
  const { db, due } = setup();
  db.insert("app_config", [{ key: "push_rotation_enabled", value: false }]);
  const user = dueUser(db, { category: "Cocina", recent: ["pending", "pending", "pending", "pending", "pending"] });
  due.push(user.due);
  // El valor de app_config se cachea un minuto: se corre el reloj para leer el nuevo.
  const realNow = Date.now;
  Date.now = () => realNow() + 120_000;
  try {
    await db.call(sendPushes, SERVICE);
  } finally {
    Date.now = realNow;
  }
  const alert = alertOf(db, `device-${user.id}`)!;
  assertEquals(alert.type, "daily_spark", "sin rotación tampoco hay modo semanal");
  assertEquals(alert.aps.alert.body, DAILY_FIXED.es.body);
});
