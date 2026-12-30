-- Resumen semanal con elección y seguimiento (paso 102, plan.md §4 versión 1.1, flag weekly_summary).
--
-- Decidido el 2026-12-30:
-- - El resumen compara las chispas guardadas de la semana con cuatro preguntas del oficio y recomienda cuál seguir,
--   con razones y sin puntajes. Free y Pro. Llega el domingo a la hora de la chispa (push y tarjeta en Hoy hasta el
--   sábado), y solo si en la semana se guardaron al menos 2 chispas.
-- - El seguimiento no usa IA: pregunta "¿hiciste algo con esto?" a los 7 y a los 21 días de la primera respuesta del
--   planificador. Si ninguna de las dos tiene respuesta, no vuelve a preguntar por esa idea. Las respuestas van a
--   PostHog (idea_followup_answered) y alimentan la métrica de plan.md §13.
--
-- Cómo:
-- - sparks.saved_at: cuándo se guardó cada chispa (las ya guardadas toman su created_at).
-- - El resumen se genera cuando la app lo pide (Edge Function weekly-summary), una vez por semana: la fila de
--   weekly_summaries es única por (usuario, domingo) y el cupo `weekly_summary` (1 por día, free y pro) hace que la
--   llamada pase por consume_credit() como toda llamada de IA. Los invitados no tienen fila: no tienen resumen.
-- - Las push (resumen y seguimiento) solo van a quien tiene el flag prendido: la Edge Function marca
--   profiles.weekly_summary_since la primera vez que la app con el flag la llama.
-- - idea_followups: dos filas por idea con plan, creadas por trigger con la primera respuesta del planificador.
--   La app lee la suya (RLS) con pending_followup() y responde con answer_followup().

-- ---------------------------------------------------------------
-- Cuándo se guardó cada chispa
-- ---------------------------------------------------------------
alter table public.sparks add column saved_at timestamptz;
update public.sparks set saved_at = created_at where status = 'saved';

create function public.stamp_spark_saved()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if new.status = 'saved' and (tg_op = 'INSERT' or old.status is distinct from 'saved') then
    new.saved_at := now();
  end if;
  return new;
end;
$$;

create trigger sparks_stamp_saved
  before insert or update of status on public.sparks
  for each row execute function public.stamp_spark_saved();

create index sparks_user_saved_idx on public.sparks (user_id, saved_at desc) where status = 'saved';

-- ---------------------------------------------------------------
-- Quién tiene el flag (para las push)
-- ---------------------------------------------------------------
alter table public.profiles add column weekly_summary_since timestamptz;
comment on column public.profiles.weekly_summary_since is
  'Primera vez que la app con el flag weekly_summary pidió el resumen. Sin esto no hay push de resumen ni de seguimiento.';

-- ---------------------------------------------------------------
-- Cupo: una llamada a la IA por día como mucho (la fila única por semana es el techo real)
-- ---------------------------------------------------------------
alter table public.plan_limits drop constraint plan_limits_kind_check;
alter table public.plan_limits
  add constraint plan_limits_kind_check
  check (kind in ('capture', 'distill', 'spark_extra', 'planner', 'planner_deep', 'projects', 'import', 'bridge_topics',
                  'weekly_summary'));

insert into public.plan_limits (plan, kind, period, max_count) values
  ('free', 'weekly_summary', 'day', 1),
  ('pro', 'weekly_summary', 'day', 1);

-- ---------------------------------------------------------------
-- Resúmenes
-- ---------------------------------------------------------------
create table public.weekly_summaries (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users on delete cascade,
  -- El domingo (en la zona del usuario) que cierra la semana.
  week_of date not null check (extract(dow from week_of) = 0),
  spark_ids uuid[] not null check (cardinality(spark_ids) between 2 and 7),
  recommended_spark_id uuid not null,
  -- { "sparks": [{ "id", "insight", "idea", "pieces", "distinct" }], "recommendation": { "id", "reasons": [...] } }.
  -- Validado en la Edge Function: sin puntajes, solo chispas de la lista.
  content jsonb not null check (jsonb_typeof(content) = 'object'),
  locale text not null check (locale in ('es', 'en')),
  prompt_version text not null,
  model text not null,
  created_at timestamptz not null default now(),
  unique (user_id, week_of),
  check (recommended_spark_id = any (spark_ids))
);

comment on table public.weekly_summaries is
  'Resumen semanal: preguntas del oficio para las chispas guardadas de la semana y cuál seguir. Solo service role.';

alter table public.weekly_summaries enable row level security;
revoke all on public.weekly_summaries from anon, authenticated;

-- Push del resumen ya mandadas (una por usuario y domingo).
create table public.weekly_summary_notices (
  user_id uuid not null references auth.users on delete cascade,
  week_of date not null,
  notified_at timestamptz not null default now(),
  primary key (user_id, week_of)
);

alter table public.weekly_summary_notices enable row level security;
revoke all on public.weekly_summary_notices from anon, authenticated;

-- El domingo de la semana en curso en la zona del usuario: hoy si es domingo; si no, el último que pasó.
create function public.weekly_summary_week(p_user uuid)
returns date
language sql
stable
security definer
set search_path = ''
as $$
  select (now() at time zone p.timezone)::date - extract(dow from (now() at time zone p.timezone))::int
  from public.profiles p
  where p.id = p_user;
$$;

-- Las chispas guardadas en los 7 días que terminan ese domingo (zona del usuario), las más recientes primero, hasta 7.
create function public.weekly_summary_sparks(p_user uuid, p_week_of date)
returns table (id uuid, title text, body text, saved_at timestamptz)
language sql
stable
security definer
set search_path = ''
as $$
  select s.id, coalesce(s.title, ''), coalesce(s.body, ''), s.saved_at
  from public.sparks s
  join public.profiles p on p.id = s.user_id
  where s.user_id = p_user
    and s.status = 'saved'
    and s.saved_at >= ((p_week_of - 6)::timestamp at time zone p.timezone)
    and s.saved_at < ((p_week_of + 1)::timestamp at time zone p.timezone)
  order by s.saved_at desc
  limit 7;
$$;

-- A quién mandarle la push del resumen ahora: es domingo y ya pasó su hora de la chispa, tiene el flag y el
-- consentimiento de IA, no es invitado, guardó al menos 2 chispas en la semana y todavía no se le avisó.
create function public.due_weekly_summary_pushes(p_limit int default 500)
returns table (user_id uuid, week_of date, locale text)
language sql
stable
security definer
set search_path = ''
as $$
  select p.id, (now() at time zone p.timezone)::date, p.locale
  from public.profiles p
  join auth.users u on u.id = p.id
  where p.weekly_summary_since is not null
    and p.ai_consent_at is not null
    and not coalesce(u.is_anonymous, false)
    and extract(dow from (now() at time zone p.timezone)) = 0
    and (now() at time zone p.timezone)::time >= p.spark_hour
    and not exists (
      select 1 from public.weekly_summary_notices n
      where n.user_id = p.id and n.week_of = (now() at time zone p.timezone)::date
    )
    and (select count(*) from public.weekly_summary_sparks(p.id, (now() at time zone p.timezone)::date)) >= 2
  limit p_limit;
$$;

revoke execute on function public.weekly_summary_week(uuid) from public, anon, authenticated;
revoke execute on function public.weekly_summary_sparks(uuid, date) from public, anon, authenticated;
revoke execute on function public.due_weekly_summary_pushes(int) from public, anon, authenticated;
grant execute on function public.weekly_summary_week(uuid) to service_role;
grant execute on function public.weekly_summary_sparks(uuid, date) to service_role;
grant execute on function public.due_weekly_summary_pushes(int) to service_role;

-- ---------------------------------------------------------------
-- Seguimiento de ideas con plan
-- ---------------------------------------------------------------
create table public.idea_followups (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users on delete cascade,
  spark_id uuid not null references public.sparks (id) on delete cascade,
  attempt smallint not null check (attempt in (1, 2)),
  due_at timestamptz not null,
  notified_at timestamptz,
  answer text check (answer in ('done', 'not_yet', 'dropped')),
  answered_at timestamptz,
  created_at timestamptz not null default now(),
  unique (spark_id, attempt)
);

create index idea_followups_due_idx on public.idea_followups (due_at) where answer is null and notified_at is null;
create index idea_followups_user_idx on public.idea_followups (user_id, due_at desc);

comment on table public.idea_followups is
  'Preguntas de seguimiento ("¿hiciste algo con esto?") a los 7 y 21 días de la primera respuesta del planificador.';

alter table public.idea_followups enable row level security;
revoke all on public.idea_followups from anon, authenticated;
grant select on public.idea_followups to authenticated;
create policy "idea_followups: cada uno ve las suyas" on public.idea_followups
  for select to authenticated using (user_id = (select auth.uid()));

-- La primera respuesta del planificador en un hilo agenda las dos preguntas. Las siguientes no cambian nada.
create function public.schedule_idea_followups()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_spark uuid;
begin
  if new.role <> 'assistant' then
    return new;
  end if;
  select t.spark_id into v_spark from public.planner_threads t where t.id = new.thread_id;
  if v_spark is null then
    return new;
  end if;
  insert into public.idea_followups (user_id, spark_id, attempt, due_at)
  values (new.user_id, v_spark, 1, new.created_at + interval '7 days'),
         (new.user_id, v_spark, 2, new.created_at + interval '21 days')
  on conflict (spark_id, attempt) do nothing;
  return new;
end;
$$;

revoke execute on function public.schedule_idea_followups() from public, anon, authenticated;

create trigger planner_messages_schedule_followups
  after insert on public.planner_messages
  for each row execute function public.schedule_idea_followups();

-- La pregunta que la app muestra ahora (RLS: solo las propias): la más reciente que ya venció, sin respuesta, de una
-- chispa que sigue guardada, sin una pregunta posterior de la misma idea ya vencida, y de hace menos de 14 días.
create function public.pending_followup()
returns table (id uuid, spark_id uuid, spark_title text, attempt smallint, due_at timestamptz)
language sql
stable
security invoker
set search_path = ''
as $$
  select f.id, f.spark_id, coalesce(s.title, ''), f.attempt, f.due_at
  from public.idea_followups f
  join public.sparks s on s.id = f.spark_id
  where f.user_id = (select auth.uid())
    and f.answer is null
    and f.due_at <= now()
    and f.due_at > now() - interval '14 days'
    and s.status = 'saved'
    and not exists (
      select 1 from public.idea_followups later
      where later.spark_id = f.spark_id and later.attempt > f.attempt and later.due_at <= now()
    )
  order by f.due_at desc
  limit 1;
$$;

revoke execute on function public.pending_followup() from public, anon;
grant execute on function public.pending_followup() to authenticated;

-- Responder: "done" (hizo algo) y "dropped" (la deja) cierran la idea; "not_yet" deja la pregunta de los 21 días.
create function public.answer_followup(p_id uuid, p_answer text)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_row public.idea_followups;
begin
  if p_answer not in ('done', 'not_yet', 'dropped') then
    raise exception 'invalid_answer' using errcode = '22023';
  end if;
  update public.idea_followups
     set answer = p_answer, answered_at = now()
   where id = p_id and user_id = (select auth.uid()) and answer is null
  returning * into v_row;
  if v_row.id is null then
    return false;
  end if;
  if p_answer in ('done', 'dropped') then
    delete from public.idea_followups
     where spark_id = v_row.spark_id and attempt > v_row.attempt and answer is null;
  end if;
  perform public.track_event(v_row.user_id, 'idea_followup_answered', jsonb_build_object(
    'answer', p_answer,
    'attempt', v_row.attempt,
    'days_after_plan', case v_row.attempt when 1 then 7 else 21 end
  ));
  return true;
end;
$$;

revoke execute on function public.answer_followup(uuid, text) from public, anon;
grant execute on function public.answer_followup(uuid, text) to authenticated;

-- A quién mandarle una push de seguimiento ahora: una por usuario (la más vieja vencida), con el flag, de una chispa
-- guardada, que venció hace menos de 2 días (al prender el flag no se manda lo atrasado), sin una pregunta posterior
-- de la misma idea ya vencida y sin otra push de seguimiento en las últimas 20 horas.
create function public.due_followup_pushes(p_limit int default 500)
returns table (followup_id uuid, user_id uuid, attempt smallint, locale text)
language sql
stable
security definer
set search_path = ''
as $$
  select distinct on (f.user_id) f.id, f.user_id, f.attempt, p.locale
  from public.idea_followups f
  join public.sparks s on s.id = f.spark_id
  join public.profiles p on p.id = f.user_id
  where p.weekly_summary_since is not null
    and f.answer is null
    and f.notified_at is null
    and f.due_at <= now()
    and f.due_at > now() - interval '2 days'
    and s.status = 'saved'
    and not exists (
      select 1 from public.idea_followups later
      where later.spark_id = f.spark_id and later.attempt > f.attempt and later.due_at <= now()
    )
    and not exists (
      select 1 from public.idea_followups recent
      where recent.user_id = f.user_id and recent.notified_at > now() - interval '20 hours'
    )
  order by f.user_id, f.due_at
  limit p_limit;
$$;

revoke execute on function public.due_followup_pushes(int) from public, anon, authenticated;
grant execute on function public.due_followup_pushes(int) to service_role;
