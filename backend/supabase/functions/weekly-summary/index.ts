// POST /weekly-summary — resumen semanal con elección (paso 102, contrato: WeeklySummary).
//
// Compara los ganchos que la persona guardó en la semana con cuatro preguntas del oficio y recomienda cuál seguir,
// con razones y sin puntajes (weekly.v1). Free y Pro; los invitados no tienen resumen.
// - La app la pide al abrir Hoy, solo con el flag weekly_summary. La primera llamada marca
//   profiles.weekly_summary_since: desde ahí le llegan las push de resumen y de seguimiento (send-pushes).
// - La semana termina el domingo en la zona del usuario: el domingo se genera el de esa semana y se sigue mostrando
//   hasta el sábado. Si en esos 7 días guardó menos de 2 ganchos, no hay resumen.
// - Una llamada a la IA por semana como mucho: la fila de weekly_summaries es única por (usuario, domingo) y el cupo
//   weekly_summary pasa por consume_credit(). Si la IA falla antes de responder se devuelve el cupo; si respondió
//   algo inválido, no (se reintenta al día siguiente).
// - Sin resumen posible responde { summary: null } y Hoy no muestra nada.
// - Los ganchos y los principios van al modelo como datos (weekly.v1); los logs nunca llevan contenido.

import { requireDeviceIntegrity } from "../_shared/attest/guard.ts";
import { AIError } from "../_shared/ai/types.ts";
import { summarizeWeek, type WeeklySummaryContent } from "../_shared/ai/tasks.ts";
import { Analytics } from "../_shared/analytics.ts";
import { ApiError, describeError, handler, json } from "../_shared/http.ts";
import { criterionPrinciples } from "../_shared/sparks.ts";
import { admin, consumeCredit, dbError, hasAIConsent, refundCredit, requireUser, rpc } from "../_shared/supabase.ts";

const WEEKLY_PER_HOUR = Number(Deno.env.get("LUMBRE_WEEKLY_PER_HOUR") ?? 60);

interface SummaryRow {
  id: string;
  week_of: string;
  spark_ids: string[];
  recommended_spark_id: string;
  content: WeeklySummaryContent;
  chosen_spark_id?: string | null;
  created_at: string;
}

interface SparkRow {
  id: string;
  title: string;
  body: string;
}

/** Arma la respuesta con los títulos actuales; los ganchos que ya no están guardados no se muestran. */
async function present(row: SummaryRow) {
  const { data, error } = await admin().from("sparks").select("id,title,status").in("id", row.spark_ids);
  if (error) throw dbError(error);
  const sparks = new Map((data as Array<{ id: string; title: string | null; status: string }>).map((s) => [s.id, s]));
  const items = row.content.sparks
    .filter((a) => sparks.get(a.id)?.status === "saved")
    .map((a) => ({ spark_id: a.id, title: sparks.get(a.id)?.title ?? "", insight: a.insight, idea: a.idea, pieces: a.pieces, distinct: a.distinct }));
  const recommended = items.find((i) => i.spark_id === row.recommended_spark_id);
  if (!recommended || items.length < 2) return null;
  return {
    id: row.id,
    week_of: row.week_of,
    sparks: items,
    recommendation: { spark_id: row.recommended_spark_id, reasons: row.content.recommendation.reasons },
    // La elección propia ("¿Con cuál seguirías vos?", choose_weekly_spark), si sigue guardada.
    chosen_spark_id: row.chosen_spark_id && items.some((i) => i.spark_id === row.chosen_spark_id) ? row.chosen_spark_id : null,
    created_at: row.created_at,
  };
}

Deno.serve(handler("weekly-summary", async (req) => {
  const user = await requireUser(req);
  await requireDeviceIntegrity(req, "weekly-summary", user.id);
  if (!(await rpc<boolean>(admin(), "hit_rate_limit", { p_key: `weekly:${user.id}`, p_max: WEEKLY_PER_HOUR, p_window_seconds: 3600 }))) {
    throw new ApiError("rate_limited");
  }
  if (user.isAnonymous) return json({ summary: null });

  // Desde la primera llamada con el flag, le llegan las push de resumen y de seguimiento.
  const { data: profile, error: profileError } = await admin().from("profiles")
    .select("locale,weekly_summary_since").eq("id", user.id).maybeSingle();
  if (profileError) throw dbError(profileError);
  if (profile && !profile.weekly_summary_since) {
    const { error } = await admin().from("profiles").update({ weekly_summary_since: new Date().toISOString() }).eq("id", user.id);
    if (error) throw dbError(error);
  }
  // Sin el "Acepto", los ganchos no van al modelo.
  if (!(await hasAIConsent(user.id))) return json({ summary: null });

  const weekOf = await rpc<string>(admin(), "weekly_summary_week", { p_user: user.id });
  const { data: existing, error: existingError } = await admin().from("weekly_summaries")
    .select("id,week_of,spark_ids,recommended_spark_id,content,chosen_spark_id,created_at")
    .eq("user_id", user.id).eq("week_of", weekOf).maybeSingle();
  if (existingError) throw dbError(existingError);
  if (existing) return json({ summary: await present(existing as SummaryRow) });

  const sparks = (await rpc<SparkRow[]>(admin(), "weekly_summary_sparks", { p_user: user.id, p_week_of: weekOf }))
    .filter((s) => s.title || s.body);
  if (sparks.length < 2) return json({ summary: null });

  // El cupo del día: si ya se usó (o lo tomó otro pedido simultáneo), no se vuelve a llamar.
  if (!(await consumeCredit(user.id, "weekly_summary"))) return json({ summary: null });

  try {
    const locale: "es" | "en" = profile?.locale === "en" ? "en" : "es";
    const result = await summarizeWeek({ sparks, principles: await criterionPrinciples(user.id), locale }, user.id);
    const sparkIds = result.sparks.map((s) => s.id);
    const { data: row, error: insertError } = await admin().from("weekly_summaries").upsert({
      user_id: user.id,
      week_of: weekOf,
      spark_ids: sparkIds,
      recommended_spark_id: result.recommendation.id,
      content: { sparks: result.sparks, recommendation: result.recommendation },
      locale,
      prompt_version: result.promptVersion,
      model: result.model,
    }, { onConflict: "user_id,week_of", ignoreDuplicates: false }).select("id,week_of,spark_ids,recommended_spark_id,content,chosen_spark_id,created_at").single();
    if (insertError) throw dbError(insertError);

    const analytics = new Analytics();
    analytics.track("weekly_summary_generated", user.id, { sparks: sparkIds.length });
    await analytics.flush();
    return json({ summary: await present(row as SummaryRow) });
  } catch (error) {
    // Respuesta inválida o moderada: el cupo del día queda usado. Cualquier otra falla lo devuelve.
    const invalid = error instanceof AIError && error.kind === "fatal";
    if (!invalid) await refundCredit(user.id, "weekly_summary");
    console.error(JSON.stringify({ fn: "weekly-summary", level: "error", refunded: !invalid, error: describeError(error) }));
    return json({ summary: null });
  }
}));
