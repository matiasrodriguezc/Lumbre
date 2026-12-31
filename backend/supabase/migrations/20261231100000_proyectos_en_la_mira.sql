-- Proyectos en la mira (paso 99, plan.md §3, decidido el 2026-12-31; reemplaza al modo problema con brief).
--
-- - Un proyecto es un problema de la persona: el problema (obligatorio en la app) y, opcional, para quién y qué no
--   se puede. Lo edita la persona; el vector del problema lo calcula el servidor la primera vez que hace falta.
-- - Un solo proyecto en la mira por usuario (aimed_at no nulo). Con uno en la mira, el gancho diario va a ese
--   proyecto, salvo el día que eligió "Libre por hoy" (profiles.aim_skip_date).
-- - pick_project_pair(): una ramita cercana al problema y una lejana de la banda de siempre. Si no encuentra par,
--   no devuelve filas y la Edge Function cae al emparejamiento normal.
-- - sparks.aimed_project_id dice para qué proyecto se hizo el gancho; pair_strategy, qué par recibió (experimento
--   project_pair: near_far o band).
-- - "Estoy trabado": cupo `stuck` (free 1 por semana; Pro, 50 por día). El invitado no tiene.
-- - Se apaga del lado del servidor con app_config.project_aim_enabled.

insert into public.app_config (key, value, description) values
  ('project_aim_enabled', 'true',
   'Flag project_aim del lado del servidor. En false, el gancho diario ignora el proyecto en la mira.')
on conflict (key) do nothing;

-- ---------------------------------------------------------------
-- El problema y la mira
-- ---------------------------------------------------------------
alter table public.projects
  add column problem text check (problem is null or char_length(problem) <= 280),
  add column audience text check (audience is null or char_length(audience) <= 140),
  add column constraints text check (constraints is null or char_length(constraints) <= 140),
  add column aimed_at timestamptz,
  add column problem_embedding extensions.vector(1024),
  add column problem_embedding_model text,
  add column problem_embedded_text text;

comment on column public.projects.problem is 'Qué quiere resolver la persona con este proyecto, en sus palabras. Va al prompt como dato.';
comment on column public.projects.aimed_at is 'No nulo: el proyecto está en la mira (uno por usuario) y orienta el gancho diario.';
comment on column public.projects.problem_embedded_text is 'El texto del que salió problem_embedding: si cambia, se vuelve a embeber.';

create unique index projects_one_aim_idx on public.projects (user_id) where aimed_at is not null;

-- La persona edita el texto; la mira se cambia con set_project_aim() y el vector solo lo escribe el servidor.
grant update (name, problem, audience, constraints) on public.projects to authenticated;

alter table public.profiles add column aim_skip_date date;
comment on column public.profiles.aim_skip_date is 'Día local con "Libre por hoy": ese día el gancho diario no va al proyecto en la mira.';

-- Con dos claves hacia projects, los embeds de PostgREST tienen que nombrar la clave:
-- project:projects!sparks_project_same_user(name) y aimed:projects!sparks_aimed_project_fkey(name).
alter table public.sparks
  add column aimed_project_id uuid constraint sparks_aimed_project_fkey references public.projects (id) on delete set null,
  add column pair_strategy text check (pair_strategy is null or pair_strategy in ('near_far', 'band'));
comment on column public.sparks.aimed_project_id is 'Proyecto para el que se hizo el gancho (en la mira o por "Estoy trabado").';
comment on column public.sparks.pair_strategy is 'Experimento project_pair: near_far (cercana al problema y lejana) o band (dos ramitas de la banda).';
create index sparks_aimed_project_idx on public.sparks (aimed_project_id) where aimed_project_id is not null;

-- ---------------------------------------------------------------
-- Crear un proyecto con su problema. Errores: not_authenticated · invalid_request · too_many_projects
-- ---------------------------------------------------------------
drop function if exists public.create_project(text);

create or replace function public.create_project(
  p_name text,
  p_problem text default null,
  p_audience text default null,
  p_constraints text default null,
  p_aim boolean default false
)
returns public.projects
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user uuid := auth.uid();
  v_name text := regexp_replace(trim(coalesce(p_name, '')), '\s+', ' ', 'g');
  v_problem text := nullif(trim(coalesce(p_problem, '')), '');
  v_audience text := nullif(trim(coalesce(p_audience, '')), '');
  v_constraints text := nullif(trim(coalesce(p_constraints, '')), '');
  v_max int;
  v_project public.projects;
begin
  if v_user is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;
  if char_length(v_name) not between 1 and 60
     or char_length(coalesce(v_problem, '')) > 280
     or char_length(coalesce(v_audience, '')) > 140
     or char_length(coalesce(v_constraints, '')) > 140 then
    raise exception 'invalid_request' using errcode = '22023';
  end if;

  -- El lock del perfil serializa dos altas simultáneas del mismo usuario.
  perform 1 from public.profiles where id = v_user for update;
  select max_count into v_max from public.plan_limits
   where plan = public.effective_plan(v_user) and kind = 'projects' and period = 'total';
  if coalesce(v_max, 0) <= (select count(*) from public.projects where user_id = v_user) then
    raise exception 'too_many_projects' using errcode = 'P0001';
  end if;

  if p_aim and v_problem is not null then
    update public.projects set aimed_at = null where user_id = v_user and aimed_at is not null;
  end if;
  insert into public.projects (user_id, name, problem, audience, constraints, aimed_at)
  values (v_user, v_name, v_problem, v_audience, v_constraints,
          case when p_aim and v_problem is not null then now() end)
  returning * into v_project;
  return v_project;
end;
$$;

revoke execute on function public.create_project(text, text, text, text, boolean) from public, anon;
grant execute on function public.create_project(text, text, text, text, boolean) to authenticated;

-- Pone un proyecto en la mira (o ninguno, con null). Solo uno con problema. Errores: not_authenticated · not_found ·
-- invalid_request (sin problema).
create or replace function public.set_project_aim(p_project uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user uuid := auth.uid();
begin
  if v_user is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;
  if p_project is not null then
    if not exists (select 1 from public.projects where id = p_project and user_id = v_user) then
      raise exception 'not_found' using errcode = 'P0002';
    end if;
    if not exists (select 1 from public.projects where id = p_project and user_id = v_user
                    and nullif(trim(coalesce(problem, '')), '') is not null) then
      raise exception 'invalid_request' using errcode = '22023';
    end if;
  end if;
  update public.projects set aimed_at = null
   where user_id = v_user and aimed_at is not null and id is distinct from p_project;
  if p_project is not null then
    update public.projects set aimed_at = coalesce(aimed_at, now()) where id = p_project and user_id = v_user;
  end if;
end;
$$;

revoke execute on function public.set_project_aim(uuid) from public, anon;
grant execute on function public.set_project_aim(uuid) to authenticated;

-- Sin problema no hay mira: si la persona borra el problema, el proyecto sale de la mira.
create or replace function public.projects_aim_needs_problem()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if nullif(trim(coalesce(new.problem, '')), '') is null then
    new.aimed_at := null;
  end if;
  return new;
end;
$$;

create trigger projects_aim_needs_problem
  before update of problem on public.projects
  for each row execute function public.projects_aim_needs_problem();

-- ---------------------------------------------------------------
-- Cupo de "Estoy trabado"
-- ---------------------------------------------------------------
alter table public.plan_limits drop constraint plan_limits_kind_check;
alter table public.plan_limits
  add constraint plan_limits_kind_check
  check (kind in ('capture', 'distill', 'spark_extra', 'planner', 'planner_deep', 'projects', 'import', 'bridge_topics',
                  'weekly_summary', 'stuck'));

insert into public.plan_limits (plan, kind, period, max_count) values
  ('free', 'stuck', 'week', 1),
  ('pro', 'stuck', 'day', 50);

-- ---------------------------------------------------------------
-- El par para un proyecto: una ramita cercana al problema y una lejana
-- ---------------------------------------------------------------
-- p_far_shift corre el centro de la banda para la ramita lejana ("Estoy trabado" la aleja más).
-- La cercana se sortea entre las 8 más parecidas al problema (descansadas primero, nunca las del diario de hoy si
-- p_exclude_daily); la lejana, entre los pares sin usar con esa cercana, los 10 más cerca del centro, pesando la novedad.
create or replace function public.pick_project_pair(
  p_user uuid,
  p_project uuid,
  p_exclude_daily boolean default false,
  p_far_shift real default 0
)
returns table (concept_lo uuid, concept_hi uuid, distance real, distance_percentile int, uses_library boolean, candidates_count int)
language plpgsql
volatile
security definer
set search_path = ''
as $$
#variable_conflict use_column
declare
  v_center real;
  v_tz text;
  v_daily uuid[] := '{}';
  v_vec extensions.vector;
  v_model text;
  v_near record;
  r record;
begin
  select least(greatest(target_distance + coalesce(p_far_shift, 0), 0.05), 0.95), timezone into v_center, v_tz
    from public.profiles where id = p_user;
  if not found then
    return;
  end if;
  select problem_embedding, problem_embedding_model into v_vec, v_model
    from public.projects where id = p_project and user_id = p_user;
  if v_vec is null then
    return;
  end if;

  if p_exclude_daily then
    select array[s.concept_lo, s.concept_hi] into v_daily
      from public.sparks s
     where s.user_id = p_user and s.mode = 'daily' and s.scheduled_for = (now() at time zone v_tz)::date;
    v_daily := coalesce(v_daily, '{}');
  end if;

  for v_near in
    select c.id
      from (
        select c.id,
               coalesce(c.last_used_at, '-infinity'::timestamptz) < now() - interval '3 days' as rested,
               c.embedding operator(extensions.<=>) v_vec as gap
          from public.concepts c
         where c.user_id = p_user and c.status = 'ready' and c.embedding is not null
           and c.embedding_model = v_model
           and (c.domain is not null or c.category_id is not null)
           and not (c.id = any(v_daily))
         order by rested desc, gap
         limit 8
      ) c
     -- Sorteo con peso decreciente: la más parecida sale más seguido, pero no siempre.
     order by -ln(1 - random()) * (1 + row_number() over (order by c.rested desc, c.gap))
  loop
    select * into r from (
      with eligible as (
        select p.*, abs(p.percentile - v_center) as gap
        from public.spark_pairs(p_user) p
        where (p.lo = v_near.id or p.hi = v_near.id)
          and not p.used
          and not ((case when p.lo = v_near.id then p.hi else p.lo end) = any(v_daily))
      ),
      top10 as (
        select e.* from eligible e order by e.gap limit 10
      )
      select t.lo, t.hi, t.distance, round(t.percentile * 100)::int as pct, (select count(*)::int from eligible) as n
      from top10 t
      order by -ln(1 - random()) / greatest(t.novelty, 0.01)
      limit 1
    ) picked;
    if r.lo is not null then
      return query select r.lo, r.hi, r.distance, r.pct, false, r.n;
      return;
    end if;
  end loop;
end;
$$;

revoke execute on function public.pick_project_pair(uuid, uuid, boolean, real) from public, anon, authenticated;
grant execute on function public.pick_project_pair(uuid, uuid, boolean, real) to service_role;
