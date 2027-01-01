// POST /shared-hook — Hacé gancho con alguien (contrato: { action: create | preview | accept | list | report, … }).
//
// - create { concept_id, name? }: un link para pasarle a alguien uno de tus hallazgos. Copia solo su título y su
//   principio (nada más de la Colección ni de la cuenta). Descuenta `shared_hook_invite`; invitado: 403
//   account_required; sin consentimiento para la IA (su hallazgo va al modelo): 403 ai_consent_required. Vence a los 7
//   días. Devuelve { invite: { id, token, expires_at } }.
// - preview { token }: lo que ve quien abre el link antes de aceptar: el título del hallazgo y el nombre, si lo dejó
//   (nunca el principio, las notas ni nada más). state: open, expired, taken, own o joined (ya lo hizo esta persona:
//   trae hook_id). También para invitados, que después tienen que crear la cuenta.
// - accept { token, concept_id, name? }: quien abre el link elige uno de sus hallazgos; el gancho sale por el camino
//   normal (writeSpark, con los dos títulos y principios) y se cobra a quien lo completa (`shared_hook`). Errores:
//   shared_hook_expired (410), shared_hook_taken (409), shared_hook_own (409), quota_exceeded. Si la IA falla, libera
//   el link y devuelve el cupo (503 ai_unavailable).
// - list {}: los ganchos con alguien de la persona, listos y esperando (los vencidos sin respuesta no vuelven).
// - report { id, reason, note? }: reporte del contenido de IA, como los ganchos propios (content_reports).
//
// Los logs nunca llevan títulos, principios, nombres ni notas.

import { requireDeviceIntegrity } from "../_shared/attest/guard.ts";
import { Analytics } from "../_shared/analytics.ts";
import { writeSpark } from "../_shared/ai/tasks.ts";
import type { ConceptBrief } from "../_shared/ai/types.ts";
import { ApiError, describeError, handler, json, readJson } from "../_shared/http.ts";
import { logModeration, moderate } from "../_shared/moderation.ts";
import { sparkPromptVersion } from "../_shared/sparks.ts";
import {
  admin,
  background,
  consumeCredit,
  dbError,
  effectivePlan,
  refundCredit,
  requireAIConsent,
  requireUser,
  rpc,
} from "../_shared/supabase.ts";
import { clip, UUID } from "../_shared/text.ts";

export const TOKEN = /^[A-Za-z0-9_-]{16,64}$/;
const REPORT_REASONS = ["offensive", "dangerous", "wrong", "other"];
const NAME_MAX = 24;
const INVITE_DAYS = 7;

// deno-lint-ignore no-explicit-any
type Row = Record<string, any>;

/** Un token de 16 bytes al azar en base64url (22 caracteres). */
export function newToken(): string {
  const bytes = crypto.getRandomValues(new Uint8Array(16));
  return btoa(String.fromCharCode(...bytes)).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
}

/** El nombre con el que firma: opcional, una línea, hasta 24 caracteres. Vacío → null. */
export function cleanName(value: unknown): string | null {
  if (typeof value !== "string") return null;
  // deno-lint-ignore no-control-regex
  const clean = value.replace(/[\u0000-\u001f\u007f<>]/g, " ").replace(/\s+/g, " ").trim().slice(0, NAME_MAX).trim();
  return clean || null;
}

/** Lo único que viaja de un hallazgo: su título y su principio. */
async function sharedSide(userId: string, conceptId: unknown): Promise<{ id: string; title: string; principle: string | null }> {
  if (typeof conceptId !== "string" || !UUID.test(conceptId)) throw new ApiError("invalid_request");
  const { data, error } = await admin().from("concepts").select("id,title,principle,status")
    .eq("id", conceptId).eq("user_id", userId).maybeSingle();
  if (error) throw dbError(error);
  if (!data || data.status === "draft") throw new ApiError("not_found");
  const title = clip(String(data.title ?? "").trim(), 120);
  const principle = data.principle ? clip(String(data.principle).trim(), 300) : null;
  if (!title) throw new ApiError("invalid_request");
  // Lo va a leer otra persona: lo que la moderación marca no se comparte.
  const check = await moderate(`${title} ${principle ?? ""}`);
  logModeration("shared-hook", "input", check);
  if (check.flagged) throw new ApiError("invalid_request");
  return { id: data.id, title, principle };
}

async function byToken(token: unknown): Promise<Row | null> {
  if (typeof token !== "string" || !TOKEN.test(token)) throw new ApiError("invalid_request");
  const { data, error } = await admin().from("shared_hooks").select("*").eq("token", token).maybeSingle();
  if (error) throw dbError(error);
  return data;
}

const expired = (row: Row) => new Date(row.expires_at).getTime() <= Date.now();

/** Como lo ve cada uno: lo suyo (mine) y lo del otro (theirs). Nada de ids de hallazgos ni de personas. */
export function shape(row: Row, viewer: string): Row {
  const inviter = row.inviter_id === viewer;
  const inviterSide = { title: row.inviter_title, principle: row.inviter_principle ?? null, name: row.inviter_name ?? null };
  const inviteeSide = row.invitee_title
    ? { title: row.invitee_title, principle: row.invitee_principle ?? null, name: row.invitee_name ?? null }
    : null;
  const ready = row.status === "ready";
  return {
    id: row.id,
    role: inviter ? "inviter" : "invitee",
    status: ready ? "ready" : expired(row) ? "expired" : "waiting",
    title: ready ? row.title : null,
    body: ready ? row.body : null,
    mine: inviter ? inviterSide : inviteeSide,
    theirs: inviter ? (ready ? inviteeSide : null) : inviterSide,
    // Solo quien invitó, para volver a mandar el link mientras espera.
    token: inviter && !ready ? row.token : null,
    created_at: row.created_at,
    accepted_at: row.accepted_at ?? null,
    expires_at: row.expires_at,
  };
}

async function create(userId: string, body: Row): Promise<Response> {
  const plan = await effectivePlan(userId);
  if (plan === "guest") throw new ApiError("account_required");
  // El hallazgo va a ir al modelo cuando el otro acepte.
  await requireAIConsent(userId);
  const side = await sharedSide(userId, body.concept_id);
  const analytics = new Analytics();
  try {
    if (!(await consumeCredit(userId, "shared_hook_invite"))) {
      analytics.track("quota_reached", userId, { kind: "shared_hook_invite", plan });
      throw new ApiError("quota_exceeded");
    }
    const { data, error } = await admin().from("shared_hooks").insert({
      token: newToken(),
      inviter_id: userId,
      inviter_concept_id: side.id,
      inviter_title: side.title,
      inviter_principle: side.principle,
      inviter_name: cleanName(body.name),
      status: "pending",
      expires_at: new Date(Date.now() + INVITE_DAYS * 86_400_000).toISOString(),
    }).select("id,token,expires_at").single();
    if (error) {
      await refundCredit(userId, "shared_hook_invite");
      throw dbError(error);
    }
    analytics.track("shared_hook_invited", userId, { plan, with_name: !!cleanName(body.name) });
    return json({ invite: data });
  } finally {
    await background(analytics.flush());
  }
}

async function preview(userId: string, body: Row): Promise<Response> {
  const row = await byToken(body.token);
  if (!row) throw new ApiError("not_found");
  const state = row.inviter_id === userId
    ? "own"
    : row.invitee_id === userId && row.status === "ready"
    ? "joined"
    : row.status === "ready" || (row.status === "generating" && row.invitee_id !== userId)
    ? "taken"
    : expired(row)
    ? "expired"
    : "open";
  return json({
    preview: {
      title: row.inviter_title,
      name: row.inviter_name ?? null,
      expires_at: row.expires_at,
      state,
      hook_id: state === "joined" ? row.id : null,
    },
  });
}

async function accept(req: Request, userId: string, body: Row): Promise<Response> {
  const plan = await effectivePlan(userId);
  if (plan === "guest") throw new ApiError("account_required");
  await requireDeviceIntegrity(req, "shared-hook", userId);
  const row = await byToken(body.token);
  if (!row) throw new ApiError("not_found");
  if (row.inviter_id === userId) throw new ApiError("shared_hook_own");
  if (row.status === "ready") {
    if (row.invitee_id === userId) return json({ hook: shape(row, userId) });
    throw new ApiError("shared_hook_taken");
  }
  if (expired(row) && row.status === "pending") throw new ApiError("shared_hook_expired");
  await requireAIConsent(userId);
  const side = await sharedSide(userId, body.concept_id);
  const name = cleanName(body.name);

  const analytics = new Analytics();
  try {
    if (!(await consumeCredit(userId, "shared_hook"))) {
      analytics.track("quota_reached", userId, { kind: "shared_hook", plan });
      throw new ApiError("quota_exceeded");
    }
    // Una sola persona lo toma: la base bloquea la fila.
    const outcome = await rpc<string>(admin(), "claim_shared_hook", {
      p_token: row.token,
      p_user: userId,
      p_concept: side.id,
      p_title: side.title,
      p_principle: side.principle,
      p_name: name,
    });
    if (outcome !== "claimed") {
      await refundCredit(userId, "shared_hook");
      if (outcome === "expired") throw new ApiError("shared_hook_expired");
      if (outcome === "own") throw new ApiError("shared_hook_own");
      if (outcome === "not_found") throw new ApiError("not_found");
      throw new ApiError("shared_hook_taken");
    }

    // El camino normal del gancho, con lo único que se comparte de cada lado. Sin perfiles creativos: el gancho es de
    // los dos.
    const a: ConceptBrief = { id: row.inviter_concept_id ?? row.id, title: row.inviter_title, thesis: row.inviter_principle ?? row.inviter_title, principle: row.inviter_principle ?? null };
    const b: ConceptBrief = { id: side.id, title: side.title, thesis: side.principle ?? side.title, principle: side.principle };
    let text;
    try {
      text = await writeSpark(a, b, [], userId, { version: await sparkPromptVersion() });
    } catch (error) {
      console.warn(JSON.stringify({ fn: "shared-hook", level: "warn", error: describeError(error) }));
      await release(row.id, userId);
      await refundCredit(userId, "shared_hook");
      throw new ApiError("ai_unavailable");
    }
    const { data, error } = await admin().from("shared_hooks")
      .update({ status: "ready", title: text.title, body: text.body, accepted_at: new Date().toISOString() })
      .eq("id", row.id).eq("invitee_id", userId).eq("status", "generating")
      .select("*");
    if (error) throw dbError(error);
    const done = data?.[0];
    if (!done) {
      // Se pasó de los 2 minutos y otra persona lo tomó: este no cuenta.
      await refundCredit(userId, "shared_hook");
      throw new ApiError("shared_hook_taken");
    }
    analytics.track("shared_hook_made", userId, { plan, with_name: !!name, model: text.model ?? null });
    analytics.track("shared_hook_completed", row.inviter_id, {});
    return json({ hook: shape(done, userId) });
  } finally {
    await background(analytics.flush());
  }
}

/** Si la IA falla, el link vuelve a estar libre para la misma persona (o para otra). */
async function release(id: string, userId: string): Promise<void> {
  const { error } = await admin().from("shared_hooks").update({
    status: "pending",
    invitee_id: null,
    invitee_concept_id: null,
    invitee_title: null,
    invitee_principle: null,
    invitee_name: null,
    claimed_at: null,
  }).eq("id", id).eq("invitee_id", userId).eq("status", "generating");
  if (error) console.error(JSON.stringify({ fn: "shared-hook", level: "error", release: "failed", error: describeError(error) }));
}

async function list(userId: string): Promise<Response> {
  const [mine, theirs] = await Promise.all([
    admin().from("shared_hooks").select("*").eq("inviter_id", userId).order("created_at", { ascending: false }).limit(100),
    admin().from("shared_hooks").select("*").eq("invitee_id", userId).eq("status", "ready").order("created_at", { ascending: false }).limit(100),
  ]);
  if (mine.error) throw dbError(mine.error);
  if (theirs.error) throw dbError(theirs.error);
  const rows = [...(mine.data ?? []), ...(theirs.data ?? [])]
    .map((row) => shape(row, userId))
    // Los vencidos sin respuesta no vuelven a la lista.
    .filter((hook) => hook.status !== "expired")
    .sort((x, y) => String(y.accepted_at ?? y.created_at).localeCompare(String(x.accepted_at ?? x.created_at)));
  return json({ hooks: rows });
}

async function report(userId: string, body: Row): Promise<Response> {
  if (typeof body.id !== "string" || !UUID.test(body.id) || !REPORT_REASONS.includes(body.reason)) {
    throw new ApiError("invalid_request");
  }
  const { data, error } = await admin().from("shared_hooks").select("id,inviter_id,invitee_id,status").eq("id", body.id).maybeSingle();
  if (error) throw dbError(error);
  if (!data || (data.inviter_id !== userId && data.invitee_id !== userId) || data.status !== "ready") throw new ApiError("not_found");
  const note = typeof body.note === "string" ? body.note.trim().slice(0, 500) || null : null;
  const inserted = await admin().from("content_reports").insert({ user_id: userId, shared_hook_id: data.id, reason: body.reason, note });
  if (inserted.error) throw dbError(inserted.error);
  return json({ ok: true });
}

Deno.serve(handler("shared-hook", async (req) => {
  const user = await requireUser(req);
  const body = await readJson<Row>(req);
  switch (body.action) {
    case "create":
      return await create(user.id, body);
    case "preview":
      return await preview(user.id, body);
    case "accept":
      return await accept(req, user.id, body);
    case "list":
      return await list(user.id);
    case "report":
      return await report(user.id, body);
    default:
      throw new ApiError("invalid_request");
  }
}));
