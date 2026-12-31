// Tareas de IA de Lumbre sobre el gateway: destilar, escribir el gancho (la chispa en el código), resumir el hilo del planificador
// y sugerir temas puente.
// Arman el pedido con el prompt versionado y la tarea para el proveedor local.

import { moderate, logModeration } from "../moderation.ts";
import { clip, foldText } from "../text.ts";
import { type AIGateway, gateway } from "./gateway.ts";
import { localSpark } from "./providers/local.ts";
import { DISTILL_SCHEMA, DISTILL_SYSTEM, DISTILL_VERSION, DOMAIN_SLUGS, type DistillInput, distillUserText } from "./prompts/distill.v1.ts";
import { BRIDGE_SCHEMA, BRIDGE_SYSTEM, BRIDGE_VERSION, type BridgeInput, bridgeUserText } from "./prompts/bridge.v1.ts";
import { SPARK_PROJECT_SYSTEM, SPARK_PROJECT_VERSION, SPARK_SCHEMA, SPARK_SYSTEM, SPARK_VERSION, sparkUserText } from "./prompts/spark.v1.ts";
import { SPARK_V2_PROJECT_SYSTEM, SPARK_V2_PROJECT_VERSION, SPARK_V2_SYSTEM, SPARK_V2_VERSION, sparkV2UserText } from "./prompts/spark.v2.ts";
import { WEEKLY_SCHEMA, WEEKLY_SYSTEM, WEEKLY_VERSION, type WeeklyInput, weeklyUserText } from "./prompts/weekly.v1.ts";
import { SUMMARY_SYSTEM, SUMMARY_VERSION } from "./prompts/planner.v1.ts";
import { SUMMARY_DISNEY_SYSTEM, SUMMARY_DISNEY_VERSION } from "./prompts/planner.v2.ts";
import { AIError, type BatchItem, type CompletionRequest, type ConceptBrief, type ContentPart, type ProjectBrief } from "./types.ts";

// ---------------------------------------------------------------
// Destilación
// ---------------------------------------------------------------
export interface DistilledConcept {
  domain: string | null;
  title: string;
  thesis: string;
  principle: string;
}

export interface Distillation {
  concepts: DistilledConcept[];
  confidence: "high" | "medium" | "low";
  reason: string | null;
}

export interface Attachment {
  mimeType: "image/jpeg" | "image/png" | "application/pdf";
  base64: string;
}

export async function distill(input: DistillInput, attachment: Attachment | null, userId: string): Promise<Distillation> {
  const content: ContentPart[] = [];
  if (attachment?.mimeType === "application/pdf") content.push({ type: "document", mediaType: "application/pdf", data: attachment.base64 });
  else if (attachment) content.push({ type: "image", mediaType: attachment.mimeType, data: attachment.base64 });
  content.push({ type: "text", text: distillUserText(input) });

  const localText = [input.userThesis, input.excerpt, input.sourceText].filter(Boolean).join(" ");
  const result = await gateway().complete({
    feature: "distill",
    userId,
    tier: "fast",
    promptVersion: DISTILL_VERSION,
    system: [{ text: DISTILL_SYSTEM, cache: true }],
    messages: [{ role: "user", content }],
    maxTokens: 1500,
    jsonSchema: DISTILL_SCHEMA as unknown as Record<string, unknown>,
    local: { kind: "distill", text: localText, sourceTitle: input.sourceTitle, hasAttachment: !!attachment },
  });

  const raw = result.json as { concepts?: DistilledConcept[]; confidence?: string; reason?: string | null };
  const confidence = raw.confidence === "high" || raw.confidence === "medium" ? raw.confidence : "low";
  const concepts = (raw.concepts ?? [])
    .filter((c) => c && c.title?.trim() && c.thesis?.trim())
    .slice(0, 3)
    .map((c) => ({
      domain: c.domain && (DOMAIN_SLUGS as readonly string[]).includes(c.domain) ? c.domain : null,
      title: clip(c.title.replace(/^["«]|["»]$/g, ""), 120),
      thesis: clip(c.thesis, 600),
      principle: clip(c.principle ?? "", 600),
    }));

  // Moderación de salida: un concepto destilado inaceptable no se guarda.
  const safe: DistilledConcept[] = [];
  for (const concept of concepts) {
    const check = await moderate(`${concept.title} ${concept.thesis} ${concept.principle}`);
    logModeration("distill", "output", check);
    if (!check.flagged) safe.push(concept);
  }
  return { concepts: safe, confidence: safe.length ? confidence : "low", reason: safe.length ? raw.reason ?? null : raw.reason ?? "no_concepts" };
}

// ---------------------------------------------------------------
// Gancho (spark en el código)
// ---------------------------------------------------------------
export interface SparkText {
  title: string;
  body: string;
  model: string;
}

/** Las versiones del prompt del gancho que se pueden elegir con app_config.spark_prompt_version. */
export const SPARK_PROMPT_VERSIONS = [SPARK_VERSION, SPARK_V2_VERSION] as const;
export type SparkPromptVersion = typeof SPARK_PROMPT_VERSIONS[number];
/** La de producción desde la auditoría del 31/12/2026 (P1): la idea en una frase más un ejemplo. */
export const DEFAULT_SPARK_PROMPT: SparkPromptVersion = SPARK_V2_VERSION;

export function isSparkPromptVersion(value: unknown): value is SparkPromptVersion {
  return (SPARK_PROMPT_VERSIONS as readonly unknown[]).includes(value);
}

export function sparkRequest(
  a: ConceptBrief,
  b: ConceptBrief,
  profiles: string[],
  userId: string | null,
  project: ProjectBrief | null = null,
  version: SparkPromptVersion = DEFAULT_SPARK_PROMPT,
): CompletionRequest {
  const v1 = version === SPARK_VERSION;
  const base = v1 ? SPARK_SYSTEM : SPARK_V2_SYSTEM;
  return {
    feature: "spark",
    userId,
    tier: "fast",
    promptVersion: project ? (v1 ? SPARK_PROJECT_VERSION : SPARK_V2_PROJECT_VERSION) : version,
    // El prompt base se cachea igual; el bloque del proyecto va aparte.
    system: project ? [{ text: base, cache: true }, { text: v1 ? SPARK_PROJECT_SYSTEM : SPARK_V2_PROJECT_SYSTEM }] : [{ text: base, cache: true }],
    messages: [{ role: "user", content: v1 ? sparkUserText(a, b, profiles, project) : sparkV2UserText(a, b, profiles, project) }],
    maxTokens: 600,
    jsonSchema: SPARK_SCHEMA as unknown as Record<string, unknown>,
    local: { kind: "spark", a, b, project },
  };
}

/** Valida y limpia la respuesta del modelo. Si no sirve (vacía o moderada), lanza para reintentar o caer al respaldo. */
export async function checkSparkJson(json: unknown, a: ConceptBrief, b: ConceptBrief): Promise<{ title: string; body: string }> {
  const value = json as { title?: string; body?: string } | null;
  const title = clip(value?.title?.trim() || `${a.title} × ${b.title}`, 80);
  const body = clip(value?.body?.trim() ?? "", 600);
  if (!body) throw new AIError("retryable", "gancho vacío");
  const check = await moderate(`${title} ${body}`);
  logModeration("spark", "output", check);
  if (check.flagged) throw new AIError("fatal", "moderated");
  return { title, body };
}

/**
 * Escribe el texto del gancho. Con `localFallback`, si la IA falla, usa la plantilla local
 * (para que Hoy nunca quede vacía); sin él, el error sube y la función devuelve el crédito.
 */
export async function writeSpark(
  a: ConceptBrief,
  b: ConceptBrief,
  profiles: string[],
  userId: string | null,
  opts: { localFallback?: boolean; project?: ProjectBrief | null; version?: SparkPromptVersion } = {},
): Promise<SparkText> {
  try {
    const result = await gateway().complete(sparkRequest(a, b, profiles, userId, opts.project ?? null, opts.version));
    return { ...(await checkSparkJson(result.json, a, b)), model: result.model };
  } catch (error) {
    if (!opts.localFallback) throw error;
    console.warn(JSON.stringify({ fn: "spark", level: "warn", fallback: "local", error: String(error).slice(0, 200) }));
    return { ...localSpark(a, b, opts.project ?? null), model: "local" };
  }
}

export function sparkBatchItem(
  customId: string,
  a: ConceptBrief,
  b: ConceptBrief,
  profiles: string[],
  userId: string,
  version: SparkPromptVersion = DEFAULT_SPARK_PROMPT,
): BatchItem {
  return { customId, request: sparkRequest(a, b, profiles, userId, null, version) };
}

// ---------------------------------------------------------------
// Resumen incremental del planificador
// ---------------------------------------------------------------
export async function summarizeThread(
  previous: string | null,
  messages: Array<{ role: string; content: string }>,
  userId: string,
  method: "free" | "disney" = "free",
): Promise<string> {
  const transcript = messages.map((m) => `${m.role === "user" ? "Persona" : "Planificador"}: ${m.content}`).join("\n\n");
  const result = await gateway().complete({
    feature: "planner_summary",
    userId,
    tier: "fast",
    promptVersion: method === "disney" ? SUMMARY_DISNEY_VERSION : SUMMARY_VERSION,
    system: [{ text: method === "disney" ? SUMMARY_DISNEY_SYSTEM : SUMMARY_SYSTEM }],
    messages: [{
      role: "user",
      content: [
        previous ? `Resumen anterior:\n${previous}` : "No hay resumen anterior.",
        "<mensajes>",
        transcript,
        "</mensajes>",
        "Escribí el resumen actualizado.",
      ].join("\n"),
    }],
    maxTokens: 600,
    local: { kind: "summary", previous, messages },
  });
  return clip(result.text, 3000);
}

// ---------------------------------------------------------------
// Temas puente
// ---------------------------------------------------------------
export interface BridgeTopic {
  title: string;
  why: string;
}

export interface BridgeSuggestion {
  topics: BridgeTopic[];
  model: string;
  promptVersion: string;
}

// Un link, un dominio web, un mail o una referencia bibliográfica: nunca se muestra (plan.md §4, temas puente).
const LINK = /(?:https?:\/\/|www\.|\b[a-z0-9-]+\.(?:com|org|net|io|edu|gov|info|co|ar|es|uk|ai|dev|app|me)\b|@|\bdoi\b|\bisbn\b)/i;
// Forma de obra y no de tema: subtítulo con dos puntos, un año, o las palabras libro, artículo, paper, autor, curso.
const WORK = /:|\b(1[5-9]|20)\d\d\b|\b(libro|book|articulo|article|paper|autor|author|curso|course|podcast|documental|documentary)s?\b/;

/**
 * Valida y limpia la respuesta del modelo: solo temas, de 2 a 3. Descarta los que traen links u obras,
 * los repetidos, los que son solo uno de los dos dominios y los moderados. Si no quedan 2, lanza.
 */
export async function checkBridgeTopics(json: unknown, domainNames: string[]): Promise<BridgeTopic[]> {
  const raw = (json as { topics?: Array<{ title?: unknown; why?: unknown }> } | null)?.topics;
  const domains = new Set(domainNames.map(foldText));
  const seen = new Set<string>();
  const topics: BridgeTopic[] = [];
  for (const item of Array.isArray(raw) ? raw : []) {
    if (topics.length === 3) break;
    if (typeof item?.title !== "string" || typeof item?.why !== "string") continue;
    const title = item.title.replace(/\s+/g, " ").trim().replace(/^["'«“‘]+|["'»”’.]+$/gu, "").trim();
    const why = clip(item.why, 160);
    if (!title || title.length > 60 || !why) continue;
    if (LINK.test(title) || LINK.test(why) || WORK.test(foldText(title))) continue;
    const key = foldText(title);
    if (seen.has(key) || domains.has(key)) continue;
    const check = await moderate(`${title} ${why}`);
    logModeration("bridge_topics", "output", check);
    if (check.flagged) continue;
    seen.add(key);
    topics.push({ title: clip(title, 40), why });
  }
  if (topics.length < 2) throw new AIError("fatal", "bridge_topics_invalid");
  return topics;
}

/** Pide los temas puente (bridge.v1) y los valida. Los errores suben: la función devuelve el cupo si corresponde. */
export async function suggestBridgeTopics(input: BridgeInput, userId: string, ai: AIGateway = gateway()): Promise<BridgeSuggestion> {
  const result = await ai.complete({
    feature: "bridge_topics",
    userId,
    tier: "fast",
    promptVersion: BRIDGE_VERSION,
    system: [{ text: BRIDGE_SYSTEM, cache: true }],
    messages: [{ role: "user", content: bridgeUserText(input) }],
    maxTokens: 500,
    jsonSchema: BRIDGE_SCHEMA as unknown as Record<string, unknown>,
    local: { kind: "bridge", a: { slug: input.a.slug, name: input.a.name }, b: { slug: input.b.slug, name: input.b.name }, locale: input.locale },
  });
  const topics = await checkBridgeTopics(result.json, [input.a.name, input.b.name]);
  return { topics, model: result.model, promptVersion: BRIDGE_VERSION };
}

// ---------------------------------------------------------------
// Resumen semanal (paso 102)
// ---------------------------------------------------------------
export interface WeeklyAnswers {
  id: string;
  insight: string;
  idea: string;
  pieces: string;
  distinct: string;
}

export interface WeeklySummaryContent {
  sparks: WeeklyAnswers[];
  recommendation: { id: string; reasons: string[] };
}

export interface WeeklySummaryResult extends WeeklySummaryContent {
  model: string;
  promptVersion: string;
}

// Un puntaje con forma de número: "8/10", "7 de 10", "90%", estrellas. El resumen compara con palabras.
const SCORE = /\b\d+(?:[.,]\d+)?\s*(?:\/|de|out of)\s*\d+\b|\d+\s*%|★|⭐/i;

/**
 * Valida y limpia la respuesta del modelo: una entrada por gancho de la lista (en su orden), las cuatro respuestas
 * sin puntajes, y una recomendación que sea uno de esos ganchos con 2 o 3 razones. Si no alcanza, lanza.
 */
export async function checkWeeklySummary(json: unknown, sparkIds: string[]): Promise<WeeklySummaryContent> {
  const raw = json as { sparks?: unknown; recommendation?: { id?: unknown; reasons?: unknown } } | null;
  const answer = (value: unknown) => typeof value === "string" && !SCORE.test(value) ? clip(value, 200) : "";
  const byId = new Map<string, WeeklyAnswers>();
  for (const item of Array.isArray(raw?.sparks) ? raw.sparks as Array<Record<string, unknown>> : []) {
    if (typeof item?.id !== "string" || !sparkIds.includes(item.id) || byId.has(item.id)) continue;
    const entry = { id: item.id, insight: answer(item.insight), idea: answer(item.idea), pieces: answer(item.pieces), distinct: answer(item.distinct) };
    if (!entry.insight || !entry.idea || !entry.pieces || !entry.distinct) continue;
    byId.set(item.id, entry);
  }
  const sparks = sparkIds.map((id) => byId.get(id)).filter((e): e is WeeklyAnswers => !!e);
  const recommended = typeof raw?.recommendation?.id === "string" ? raw.recommendation.id : "";
  const reasons = (Array.isArray(raw?.recommendation?.reasons) ? raw.recommendation.reasons : [])
    .map(answer).filter(Boolean).slice(0, 3);
  if (sparks.length < 2 || !byId.has(recommended) || reasons.length < 2) throw new AIError("fatal", "weekly_summary_invalid");
  const check = await moderate([...sparks.flatMap((e) => [e.insight, e.idea, e.pieces, e.distinct]), ...reasons].join(" "));
  logModeration("weekly_summary", "output", check);
  if (check.flagged) throw new AIError("fatal", "weekly_summary_moderated");
  return { sparks, recommendation: { id: recommended, reasons } };
}

/** Pide el resumen semanal (weekly.v1) y lo valida. Los errores suben: la función devuelve el cupo si corresponde. */
export async function summarizeWeek(input: WeeklyInput, userId: string, ai: AIGateway = gateway()): Promise<WeeklySummaryResult> {
  const result = await ai.complete({
    feature: "weekly_summary",
    userId,
    tier: "fast",
    promptVersion: WEEKLY_VERSION,
    system: [{ text: WEEKLY_SYSTEM, cache: true }],
    messages: [{ role: "user", content: weeklyUserText(input) }],
    maxTokens: 1500,
    jsonSchema: WEEKLY_SCHEMA as unknown as Record<string, unknown>,
    local: { kind: "weekly", sparks: input.sparks.map((s) => ({ id: s.id, title: s.title })), principles: input.principles, locale: input.locale },
  });
  const content = await checkWeeklySummary(result.json, input.sparks.map((s) => s.id));
  return { ...content, model: result.model, promptVersion: WEEKLY_VERSION };
}
