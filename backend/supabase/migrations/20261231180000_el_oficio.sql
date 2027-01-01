-- El oficio, por niveles (flag craft_levels en la app; decidido el 2026-12-31, U2 de docs/diseno-app.md): lecciones
-- cortas sobre el oficio de las ideas que se abren haciendo, no con el tiempo. Las lecciones viven en la app (copy.json);
-- acá solo está lo que la persona ya hizo, contado sin IA y sin texto suyo:
--
-- - discoveries: hallazgos en su Colección (listos o borradores).
-- - hooks_opened: ganchos que ya abrió (todo lo que no sigue pendiente).
-- - hooks_saved / hooks_let_go: ganchos guardados y soltados con "No me sirve".
-- - planned_ideas: ideas con plan (la misma regla que planned_ideas_count()).
-- - picks: ideas con "¡Picó!" (el seguimiento contestado con done), una por gancho.
-- - principles: cuántos principios propios escribió.
--
-- security invoker con auth.uid(): RLS deja contar solo lo propio.

create function public.craft_progress()
returns table (
  discoveries int,
  hooks_opened int,
  hooks_saved int,
  hooks_let_go int,
  planned_ideas int,
  picks int,
  principles int
)
language sql
stable
security invoker
set search_path = ''
as $$
  with me as (select (select auth.uid()) as id)
  select
    (select count(*)::int from public.concepts c where c.user_id = me.id),
    (select count(*)::int from public.sparks s where s.user_id = me.id and s.status <> 'pending'),
    (select count(*)::int from public.sparks s where s.user_id = me.id and s.status = 'saved'),
    (select count(*)::int from public.sparks s where s.user_id = me.id and s.status = 'discarded'),
    (select count(*)::int
       from public.sparks s
      where s.user_id = me.id
        and s.status = 'saved'
        and exists (
          select 1
            from public.planner_threads t
            join public.planner_messages m on m.thread_id = t.id
           where t.spark_id = s.id and m.role = 'assistant'
        )),
    (select count(distinct f.spark_id)::int from public.idea_followups f where f.user_id = me.id and f.answer = 'done'),
    (select coalesce(cardinality(p.principles), 0) from public.profiles p where p.id = me.id)
  from me
  where me.id is not null;
$$;

comment on function public.craft_progress() is
  'El oficio: lo que la persona ya hizo (hallazgos, ganchos abiertos, guardados y soltados, ideas con plan, ¡Picó! y principios), para abrir las lecciones.';

revoke execute on function public.craft_progress() from public, anon;
grant execute on function public.craft_progress() to authenticated;
