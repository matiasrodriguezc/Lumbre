-- Auditoría del 31/12/2026 (G4 y G5): avisos del gancho que rotan, "volver sin culpa" y una semana liviana.
--
-- G4. La push diaria era siempre igual. Ahora rota entre varios textos con la voz del cuervo y usa como pista el nombre
--     de la categoría de uno de los dos hallazgos (nunca el contenido). Para saber si se abrió no hace falta nada
--     nuevo: un gancho diario avisado (sparks.notified_at) que sigue `pending` no se abrió. Con 5 avisos seguidos sin
--     abrir, los días siguientes no se avisa y sale como mucho una push semanal de "volver sin culpa"
--     (profiles.comeback_push_at). Abrir un gancho corta la racha y vuelve el aviso diario.
-- G5. El resumen semanal solo llegaba a quien guardó 2 ganchos en la semana. Quien no abrió ningún gancho en 7 días
--     recibe el domingo una push liviana, sin IA: cuántos ganchos se hicieron y siguen esperando. Comparte la marca
--     semanal con el resumen (weekly_summary_notices) y con "volver sin culpa" (comeback_push_at): una sola por semana.
-- Flags del servidor: push_rotation_enabled, push_quiet_after (0 apaga el modo semanal) y weekly_nudge_enabled.

alter table public.profiles add column comeback_push_at timestamptz;
comment on column public.profiles.comeback_push_at is
  'Última push de "volver sin culpa" o de la semana liviana. Con 5 avisos sin abrir sale como mucho una cada 7 días.';

insert into public.app_config (key, value, description) values
  ('push_rotation_enabled', 'true', 'Push diaria con textos que rotan y la categoría como pista. En false, el texto fijo de antes.'),
  ('push_quiet_after', '5', 'Avisos diarios seguidos sin abrir después de los cuales solo sale "volver sin culpa", una vez por semana. 0 lo apaga.'),
  ('weekly_nudge_enabled', 'true', 'Push liviana del domingo (sin IA) para quien no abrió ningún gancho en 7 días.')
on conflict (key) do nothing;

-- ---------------------------------------------------------------
-- Push diaria: con la pista de la categoría y los últimos avisos
-- ---------------------------------------------------------------
-- recent_statuses: los estados de los 5 diarios anteriores ya avisados, del más nuevo al más viejo.
drop function public.due_spark_pushes(int);
create function public.due_spark_pushes(p_limit int default 500)
returns table (
  spark_id uuid,
  user_id uuid,
  spark_hour time,
  locale text,
  category_name text,
  recent_statuses text[],
  comeback_push_at timestamptz
)
language sql
stable
security definer
set search_path = ''
as $$
  select s.id, s.user_id, p.spark_hour, p.locale, c.name,
         coalesce((select array_agg(r.status order by r.scheduled_for desc)
                     from (select prev.status, prev.scheduled_for
                             from public.sparks prev
                            where prev.user_id = s.user_id
                              and prev.mode = 'daily'
                              and prev.notified_at is not null
                              and prev.scheduled_for < s.scheduled_for
                            order by prev.scheduled_for desc
                            limit 5) r), '{}'),
         p.comeback_push_at
  from public.sparks s
  join public.profiles p on p.id = s.user_id
  left join public.concepts k on k.id = s.concept_lo
  left join public.categories c on c.id = k.category_id
  where s.mode = 'daily'
    and s.status = 'pending'
    and s.notified_at is null
    and s.scheduled_for = (now() at time zone p.timezone)::date
    and (now() at time zone p.timezone)::time >= p.spark_hour
  order by s.created_at
  limit p_limit;
$$;

revoke execute on function public.due_spark_pushes(int) from public, anon, authenticated;
grant execute on function public.due_spark_pushes(int) to service_role;

-- Toma la push semanal de "volver sin culpa": true si en los últimos p_days días no salió otra (ni la semana liviana).
-- Un solo update condicional: dos corridas de send-pushes que se pisan no mandan dos.
create function public.claim_comeback_push(p_user uuid, p_days int default 7)
returns boolean
language sql
volatile
security definer
set search_path = ''
as $$
  with claimed as (
    update public.profiles
       set comeback_push_at = now()
     where id = p_user
       and (comeback_push_at is null or comeback_push_at < now() - make_interval(days => p_days))
    returning 1
  )
  select exists (select 1 from claimed);
$$;

revoke execute on function public.claim_comeback_push(uuid, int) from public, anon, authenticated;
grant execute on function public.claim_comeback_push(uuid, int) to service_role;

-- ---------------------------------------------------------------
-- Semana liviana (G5)
-- ---------------------------------------------------------------
-- A quién mandarle la push liviana del domingo: tiene el flag weekly_summary, no es invitado, ya pasó su hora del
-- gancho, en los últimos 7 días se le hizo al menos un gancho y no abrió ninguno (siguen todos `pending`), no se le
-- mandó nada semanal esta semana y no recibió "volver sin culpa" en los últimos 6 días. Sin IA: solo la cantidad.
create function public.due_weekly_nudge_pushes(p_limit int default 500)
returns table (user_id uuid, week_of date, locale text, waiting int)
language sql
stable
security definer
set search_path = ''
as $$
  select p.id, (now() at time zone p.timezone)::date, p.locale, w.waiting
  from public.profiles p
  join auth.users u on u.id = p.id
  cross join lateral (
    select count(*)::int as waiting
      from public.sparks s
     where s.user_id = p.id and s.created_at >= now() - interval '7 days'
  ) w
  where p.weekly_summary_since is not null
    and not coalesce(u.is_anonymous, false)
    and extract(dow from (now() at time zone p.timezone)) = 0
    and (now() at time zone p.timezone)::time >= p.spark_hour
    and w.waiting > 0
    and not exists (
      select 1 from public.sparks s
       where s.user_id = p.id and s.created_at >= now() - interval '7 days' and s.status <> 'pending'
    )
    and not exists (
      select 1 from public.weekly_summary_notices n
       where n.user_id = p.id and n.week_of = (now() at time zone p.timezone)::date
    )
    and (p.comeback_push_at is null or p.comeback_push_at < now() - interval '6 days')
  limit p_limit;
$$;

revoke execute on function public.due_weekly_nudge_pushes(int) from public, anon, authenticated;
grant execute on function public.due_weekly_nudge_pushes(int) to service_role;
