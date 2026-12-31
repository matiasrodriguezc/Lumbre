// POST /spark — gancho extra (chispa extra en el código) en tiempo real (contrato: { mode: extra | pick | retry, concept_ids? }).
//
// - retry (paso 104, segunda chance): si el primer gancho no sirvió, otro sin gastar el cupo de extras, hasta 2. También
//   para el invitado. Se guarda como extra. Pasa por consume_credit() con el cupo `first_retry` (2 en total), que toma
//   claim_first_retry() en un solo paso: dos pedidos simultáneos no pasan los dos (auditoría L2). Si la IA falla o no
//   hay par, devuelve el reintento. Sin reintentos disponibles: 429 quota_exceeded.
// - Descuenta `spark_extra` (free: las ganadas; pro: hasta 10 por día). Invitado: 403 account_required.
// - Sin consentimiento para la IA (profiles.ai_consent_at): 403 ai_consent_required, antes de cobrar.
// - pick (solo Pro): combina los dos conceptos elegidos, que tienen que ser suyos y de dominios (o categorías) distintos.
//   Una neurona que nació de un gancho no se combina con sus dos padres (paso 88): 400 invalid_request.
// - Si no hay par posible: devuelve el crédito y 409 not_enough_concepts. Si la IA falla: devuelve el crédito y 503.
// - Paso 99, proyectos en la mira: en Pro, la extra va al proyecto en la mira (salvo "Libre por hoy").
// - stuck ("Estoy trabado", con project_id y reason): cupo `stuck` (free 1 por semana, Pro 50 por día; invitado no).
//   reason start → una consigna para hoy, sin IA ({ prompt: { id } }); none_fit, same y other → un gancho extra para
//   el proyecto con la ramita lejana más lejos (+0,15) y, con other, lo que lo frena (note, hasta 140) como dato.

import { requireDeviceIntegrity } from "../_shared/attest/guard.ts";
import { Analytics } from "../_shared/analytics.ts";
import { loadSpark } from "../_shared/data.ts";
import { ApiError, describeError, handler, json, readJson } from "../_shared/http.ts";
import { aimedProject, ownProject } from "../_shared/projects.ts";
import { createSparkFromPair, firstSparkRetriesLeft, type PickedPair, pickAimedPair, pickPair } from "../_shared/sparks.ts";
import {
  admin,
  background,
  consumeCredit,
  dbError,
  effectivePlan,
  planHasKind,
  refundCredit,
  requireAIConsent,
  requireUser,
  rpc,
} from "../_shared/supabase.ts";
import { fnv1a, UUID } from "../_shared/text.ts";

// Consignas de "Estoy trabado" cuando no sabe por dónde empezar: la app tiene el texto de cada una en sus idiomas.
export const STUCK_PROMPTS = ["ten_bad", "smallest_test", "explain_two_lines", "steal_one", "worst_version", "one_person"] as const;
const STUCK_REASONS = ["start", "none_fit", "same", "other"] as const;
type StuckReason = typeof STUCK_REASONS[number];
// Cuánto se aleja la ramita lejana en "Estoy trabado".
const STUCK_FAR_SHIFT = 0.15;


async function pickedPair(userId: string, ids: string[]): Promise<PickedPair | { existing: string }> {
  const { data, error } = await admin().from("concepts")
    .select("id,domain,category_id,status,embedding_model,origin_lo,origin_hi")
    .eq("user_id", userId)
    .in("id", ids);
  if (error) throw dbError(error);
  if ((data ?? []).length !== 2) throw new ApiError("not_found");
  const [a, b] = data!;
  const worldA = a.domain ?? (a.category_id ? `cat:${a.category_id}` : null);
  const worldB = b.domain ?? (b.category_id ? `cat:${b.category_id}` : null);
  if (worldA && worldA === worldB) throw new ApiError("invalid_request");
  if ([a.origin_lo, a.origin_hi].includes(b.id) || [b.origin_lo, b.origin_hi].includes(a.id)) {
    throw new ApiError("invalid_request");
  }

  const [lo, hi] = [a.id, b.id].sort();
  const { data: existing } = await admin().from("sparks").select("id")
    .eq("user_id", userId).eq("concept_lo", lo).eq("concept_hi", hi).maybeSingle();
  if (existing) return { existing: existing.id };
  return { concept_lo: lo, concept_hi: hi, distance: null, distance_percentile: null, uses_library: false, candidates_count: 1 };
}

/**
 * Segunda chance: sin plan y sin el cupo de extras, solo mientras todos los ganchos de la persona estén descartados.
 * claim_first_retry() decide y descuenta `first_retry` en la base, atómico; cualquier falla después lo devuelve.
 */
async function retry(userId: string): Promise<Response> {
  await requireAIConsent(userId);
  if (!(await rpc<boolean>(admin(), "claim_first_retry", { p_user: userId }))) {
    throw new ApiError("quota_exceeded");
  }
  const analytics = new Analytics();
  try {
    const pair = await pickPair(userId, "extra");
    if (!pair) {
      await refundCredit(userId, "first_retry");
      throw new ApiError("not_enough_concepts");
    }
    let created;
    try {
      created = await createSparkFromPair(userId, pair, "extra", analytics);
    } catch (error) {
      console.warn(JSON.stringify({ fn: "spark", level: "warn", mode: "retry", error: describeError(error) }));
      await refundCredit(userId, "first_retry");
      throw new ApiError("ai_unavailable");
    }
    if (!created.id) {
      // Otra llamada usó el mismo par en el mismo instante.
      await refundCredit(userId, "first_retry");
      throw new ApiError("not_enough_concepts");
    }
    analytics.track("first_spark_retry", userId, {
      retries_left: await firstSparkRetriesLeft(userId, { offered: true }),
    });
    return json({ spark: await loadSpark(admin(), created.id) });
  } finally {
    await background(analytics.flush());
  }
}

/** "Estoy trabado" (paso 99): una consigna o un gancho extra para el proyecto, con su propio cupo. */
async function stuck(userId: string, body: { project_id?: unknown; reason?: unknown; note?: unknown }): Promise<Response> {
  const reason = body.reason as StuckReason;
  if (typeof body.project_id !== "string" || !UUID.test(body.project_id) || !STUCK_REASONS.includes(reason)) {
    throw new ApiError("invalid_request");
  }
  const note = typeof body.note === "string" ? body.note.trim().slice(0, 140) : "";
  const plan = await effectivePlan(userId);
  if (plan === "guest") throw new ApiError("account_required");
  const project = await ownProject(userId, body.project_id);
  if (!project) throw new ApiError("not_found");
  if (reason !== "start") await requireAIConsent(userId);

  const analytics = new Analytics();
  try {
    if (!(await consumeCredit(userId, "stuck"))) {
      analytics.track("quota_reached", userId, { kind: "stuck", plan });
      throw new ApiError("quota_exceeded");
    }
    if (reason === "start") {
      // Una por día y por proyecto, siempre la misma ese día.
      const day = new Date().toISOString().slice(0, 10);
      const id = STUCK_PROMPTS[fnv1a(`${project.id}:${day}`) % STUCK_PROMPTS.length];
      analytics.track("stuck_used", userId, { reason, result: "prompt", plan });
      return json({ prompt: { id } });
    }
    const withNote = reason === "other" && note ? { ...project, constraints: [project.constraints, `Lo que lo frena hoy: ${note}`].filter(Boolean).join(". ") } : project;
    const aimed = await pickAimedPair(userId, project, "extra", { farShift: STUCK_FAR_SHIFT, forceNearFar: true });
    if (!aimed) {
      await refundCredit(userId, "stuck");
      throw new ApiError("not_enough_concepts");
    }
    let created;
    try {
      created = await createSparkFromPair(userId, aimed.pair, "extra", analytics, { project: withNote, strategy: aimed.strategy, stuck: reason });
    } catch (error) {
      console.warn(JSON.stringify({ fn: "spark", level: "warn", mode: "stuck", error: describeError(error) }));
      await refundCredit(userId, "stuck");
      throw new ApiError("ai_unavailable");
    }
    if (!created.id) {
      await refundCredit(userId, "stuck");
      throw new ApiError("not_enough_concepts");
    }
    analytics.track("stuck_used", userId, { reason, result: "spark", plan });
    return json({ spark: await loadSpark(admin(), created.id) });
  } finally {
    await background(analytics.flush());
  }
}

Deno.serve(handler("spark", async (req) => {
  const user = await requireUser(req);
  await requireDeviceIntegrity(req, "spark", user.id);
  const body = await readJson<{ mode?: unknown; concept_ids?: unknown; project_id?: unknown; reason?: unknown; note?: unknown }>(req);
  const mode = body.mode;
  if (mode !== "extra" && mode !== "pick" && mode !== "retry" && mode !== "stuck") throw new ApiError("invalid_request");
  if (mode === "retry") return await retry(user.id);
  if (mode === "stuck") return await stuck(user.id, body);
  let ids: string[] = [];
  if (mode === "pick") {
    if (!Array.isArray(body.concept_ids) || body.concept_ids.length !== 2 ||
      !body.concept_ids.every((id) => typeof id === "string" && UUID.test(id)) || body.concept_ids[0] === body.concept_ids[1]) {
      throw new ApiError("invalid_request");
    }
    ids = body.concept_ids as string[];
  }

  const plan = await effectivePlan(user.id);
  if (plan === "guest") throw new ApiError("account_required");
  if (mode === "pick" && plan !== "pro") throw new ApiError("pro_required");
  if (!(await planHasKind(plan, "spark_extra"))) throw new ApiError("pro_required");
  // Los dos conceptos van al modelo: sin el "Acepto", nada (403 ai_consent_required).
  await requireAIConsent(user.id);

  // Elegir el par antes de cobrar: un pick inválido no gasta nada.
  const picked = mode === "pick" ? await pickedPair(user.id, ids) : null;
  if (picked && "existing" in picked) {
    // Ese par ya fue gancho: se devuelve el que existe, sin cobrar.
    return json({ spark: await loadSpark(admin(), picked.existing) });
  }

  const analytics = new Analytics();
  if (!(await consumeCredit(user.id, "spark_extra"))) {
    analytics.track("quota_reached", user.id, { kind: "spark_extra", plan });
    await background(analytics.flush());
    throw new ApiError("quota_exceeded");
  }

  try {
    // Pro: la extra va al proyecto en la mira (paso 99), salvo "Libre por hoy".
    const [clock] = !picked && plan === "pro" ? await rpc<Array<{ local_date: string }>>(admin(), "user_clock", { p_user: user.id }) : [];
    const project = clock ? await aimedProject(user.id, clock.local_date) : null;
    const aimed = !picked && project ? await pickAimedPair(user.id, project, "extra") : null;
    const pair = picked ?? aimed?.pair ?? await pickPair(user.id, "extra");
    if (!pair) {
      await refundCredit(user.id, "spark_extra");
      throw new ApiError("not_enough_concepts");
    }
    let created;
    try {
      created = await createSparkFromPair(user.id, pair, mode, analytics, aimed ? { project, strategy: aimed.strategy } : {});
    } catch (error) {
      console.warn(JSON.stringify({ fn: "spark", level: "warn", error: describeError(error) }));
      await refundCredit(user.id, "spark_extra");
      throw new ApiError("ai_unavailable");
    }
    if (!created.id) {
      // Otra llamada usó el mismo par en el mismo instante.
      await refundCredit(user.id, "spark_extra");
      throw new ApiError("not_enough_concepts");
    }
    return json({ spark: await loadSpark(admin(), created.id) });
  } finally {
    await background(analytics.flush());
  }
}));
