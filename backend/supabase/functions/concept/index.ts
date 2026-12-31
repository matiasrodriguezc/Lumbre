// POST /concept — corrige el principio de un hallazgo y recalcula su embedding (auditoría del 31/12/2026, P5).
//
// El principio es lo que el gancho usa para cruzar (conceptEmbeddingText: principio + tesis). Si la conceptualización
// lo entendió mal, falla todo lo que sale de ese hallazgo (D19). La persona lo corrige desde el detalle del hallazgo.
//
// - Con el JWT del usuario (RLS: solo sus hallazgos) y además filtrado por user_id. Un id ajeno o inexistente: 404.
// - El principio va de 1 a 600 caracteres (como la tesis y lo que deja la conceptualización). Vacío lo borra: el
//   hallazgo vuelve a cruzarse solo por la tesis.
// - Recalcular el embedding llama al modelo de embeddings: pasa por consume_credit() con el cupo `concept_edit`
//   (30 por día en todos los planes). Sin cupo: 429 quota_exceeded y no se guarda nada. Si el embedding falla, el
//   principio queda guardado, se devuelve el cupo y /process lo recalcula (el trigger de la base dejó el vector en null).
// - Los logs no llevan el texto.

import { requireDeviceIntegrity } from "../_shared/attest/guard.ts";
import { CONCEPT_COLUMNS, embedConcepts } from "../_shared/data.ts";
import { ApiError, describeError, handler, json, readJson } from "../_shared/http.ts";
import { admin, consumeCredit, dbError, refundCredit, requireUser } from "../_shared/supabase.ts";
import { UUID } from "../_shared/text.ts";

/** El mismo tope que la tesis y que el principio que deja la conceptualización (tasks.ts). */
export const PRINCIPLE_MAX = 600;

Deno.serve(handler("concept", async (req) => {
  const user = await requireUser(req);
  await requireDeviceIntegrity(req, "concept", user.id);
  const body = await readJson<{ concept_id?: unknown; principle?: unknown }>(req);
  if (typeof body.concept_id !== "string" || !UUID.test(body.concept_id)) throw new ApiError("invalid_request");
  if (typeof body.principle !== "string") throw new ApiError("invalid_request");
  const principle = body.principle.replace(/\s+/g, " ").trim() || null;
  if (principle && principle.length > PRINCIPLE_MAX) throw new ApiError("invalid_request");
  const conceptId = body.concept_id;

  if (!(await consumeCredit(user.id, "concept_edit"))) throw new ApiError("quota_exceeded");

  const { data: rows, error } = await user.client.from("concepts").update({ principle })
    .eq("id", conceptId).eq("user_id", user.id)
    .select("id,user_id,title,thesis,principle,distilled,source_type");
  if (error) {
    await refundCredit(user.id, "concept_edit");
    throw dbError(error);
  }
  if (!rows?.length) {
    await refundCredit(user.id, "concept_edit");
    throw new ApiError("not_found");
  }

  let embedded = true;
  try {
    await embedConcepts(admin(), rows, user.id);
  } catch (error) {
    embedded = false;
    await refundCredit(user.id, "concept_edit");
    console.warn(JSON.stringify({ fn: "concept", level: "warn", embed: "deferred", error: describeError(error) }));
  }

  const { data: concept, error: loadError } = await admin().from("concepts").select(CONCEPT_COLUMNS).eq("id", conceptId).single();
  if (loadError) throw dbError(loadError);
  return json({ concept, embedded });
}));
