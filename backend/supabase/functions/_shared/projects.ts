// Proyectos en la mira (paso 99, plan.md §3): el proyecto que orienta el gancho, el vector de su problema,
// el experimento del par (project_pair) y el par cercano-lejano.

import { configValue } from "../_web/abuse.ts";
import { gateway } from "./ai/gateway.ts";
import { toPgVector } from "./ai/embeddings.ts";
import type { ProjectBrief } from "./ai/types.ts";
import { admin, dbError, rpc } from "./supabase.ts";
import { asPromptData, fnv1a } from "./text.ts";
import type { PickedPair } from "./sparks.ts";

export interface AimedProject {
  id: string;
  name: string;
  problem: string;
  audience: string | null;
  constraints: string | null;
  problem_embedding_model: string | null;
  problem_embedded_text: string | null;
}

export type PairStrategy = "near_far" | "band";

const PROJECT_COLUMNS = "id,name,problem,audience,constraints,problem_embedding_model,problem_embedded_text";

/** El proyecto en la mira, salvo que el flag del servidor esté apagado o la persona eligió "Libre por hoy". */
export async function aimedProject(userId: string, localDate: string | null): Promise<AimedProject | null> {
  if ((await configValue<boolean>("project_aim_enabled", true)) !== true) return null;
  if (localDate) {
    const { data: profile } = await admin().from("profiles").select("aim_skip_date").eq("id", userId).maybeSingle();
    if (profile?.aim_skip_date === localDate) return null;
  }
  const { data, error } = await admin().from("projects").select(PROJECT_COLUMNS)
    .eq("user_id", userId).not("aimed_at", "is", null).not("problem", "is", null).maybeSingle();
  if (error) throw dbError(error);
  return (data as AimedProject | null) ?? null;
}

/** Un proyecto de la persona, con problema (para "Estoy trabado"). */
export async function ownProject(userId: string, id: string): Promise<AimedProject | null> {
  const { data, error } = await admin().from("projects").select(PROJECT_COLUMNS)
    .eq("user_id", userId).eq("id", id).not("problem", "is", null).maybeSingle();
  if (error) throw dbError(error);
  return (data as AimedProject | null) ?? null;
}

export function problemText(p: Pick<AimedProject, "problem" | "audience" | "constraints">): string {
  return [p.problem, p.audience, p.constraints].map((t) => t?.trim()).filter(Boolean).join(". ");
}

/** Embebe el problema si cambió el texto o el modelo. */
export async function ensureProblemEmbedding(project: AimedProject, userId: string): Promise<void> {
  const text = problemText(project);
  const model = gateway().embeddingModel;
  if (project.problem_embedded_text === text && project.problem_embedding_model === model) return;
  const [vector] = await gateway().embed([text], { feature: "embed", userId, inputType: "query" });
  const { error } = await admin().from("projects").update({
    problem_embedding: toPgVector(vector),
    problem_embedding_model: model,
    problem_embedded_text: text,
  }).eq("id", project.id);
  if (error) throw dbError(error);
  project.problem_embedded_text = text;
  project.problem_embedding_model = model;
}

/** Experimento project_pair: mitad de las personas con el par cercano-lejano y mitad con dos ramitas de la banda. */
export function pairStrategy(userId: string): PairStrategy {
  return fnv1a(`project_pair:${userId}`) % 2 === 0 ? "near_far" : "band";
}

/** Una ramita cercana al problema y una lejana. Null si no hay par: el que llama cae al emparejamiento normal. */
export async function pickProjectPair(
  userId: string,
  project: AimedProject,
  mode: "daily" | "extra",
  farShift = 0,
): Promise<PickedPair | null> {
  await ensureProblemEmbedding(project, userId);
  const rows = await rpc<PickedPair[]>(admin(), "pick_project_pair", {
    p_user: userId,
    p_project: project.id,
    p_exclude_daily: mode !== "daily",
    p_far_shift: farShift,
  });
  return rows[0] ?? null;
}

/** Lo que va al prompt: datos de la persona, sin < ni >. */
export function projectBrief(project: AimedProject): ProjectBrief {
  return {
    name: asPromptData(project.name),
    problem: asPromptData(project.problem),
    audience: project.audience ? asPromptData(project.audience) : null,
    constraints: project.constraints ? asPromptData(project.constraints) : null,
  };
}

/** Anota para qué proyecto se hizo el gancho y qué par recibió. */
export async function markAimed(sparkId: string, projectId: string, strategy: PairStrategy | null): Promise<void> {
  const { error } = await admin().from("sparks").update({ aimed_project_id: projectId, pair_strategy: strategy }).eq("id", sparkId);
  if (error) throw dbError(error);
}
