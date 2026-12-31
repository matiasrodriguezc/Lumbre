// POST /today — todo lo que muestra Hoy (contrato: Today).
//
// - El gancho diario (la chispa diaria en el código) del día local del usuario. Si el batch nocturno no lo generó,
//   se genera en el momento (par por SQL + texto). El diario no gasta cupos: tampoco el del invitado, que es el loop principal.
//   Con el proveedor local no cuesta nada; con Anthropic cuenta para el tope diario en dólares.
//   Sin consentimiento para la IA (profiles.ai_consent_at) no se genera: spark queda null.
// - Cupo: el diario cuenta como disponible mientras está pending o revealed, más las extra que quedan.
// - Proyectos en la mira (paso 99): con { aim: { project_id } } pone ese proyecto en la mira y con { aim: { skip_today: true } }
//   elige "Libre por hoy". Si el diario de hoy sigue sin abrir y era para otro proyecto (o para ninguno), se rehace.
//   Rehacerlo llama a la IA: pasa por consume_credit() con el cupo `aim_change` (3 por día, auditoría L1). Sin cupo, la
//   mira cambia igual y el diario de hoy queda como está; la mira nueva rige desde mañana. La respuesta trae
//   aim: { regenerated, limit_reached } para que la app lo diga. Si rehacerlo falla, el cupo se devuelve.
// - refills_at: la próxima hora del gancho en su zona (la de mañana si la de hoy ya salió). concepts_until_extra: lo que falta hoy para ganar una extra (free).

import { requireDeviceIntegrity } from "../_shared/attest/guard.ts";
import { Analytics } from "../_shared/analytics.ts";
import { loadSpark, loadSparks } from "../_shared/data.ts";
import { ApiError, describeError, handler, json, readJson } from "../_shared/http.ts";
import { configValue } from "../_web/abuse.ts";
import { firstSparkRetriesLeft, generateSpark } from "../_shared/sparks.ts";
import { admin, background, consumeCredit, dbError, hasAIConsent, refundCredit, requireUser, rpc } from "../_shared/supabase.ts";
import { UUID } from "../_shared/text.ts";

interface Clock {
  local_date: string;
  day_started_at: string;
  spark_due: boolean;
  next_spark_at: string;
  following_spark_at: string;
  timezone: string;
  plan: "guest" | "free" | "pro";
}

interface Credit {
  kind: string;
  period: string;
  max_count: number;
  available: number;
  used: number;
  remaining: number;
}

const TODAY_PER_HOUR = Number(Deno.env.get("LUMBRE_TODAY_PER_HOUR") ?? 300);

Deno.serve(handler("today", async (req) => {
  const user = await requireUser(req);
  await requireDeviceIntegrity(req, "today", user.id);
  // Hoy se abre muchas veces por día y puede generar el gancho: tope anti-abuso generoso (provisorio, 300 por hora).
  if (!(await rpc<boolean>(admin(), "hit_rate_limit", { p_key: `today:${user.id}`, p_max: TODAY_PER_HOUR, p_window_seconds: 3600 }))) {
    throw new ApiError("rate_limited");
  }
  const analytics = new Analytics();
  const [clock] = await rpc<Clock[]>(admin(), "user_clock", { p_user: user.id });
  if (!clock) throw dbError({ message: "perfil inexistente" });

  const findDaily = async () =>
    (await loadSparks(admin(), (q) => q.eq("user_id", user.id).eq("mode", "daily").eq("scheduled_for", clock.local_date).limit(1)))[0] ?? null;

  // Cambio de mira desde Hoy (paso 99).
  const { aim } = await readJson<{ aim?: { project_id?: unknown; skip_today?: unknown } }>(req);
  // Solo con aim en el pedido: si el diario se rehízo y si no se pudo por el cupo del día.
  let aimResult: { regenerated: boolean; limit_reached: boolean } | null = null;
  let aimCharged = false;
  if (aim) {
    let target: string | null;
    if (aim.skip_today === true) {
      const { error } = await admin().from("profiles").update({ aim_skip_date: clock.local_date }).eq("id", user.id);
      if (error) throw dbError(error);
      target = null;
    } else if (typeof aim.project_id === "string" && UUID.test(aim.project_id)) {
      const { error } = await user.client.rpc("set_project_aim", { p_project: aim.project_id });
      if (error) throw dbError(error);
      await admin().from("profiles").update({ aim_skip_date: null }).eq("id", user.id);
      target = aim.project_id;
    } else {
      throw new ApiError("invalid_request");
    }
    aimResult = { regenerated: false, limit_reached: false };
    // El diario sin abrir se rehace para la mira nueva: todavía no lo vio, así que no pierde nada. Solo si el
    // proyecto en la mira está prendido en el servidor y hay consentimiento (sin él no se podría volver a generar).
    const { data: unopened } = await admin().from("sparks").select("id,aimed_project_id")
      .eq("user_id", user.id).eq("mode", "daily").eq("scheduled_for", clock.local_date).eq("status", "pending").maybeSingle();
    const stale = unopened && (unopened.aimed_project_id ?? null) !== target;
    if (stale && (await configValue<boolean>("project_aim_enabled", true)) === true && await hasAIConsent(user.id)) {
      if (await consumeCredit(user.id, "aim_change")) {
        aimCharged = true;
        await admin().from("sparks").delete().eq("id", unopened.id);
      } else {
        aimResult.limit_reached = true;
        analytics.track("quota_reached", user.id, { kind: "aim_change", plan: clock.plan });
      }
    }
  }

  let spark = await findDaily();
  // Sin el "Acepto" no se genera (los conceptos irían al modelo): Hoy muestra lo que ya hubiera.
  if (!spark && await hasAIConsent(user.id)) {
    try {
      const created = await generateSpark(user.id, "daily", analytics, { scheduledFor: clock.local_date });
      // Si otra llamada la creó a la vez, se usa esa.
      spark = created?.id ? await loadSpark(admin(), created.id) : await findDaily();
      if (aimCharged && aimResult && created?.id) aimResult.regenerated = true;
    } catch (error) {
      console.error(JSON.stringify({ fn: "today", level: "error", generate: "failed", error: describeError(error) }));
      spark = await findDaily();
    }
  }
  // El cupo del cambio de mira solo se gasta si el diario se rehízo de verdad.
  if (aimCharged && !aimResult?.regenerated) await refundCredit(user.id, "aim_change");

  // Extras y elegidas de hoy (día local), de la más nueva a la más vieja.
  const extras = await loadSparks(admin(), (q) =>
    q.eq("user_id", user.id).in("mode", ["extra", "pick"]).gte("created_at", clock.day_started_at).order("created_at", { ascending: false })
  );

  const { data: credits, error: creditsError } = await user.client.rpc("credit_status");
  if (creditsError) throw dbError(creditsError);
  const extra = (credits as Credit[]).find((c) => c.kind === "spark_extra");
  const { data: limit } = await admin().from("plan_limits")
    .select("earned_every,max_count").eq("plan", clock.plan).eq("kind", "spark_extra").maybeSingle();

  const savedToday = await rpc<number>(admin(), "concepts_saved_since", {
    p_user: user.id, p_start: clock.local_date, p_timezone: clock.timezone,
  });
  // Free: conceptos que faltan para la próxima extra; 0 si ya ganó el máximo del día o si no gana extras.
  let conceptsUntilExtra = 0;
  if (limit?.earned_every) {
    const earned = Math.floor(savedToday / limit.earned_every);
    if (earned < limit.max_count) conceptsUntilExtra = limit.earned_every - (savedToday % limit.earned_every);
  }

  const dailyAvailable = spark && (spark.status === "pending" || spark.status === "revealed") ? 1 : 0;
  const extraRemaining = extra?.remaining ?? 0;

  const [runway, countResult, firstRetries] = await Promise.all([
    rpc<number>(admin(), "spark_runway_days", { p_user: user.id }),
    admin().from("concepts").select("id", { count: "exact", head: true }).eq("user_id", user.id),
    firstSparkRetriesLeft(user.id, { offered: true }),
  ]);

  await background(analytics.flush());
  return json({
    spark,
    quota: {
      available: dailyAvailable + extraRemaining,
      total: 1 + (extra?.available ?? 0),
      // Con la diaria de hoy ya hecha (aunque sea antes de la hora), la próxima es la de mañana.
      refills_at: spark ? clock.following_spark_at : clock.next_spark_at,
      concepts_until_extra: conceptsUntilExtra,
      extra_remaining: extraRemaining,
    },
    extras,
    runway_days: runway ?? 0,
    concept_count: countResult.count ?? 0,
    // Segunda chance (paso 104): ganchos que se pueden pedir sin cupo porque el primero no sirvió.
    first_retries: firstRetries,
    // Auditoría L1: solo cuando el pedido trae aim.
    ...(aimResult ? { aim: aimResult } : {}),
  });
}));
