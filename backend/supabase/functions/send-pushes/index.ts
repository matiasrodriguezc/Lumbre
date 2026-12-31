// POST /send-pushes — interna (pg_cron cada 5 minutos): avisa a quien le llegó la hora de su gancho diario (la chispa en el código).
// Con el flag weekly_summary (profiles.weekly_summary_since, paso 102) también manda la push del resumen semanal
// (el domingo a la hora del gancho) y la del seguimiento de ideas con plan (a los 7 y 21 días, una por día).
//
// - APNs con token JWT (ES256): APNS_KEY_ID, APNS_TEAM_ID, APNS_PRIVATE_KEY (.p8) y APNS_BUNDLE_ID.
//   El entorno (sandbox o producción) sale de cada token. Un token que APNs rechaza se borra.
// - Sin claves de APNs: solo loguea (sin contenido) y marca igual, para que el flujo se pueda probar en local.
// - Android (FCM) llega con la app de Android: por ahora sus tokens se loguean.
// El texto de la push no lleva el contenido del gancho. Las del resumen y el seguimiento no llevan spark_id: abren Hoy,
// donde está la tarjeta.
// Auditoría del 31/12/2026 (textos en _shared/push-copy.ts):
// - G4: la diaria rota entre textos con la voz del cuervo, con la categoría de un hallazgo como pista. Con 5 avisos
//   seguidos sin abrir (diarios avisados que siguen pending), deja de avisar a diario y manda como mucho una push
//   semanal de "volver sin culpa" (claim_comeback_push). Abrir un gancho vuelve al aviso diario.
// - G5: el domingo, una push liviana sin IA para quien no abrió ningún gancho en 7 días (due_weekly_nudge_pushes).
// Flags: app_config.push_rotation_enabled, push_quiet_after y weekly_nudge_enabled. Los textos nunca se loguean.

import { configValue } from "../_web/abuse.ts";
import { Analytics } from "../_shared/analytics.ts";
import { describeError, handler, json } from "../_shared/http.ts";
import { comebackCopy, DAILY_FIXED, dailyCopy, nudgeCopy, type PushCopy, unopenedStreak } from "../_shared/push-copy.ts";
import { admin, dbError, requireService, rpc } from "../_shared/supabase.ts";

interface Due {
  spark_id: string;
  user_id: string;
  spark_hour: string;
  locale: string;
  /** El nombre de la categoría de uno de los dos hallazgos (la pista de la push). */
  category_name: string | null;
  /** Estados de los últimos diarios avisados, del más nuevo al más viejo. */
  recent_statuses: string[] | null;
}

/** daily_spark, comeback y weekly_nudge llevan su texto armado; los otros dos, el fijo de COPY. */
type Kind = "daily_spark" | "comeback" | "weekly_nudge" | "weekly_summary" | "idea_followup";

const COPY: Record<"weekly_summary" | "idea_followup", Record<string, { title: string; body: string }>> = {
  weekly_summary: {
    es: { title: "Tu semana en Lumbre", body: "Guardaste varios ganchos. Mirá cuál conviene seguir." },
    en: { title: "Your week in Lumbre", body: "You saved a few hooks. See which one to follow." },
  },
  idea_followup: {
    es: { title: "Una pregunta rápida", body: "¿Hiciste algo con una idea que planificaste? Contestá con un toque." },
    en: { title: "A quick question", body: "Did you do anything with an idea you planned? Answer with one tap." },
  },
};

/** Lo que va en una push: el tipo, el idioma y los datos extra del payload (sin contenido). */
interface Push {
  kind: Kind;
  locale: string;
  data: Record<string, string>;
  /** El texto ya armado (diaria, volver sin culpa y semana liviana). Va solo en la alerta, nunca al log. */
  copy?: { title: string; body: string };
  /** El título con el nombre del proyecto en la mira (paso 99). El nombre lo escribió la persona: va solo en la alerta. */
  title?: string;
}

/** Paso 99: con un proyecto en la mira, la push dice para qué proyecto es el gancho. */
export function aimedTitle(locale: string, projectName: string | null): string | undefined {
  const name = projectName?.trim().slice(0, 60);
  if (!name) return undefined;
  return locale === "en" ? `Your hook for ${name}` : `Tu gancho para ${name}`;
}

function base64url(bytes: Uint8Array | string): string {
  const raw = typeof bytes === "string" ? new TextEncoder().encode(bytes) : bytes;
  let binary = "";
  for (const b of raw) binary += String.fromCharCode(b);
  return btoa(binary).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
}

let cachedJwt: { token: string; issuedAt: number } | null = null;

/** JWT de proveedor de APNs. Apple pide renovarlo entre 20 y 60 minutos: se reusa 40. */
async function apnsJwt(keyId: string, teamId: string, privateKeyPem: string): Promise<string> {
  const now = Math.floor(Date.now() / 1000);
  if (cachedJwt && now - cachedJwt.issuedAt < 40 * 60) return cachedJwt.token;
  const pem = privateKeyPem.replace(/\\n/g, "\n").replace(/-----[^-]+-----/g, "").replace(/\s+/g, "");
  const der = Uint8Array.from(atob(pem), (c) => c.charCodeAt(0));
  const key = await crypto.subtle.importKey("pkcs8", der, { name: "ECDSA", namedCurve: "P-256" }, false, ["sign"]);
  const header = base64url(JSON.stringify({ alg: "ES256", kid: keyId }));
  const claims = base64url(JSON.stringify({ iss: teamId, iat: now }));
  const signature = new Uint8Array(
    await crypto.subtle.sign({ name: "ECDSA", hash: "SHA-256" }, key, new TextEncoder().encode(`${header}.${claims}`)),
  );
  const token = `${header}.${claims}.${base64url(signature)}`;
  cachedJwt = { token, issuedAt: now };
  return token;
}

interface Apns {
  keyId: string;
  teamId: string;
  privateKey: string;
  bundleId: string;
}

function apnsConfig(): Apns | null {
  const keyId = Deno.env.get("APNS_KEY_ID");
  const teamId = Deno.env.get("APNS_TEAM_ID");
  const privateKey = Deno.env.get("APNS_PRIVATE_KEY");
  const bundleId = Deno.env.get("APNS_BUNDLE_ID");
  return keyId && teamId && privateKey && bundleId ? { keyId, teamId, privateKey, bundleId } : null;
}

/** Devuelve "sent", "invalid" (token a borrar) o "failed". */
async function sendApns(apns: Apns, token: string, sandbox: boolean, push: Push): Promise<"sent" | "invalid" | "failed"> {
  const host = sandbox ? "https://api.sandbox.push.apple.com" : "https://api.push.apple.com";
  const base = push.copy ?? (push.kind === "weekly_summary" || push.kind === "idea_followup"
    ? COPY[push.kind][push.locale] ?? COPY[push.kind].es
    : DAILY_FIXED[push.locale === "en" ? "en" : "es"]);
  const copy = push.title ? { title: push.title, body: base.body } : { title: base.title, body: base.body };
  const response = await fetch(`${host}/3/device/${token}`, {
    method: "POST",
    headers: {
      authorization: `bearer ${await apnsJwt(apns.keyId, apns.teamId, apns.privateKey)}`,
      "apns-topic": apns.bundleId,
      "apns-push-type": "alert",
      "apns-priority": "10",
      "apns-collapse-id": push.kind.replaceAll("_", "-"),
      "content-type": "application/json",
    },
    body: JSON.stringify({
      aps: { alert: copy, sound: "default", "thread-id": push.kind.replaceAll("_", "-") },
      type: push.kind,
      ...push.data,
      sent_at: new Date().toISOString(),
    }),
    signal: AbortSignal.timeout(10_000),
  });
  if (response.ok) {
    await response.body?.cancel();
    return "sent";
  }
  const reason = (await response.json().catch(() => ({}))) as { reason?: string };
  if (response.status === 410 || reason.reason === "BadDeviceToken" || reason.reason === "Unregistered") return "invalid";
  console.warn(JSON.stringify({ fn: "send-pushes", level: "warn", apns_status: response.status, reason: reason.reason ?? null }));
  return "failed";
}

/** Manda una push a todos los tokens del usuario. Devuelve si llegó a alguno, o "logged" sin claves (o solo Android). */
async function deliver(apns: Apns | null, userId: string, push: Push, summary: Summary): Promise<"sent" | "logged" | "none"> {
  const { data: tokens, error } = await admin().from("push_tokens").select("token,platform,sandbox").eq("user_id", userId);
  if (error) throw dbError(error);
  let delivered = false;
  for (const t of tokens ?? []) {
    if (t.platform === "ios" && apns) {
      const result = await sendApns(apns, t.token, t.sandbox, push);
      if (result === "sent") delivered = true;
      if (result === "invalid") {
        await admin().from("push_tokens").delete().eq("token", t.token);
        summary.invalid_tokens++;
      }
      if (result === "failed") summary.failed++;
    }
  }
  if (!apns || (tokens ?? []).every((t) => t.platform !== "ios")) {
    // Sin claves (o solo Android por ahora): se loguea sin contenido y se marca igual.
    console.log(JSON.stringify({ fn: "send-pushes", push: "logged", kind: push.kind, tokens: (tokens ?? []).length }));
    summary.logged++;
    return "logged";
  }
  if (delivered) summary.sent++;
  return delivered ? "sent" : "none";
}

interface Summary {
  due: number;
  weekly_due: number;
  nudges_due: number;
  followups_due: number;
  /** Diarios que no se avisaron porque la persona está en el modo semanal (G4). */
  quiet: number;
  sent: number;
  logged: number;
  invalid_tokens: number;
  failed: number;
}

Deno.serve(handler("send-pushes", async (req) => {
  requireService(req);
  const apns = apnsConfig();
  const analytics = new Analytics();
  const due = await rpc<Due[]>(admin(), "due_spark_pushes", { p_limit: 500 });
  const weekly = await rpc<Array<{ user_id: string; week_of: string; locale: string }>>(admin(), "due_weekly_summary_pushes", { p_limit: 500 });
  const followups = await rpc<Array<{ followup_id: string; user_id: string; attempt: number; locale: string }>>(
    admin(), "due_followup_pushes", { p_limit: 500 },
  );
  const nudgesEnabled = (await configValue<boolean>("weekly_nudge_enabled", true)) === true;
  const nudges = nudgesEnabled
    ? await rpc<Array<{ user_id: string; week_of: string; locale: string; waiting: number }>>(admin(), "due_weekly_nudge_pushes", { p_limit: 500 })
    : [];
  const rotation = (await configValue<boolean>("push_rotation_enabled", true)) === true;
  const quietAfter = Number(await configValue<number>("push_quiet_after", 5)) || 0;
  const summary: Summary = {
    due: due.length, weekly_due: weekly.length, nudges_due: nudges.length, followups_due: followups.length,
    quiet: 0, sent: 0, logged: 0, invalid_tokens: 0, failed: 0,
  };

  for (const item of due) {
    try {
      const hour = Number(item.spark_hour.slice(0, 2));
      const quiet = rotation && quietAfter > 0 && unopenedStreak(item.recent_statuses ?? []) >= quietAfter;
      let push: Push | null = null;
      let copy: PushCopy;
      if (quiet) {
        // Volver sin culpa: una por semana como mucho. Los otros días el diario queda sin aviso.
        copy = comebackCopy(item.locale, item.spark_id);
        if (await rpc<boolean>(admin(), "claim_comeback_push", { p_user: item.user_id, p_days: 7 })) {
          push = { kind: "comeback", locale: item.locale, data: { spark_id: item.spark_id }, copy };
        }
      } else {
        const { data: aimed } = await admin().from("sparks").select("aimed:projects!sparks_aimed_project_fkey(name)").eq("id", item.spark_id).maybeSingle();
        const title = aimedTitle(item.locale, (aimed?.aimed as { name?: string } | null)?.name ?? null);
        copy = rotation ? dailyCopy(item.locale, item.spark_id, item.category_name) : DAILY_FIXED[item.locale === "en" ? "en" : "es"];
        push = { kind: "daily_spark", locale: item.locale, data: { spark_id: item.spark_id }, copy, title };
      }
      const result = push ? await deliver(apns, item.user_id, push, summary) : "skipped";
      // Avisado o no, el diario queda marcado: no se vuelve a evaluar en la próxima corrida.
      await admin().from("sparks").update({ notified_at: new Date().toISOString() }).eq("id", item.spark_id);
      if (result === "skipped") summary.quiet++;
      else if (result !== "none") {
        analytics.track(quiet ? "comeback_notification_sent" : "spark_notification_sent", item.user_id, { scheduled_hour: hour, copy: copy.id });
      }
    } catch (error) {
      summary.failed++;
      console.error(JSON.stringify({ fn: "send-pushes", level: "error", kind: "daily_spark", error: describeError(error) }));
    }
  }

  for (const item of nudges) {
    try {
      // La misma marca semanal que el resumen: si dos corridas se pisan, la segunda choca con la clave.
      const { error } = await admin().from("weekly_summary_notices").insert({ user_id: item.user_id, week_of: item.week_of });
      if (error) {
        if (error.code === "23505") continue;
        throw dbError(error);
      }
      // Cuenta como la push semanal de "volver sin culpa": si esta misma corrida ya mandó una, no sale otra.
      if (!(await rpc<boolean>(admin(), "claim_comeback_push", { p_user: item.user_id, p_days: 6 }))) continue;
      const result = await deliver(apns, item.user_id, { kind: "weekly_nudge", locale: item.locale, data: {}, copy: nudgeCopy(item.locale, item.waiting) }, summary);
      if (result !== "none") analytics.track("weekly_nudge_notification_sent", item.user_id, { waiting: item.waiting });
    } catch (error) {
      summary.failed++;
      console.error(JSON.stringify({ fn: "send-pushes", level: "error", kind: "weekly_nudge", error: describeError(error) }));
    }
  }

  for (const item of weekly) {
    try {
      // Se marca antes de mandar: si dos corridas se pisan, la segunda choca con la clave y no repite la push.
      const { error } = await admin().from("weekly_summary_notices").insert({ user_id: item.user_id, week_of: item.week_of });
      if (error) {
        if (error.code === "23505") continue;
        throw dbError(error);
      }
      const result = await deliver(apns, item.user_id, { kind: "weekly_summary", locale: item.locale, data: {} }, summary);
      if (result !== "none") analytics.track("weekly_summary_notification_sent", item.user_id, {});
    } catch (error) {
      summary.failed++;
      console.error(JSON.stringify({ fn: "send-pushes", level: "error", kind: "weekly_summary", error: describeError(error) }));
    }
  }

  for (const item of followups) {
    try {
      const { data: marked, error } = await admin().from("idea_followups").update({ notified_at: new Date().toISOString() })
        .eq("id", item.followup_id).is("notified_at", null).select("id");
      if (error) throw dbError(error);
      if (!marked?.length) continue;
      const result = await deliver(apns, item.user_id, { kind: "idea_followup", locale: item.locale, data: {} }, summary);
      if (result !== "none") analytics.track("idea_followup_notification_sent", item.user_id, { attempt: item.attempt });
    } catch (error) {
      summary.failed++;
      console.error(JSON.stringify({ fn: "send-pushes", level: "error", kind: "idea_followup", error: describeError(error) }));
    }
  }

  await analytics.flush();
  console.log(JSON.stringify({ fn: "send-pushes", ...summary }));
  return json(summary);
}));
