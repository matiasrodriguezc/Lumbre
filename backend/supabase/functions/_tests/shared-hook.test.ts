// POST /shared-hook con una base falsa: Hacé gancho con alguien. Crear el link, verlo, aceptarlo, el vencimiento, la
// persona equivocada, dos aceptaciones a la vez, la devolución del cupo si la IA falla, la lista de cada uno y el
// reporte. Y lo que nunca viaja: notas, tesis ni ids de la otra persona.
//   deno test -A supabase/functions/_tests/shared-hook.test.ts

import { assert, assertEquals, assertFalse } from "jsr:@std/assert@1";
import { captureLogs, FakeSupabase, loadHandler } from "./fake-supabase.ts";

const fn = await loadHandler("shared-hook");
// Después de loadHandler: el módulo ya está cargado con Deno.serve reemplazado.
const { cleanName, newToken, TOKEN } = await import("../shared-hook/index.ts");

function firstConcept(db: FakeSupabase, userId: string) {
  return db.table("concepts").find((c) => c.user_id === userId)!;
}

async function invite(db: FakeSupabase, name: string | null = "Ana") {
  const inviter = db.user();
  const concept = firstConcept(db, inviter.id);
  const res = await db.call(fn, inviter.token, { action: "create", concept_id: concept.id, name });
  assertEquals(res.status, 200);
  return { inviter, concept, invite: res.body.invite as { id: string; token: string; expires_at: string } };
}

Deno.test("shared-hook create: un link de 7 días con el título y el principio, y descuenta shared_hook_invite", async () => {
  const db = new FakeSupabase();
  const { inviter, concept, invite: inv } = await invite(db);
  assert(TOKEN.test(inv.token));
  const row = db.table("shared_hooks")[0];
  assertEquals(row.inviter_title, concept.title);
  assertEquals(row.inviter_principle, concept.principle);
  assertEquals(row.inviter_name, "Ana");
  assertEquals(row.status, "pending");
  const days = (Date.parse(row.expires_at) - Date.now()) / 86_400_000;
  assert(days > 6.9 && days <= 7, "vence a los 7 días");
  assertFalse("thesis" in row || "inviter_thesis" in row, "la tesis no se copia");
  assertEquals(db.used(inviter.id, "shared_hook_invite"), 1);
});

Deno.test("shared-hook create: invitado → account_required; hallazgo ajeno → not_found; sin consentimiento → 403", async () => {
  const db = new FakeSupabase();
  const guest = db.user({ anonymous: true });
  const guestRes = await db.call(fn, guest.token, { action: "create", concept_id: firstConcept(db, guest.id).id });
  assertEquals(guestRes.status, 403);
  assertEquals(guestRes.body.error, "account_required");

  const someone = db.user();
  const other = db.user();
  const foreign = await db.call(fn, someone.token, { action: "create", concept_id: firstConcept(db, other.id).id });
  assertEquals(foreign.status, 404);

  const noConsent = db.user({ consent: false });
  const res = await db.call(fn, noConsent.token, { action: "create", concept_id: firstConcept(db, noConsent.id).id });
  assertEquals(res.body.error, "ai_consent_required");
  assertEquals(db.table("shared_hooks").length, 0);
});

Deno.test("shared-hook create: el cupo diario de links (5 en free)", async () => {
  const db = new FakeSupabase();
  const inviter = db.user();
  const concept = firstConcept(db, inviter.id);
  for (let i = 0; i < 5; i++) assertEquals((await db.call(fn, inviter.token, { action: "create", concept_id: concept.id })).status, 200);
  const sixth = await db.call(fn, inviter.token, { action: "create", concept_id: concept.id });
  assertEquals(sixth.status, 429);
  assertEquals(sixth.body.error, "quota_exceeded");
});

Deno.test("shared-hook preview: solo el título y el nombre, también para un invitado", async () => {
  const db = new FakeSupabase();
  const { inviter, concept, invite: inv } = await invite(db);
  const guest = db.user({ anonymous: true });
  const res = await db.call(fn, guest.token, { action: "preview", token: inv.token });
  assertEquals(res.status, 200);
  assertEquals(res.body.preview.title, concept.title);
  assertEquals(res.body.preview.name, "Ana");
  assertEquals(res.body.preview.state, "open");
  const text = JSON.stringify(res.body);
  assertFalse(text.includes(concept.principle), "el principio se ve recién en el gancho");
  assertFalse(text.includes(inviter.id), "nada de ids de la otra persona");
  assertFalse(text.includes(concept.id));
  assertEquals((await db.call(fn, inviter.token, { action: "preview", token: inv.token })).body.preview.state, "own");
  assertEquals((await db.call(fn, guest.token, { action: "preview", token: "x".repeat(22) })).status, 404);
});

Deno.test("shared-hook accept: sale el gancho por writeSpark, se cobra a quien lo completa y lo ven los dos", async () => {
  const db = new FakeSupabase();
  const { inviter, concept, invite: inv } = await invite(db);
  const friend = db.user();
  const mine = firstConcept(db, friend.id);
  const res = await db.call(fn, friend.token, { action: "accept", token: inv.token, concept_id: mine.id, name: "  Leo  " });
  assertEquals(res.status, 200);
  const hook = res.body.hook;
  assertEquals(hook.status, "ready");
  assertEquals(hook.role, "invitee");
  assert(hook.title && hook.body);
  assertEquals(hook.mine, { title: mine.title, principle: mine.principle, name: "Leo" });
  assertEquals(hook.theirs, { title: concept.title, principle: concept.principle, name: "Ana" });
  assertEquals(hook.token, null);
  assertEquals(db.used(friend.id, "shared_hook"), 1, "paga quien lo completa");
  assertEquals(db.used(inviter.id, "shared_hook"), 0);

  const list = await db.call(fn, inviter.token, { action: "list" });
  assertEquals(list.body.hooks.length, 1);
  assertEquals(list.body.hooks[0].role, "inviter");
  assertEquals(list.body.hooks[0].theirs.name, "Leo");
  assertEquals(list.body.hooks[0].title, hook.title);

  // Lo que vio cada uno: ni tesis, ni notas, ni ids de hallazgos o personas.
  const text = JSON.stringify([res.body, list.body]);
  for (const secret of [concept.thesis, mine.thesis, concept.id, mine.id, inviter.id, friend.id]) assertFalse(text.includes(secret));

  // Volver a abrir el link: ya está hecho.
  const again = await db.call(fn, friend.token, { action: "preview", token: inv.token });
  assertEquals(again.body.preview.state, "joined");
  assertEquals(again.body.preview.hook_id, hook.id);
  assertEquals((await db.call(fn, db.user().token, { action: "preview", token: inv.token })).body.preview.state, "taken");
  await db.settle();
  const event = db.events.find((e) => e.event === "shared_hook_made");
  assert(event);
  assertFalse(JSON.stringify(db.events).includes(concept.title), "los eventos no llevan títulos");
});

Deno.test("shared-hook accept: vencido → 410 y no cobra", async () => {
  const db = new FakeSupabase();
  const { inviter, invite: inv } = await invite(db);
  db.table("shared_hooks")[0].expires_at = new Date(Date.now() - 1000).toISOString();
  const friend = db.user();
  const res = await db.call(fn, friend.token, { action: "accept", token: inv.token, concept_id: firstConcept(db, friend.id).id });
  assertEquals(res.status, 410);
  assertEquals(res.body.error, "shared_hook_expired");
  assertEquals(db.used(friend.id, "shared_hook"), 0);
  assertEquals((await db.call(fn, friend.token, { action: "preview", token: inv.token })).body.preview.state, "expired");
  const list = await db.call(fn, inviter.token, { action: "list" });
  assertEquals(list.body.hooks.length, 0, "los vencidos sin respuesta no vuelven a la lista");
});

Deno.test("shared-hook accept: la persona equivocada (el que invitó, un hallazgo ajeno, otro después del primero)", async () => {
  const db = new FakeSupabase();
  const { inviter, concept, invite: inv } = await invite(db);
  const own = await db.call(fn, inviter.token, { action: "accept", token: inv.token, concept_id: concept.id });
  assertEquals(own.status, 409);
  assertEquals(own.body.error, "shared_hook_own");

  const friend = db.user();
  const stranger = db.user();
  const foreign = await db.call(fn, friend.token, { action: "accept", token: inv.token, concept_id: firstConcept(db, stranger.id).id });
  assertEquals(foreign.status, 404, "solo con un hallazgo propio");

  assertEquals((await db.call(fn, friend.token, { action: "accept", token: inv.token, concept_id: firstConcept(db, friend.id).id })).status, 200);
  const late = await db.call(fn, stranger.token, { action: "accept", token: inv.token, concept_id: firstConcept(db, stranger.id).id });
  assertEquals(late.status, 409);
  assertEquals(late.body.error, "shared_hook_taken");
  assertEquals(db.used(stranger.id, "shared_hook"), 0);
  // Quien no participa no lo ve en su lista ni lo puede reportar.
  assertEquals((await db.call(fn, stranger.token, { action: "list" })).body.hooks.length, 0);
  const hookId = db.table("shared_hooks")[0].id;
  assertEquals((await db.call(fn, stranger.token, { action: "report", id: hookId, reason: "offensive" })).status, 404);
});

Deno.test("shared-hook accept: dos aceptaciones a la vez → una sola, y a la otra se le devuelve el cupo", async () => {
  const db = new FakeSupabase();
  const { invite: inv } = await invite(db);
  const a = db.user();
  const b = db.user();
  db.rpcDelayMs = 5;
  const results = await Promise.all([
    db.call(fn, a.token, { action: "accept", token: inv.token, concept_id: firstConcept(db, a.id).id }),
    db.call(fn, b.token, { action: "accept", token: inv.token, concept_id: firstConcept(db, b.id).id }),
  ]);
  assertEquals(results.map((r) => r.status).sort(), [200, 409]);
  assertEquals(db.used(a.id, "shared_hook") + db.used(b.id, "shared_hook"), 1, "paga solo quien lo hizo");
  assertEquals(db.table("shared_hooks")[0].status, "ready");
  assertEquals(db.rpcCalls.filter((c) => c.fn === "claim_shared_hook").length, 2, "los dos pasaron por la toma atómica");
});

Deno.test("shared-hook accept: si la IA falla, devuelve el cupo y el link queda libre", async () => {
  const db = new FakeSupabase();
  const { invite: inv } = await invite(db);
  const friend = db.user();
  const concept = firstConcept(db, friend.id);
  db.aiDown = true;
  const { result: res, logs } = await captureLogs(() => db.call(fn, friend.token, { action: "accept", token: inv.token, concept_id: concept.id }));
  assertEquals(res.status, 503);
  assertEquals(res.body.error, "ai_unavailable");
  assertEquals(db.used(friend.id, "shared_hook"), 0, "se devolvió");
  const row = db.table("shared_hooks")[0];
  assertEquals(row.status, "pending");
  assertEquals(row.invitee_id, null);
  assertEquals(row.invitee_title, null);
  assertFalse(logs.join("\n").includes(concept.title), "los logs no llevan títulos");
  db.aiDown = false;
  assertEquals((await db.call(fn, friend.token, { action: "accept", token: inv.token, concept_id: concept.id })).status, 200);
});

Deno.test("shared-hook accept: invitado → account_required, sin cobrar", async () => {
  const db = new FakeSupabase();
  const { invite: inv } = await invite(db);
  const guest = db.user({ anonymous: true });
  const res = await db.call(fn, guest.token, { action: "accept", token: inv.token, concept_id: firstConcept(db, guest.id).id });
  assertEquals(res.status, 403);
  assertEquals(res.body.error, "account_required");
  assertEquals(db.table("shared_hooks")[0].status, "pending");
});

Deno.test("shared-hook accept: el cupo de ganchos con alguien (3 por semana en free)", async () => {
  const db = new FakeSupabase();
  const friend = db.user();
  const concept = firstConcept(db, friend.id);
  for (let i = 0; i < 3; i++) {
    const { invite: inv } = await invite(db);
    assertEquals((await db.call(fn, friend.token, { action: "accept", token: inv.token, concept_id: concept.id })).status, 200);
  }
  const { invite: inv } = await invite(db);
  const fourth = await db.call(fn, friend.token, { action: "accept", token: inv.token, concept_id: concept.id });
  assertEquals(fourth.status, 429);
  assertEquals(db.table("shared_hooks").find((h) => h.token === inv.token)!.status, "pending", "el link sigue libre");
});

Deno.test("shared-hook list: quien invitó ve el link mientras espera; report deja el reporte", async () => {
  const db = new FakeSupabase();
  const { inviter, invite: inv } = await invite(db, null);
  const waiting = (await db.call(fn, inviter.token, { action: "list" })).body.hooks;
  assertEquals(waiting.length, 1);
  assertEquals(waiting[0].status, "waiting");
  assertEquals(waiting[0].token, inv.token);
  assertEquals(waiting[0].theirs, null);
  assertEquals(waiting[0].mine.name, null);

  const friend = db.user();
  await db.call(fn, friend.token, { action: "accept", token: inv.token, concept_id: firstConcept(db, friend.id).id });
  const id = db.table("shared_hooks")[0].id;
  const res = await db.call(fn, inviter.token, { action: "report", id, reason: "wrong", note: "No tiene sentido." });
  assertEquals(res.status, 200);
  const report = db.table("content_reports")[0];
  assertEquals(report.shared_hook_id, id);
  assertEquals(report.user_id, inviter.id);
  assertEquals((await db.call(fn, inviter.token, { action: "report", id, reason: "rude" })).status, 400);
});

Deno.test("shared-hook: nombre limpio y token base64url", () => {
  assertEquals(cleanName("  Ana   María "), "Ana María");
  assertEquals(cleanName(""), null);
  assertEquals(cleanName(42), null);
  assertEquals(cleanName("<b>Leo</b>"), "b Leo /b");
  assertEquals(cleanName("x".repeat(40))!.length, 24);
  const token = newToken();
  assert(TOKEN.test(token));
  assertEquals(token.length, 22);
});

Deno.test("shared-hook: la migración deja la tabla solo para los participantes y la toma atómica al service role", async () => {
  const sql = await Deno.readTextFile(new URL("../../migrations/20261231190000_gancho_con_alguien.sql", import.meta.url));
  assert(sql.includes("enable row level security"));
  assert(/using\s*\(\s*\(select auth\.uid\(\)\) in \(inviter_id, invitee_id\)|inviter_id = \(select auth\.uid\(\)\)/.test(sql), "select solo para participantes");
  assert(sql.includes("for update"), "claim bloquea la fila");
  assert(sql.includes("grant execute on function public.claim_shared_hook(text, uuid, uuid, text, text, text) to service_role"));
  assert(sql.includes("interval '7 days'"));
  assert(sql.includes("'shared_hook_invite'") && sql.includes("'shared_hook'"));
});
