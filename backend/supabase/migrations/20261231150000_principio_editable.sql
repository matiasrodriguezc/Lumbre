-- El principio del hallazgo se puede corregir (auditoría del 31/12/2026, P5; D19).
--
-- El principio es lo que el gancho usa para cruzar: el embedding de un hallazgo conceptualizado sale de
-- "principio + tesis" (conceptEmbeddingText en functions/_shared/data.ts). Si la conceptualización lo entendió mal,
-- todo lo que sale de ese hallazgo falla. La persona lo corrige desde el detalle del hallazgo con POST /concept, que
-- lo guarda con su JWT y recalcula el embedding en el momento.
--
-- - Mismo tope que la tesis y que lo que deja la conceptualización: de 1 a 600 caracteres (o null: sin principio).
--   `not valid`: rige para lo que se escriba desde ahora sin revisar lo viejo.
-- - Cada uno puede actualizar el principio de sus hallazgos (RLS de concepts: solo los propios), como ya podía con
--   el título y la tesis.
-- - Si cambia el texto que se embebe (tesis, principio, o el título de un hallazgo que nació de un gancho), el
--   embedding queda en null: /concept lo recalcula enseguida y, si no, /process en la próxima corrida. Antes una tesis
--   editada seguía cruzándose con el vector viejo.
-- - Recalcularlo llama al modelo de embeddings: cupo `concept_edit`, 30 por día en todos los planes.

alter table public.concepts
  add constraint concepts_principle_length check (principle is null or char_length(principle) between 1 and 600) not valid;

grant update (principle) on public.concepts to authenticated;

create function public.reset_concept_embedding()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if new.thesis is distinct from old.thesis
     or new.principle is distinct from old.principle
     or (new.source_type = 'spark' and new.title is distinct from old.title) then
    new.embedding := null;
    new.embedding_model := null;
  end if;
  return new;
end;
$$;

create trigger concepts_reset_embedding
  before update of thesis, principle, title on public.concepts
  for each row execute function public.reset_concept_embedding();

alter table public.plan_limits drop constraint plan_limits_kind_check;
alter table public.plan_limits
  add constraint plan_limits_kind_check
  check (kind in ('capture', 'distill', 'spark_extra', 'planner', 'planner_deep', 'projects', 'import', 'bridge_topics',
                  'weekly_summary', 'stuck', 'aim_change', 'first_retry', 'concept_edit'));

insert into public.plan_limits (plan, kind, period, max_count) values
  ('guest', 'concept_edit', 'day', 30),
  ('free', 'concept_edit', 'day', 30),
  ('pro', 'concept_edit', 'day', 30)
on conflict (plan, kind, period) do update set max_count = excluded.max_count;
