-- Paso 103: prueba del planificador en free (flag free_planner_trial en la app).
-- Un hilo de unos 10 mensajes, una sola vez. El cupo vive en plan_limits como período 'total' (no se renueva);
-- el hilo queda atado a la primera chispa que el usuario planifica. Para otra chispa, la Edge Function responde
-- 402 pro_required y la app ofrece Pro.

insert into public.plan_limits (plan, kind, period, max_count) values
  ('free', 'planner', 'total', 10)
on conflict (plan, kind, period) do update set max_count = excluded.max_count;

alter table public.profiles
  add column if not exists planner_trial_spark_id uuid,
  add column if not exists planner_trial_started_at timestamptz;

comment on column public.profiles.planner_trial_spark_id is
  'Chispa de la prueba del planificador en free. Sin FK a propósito: borrar la chispa no devuelve la prueba.';

-- Ata la prueba a una chispa. Devuelve 'started' (primera vez), 'continued' (la misma chispa) o 'used'
-- (la prueba ya se usó con otra). Atómica: dos pedidos simultáneos con chispas distintas no se llevan dos pruebas.
create or replace function public.claim_planner_trial(p_user uuid, p_spark uuid)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_current uuid;
begin
  update public.profiles
     set planner_trial_spark_id = p_spark,
         planner_trial_started_at = now()
   where id = p_user and planner_trial_spark_id is null;
  if found then
    return 'started';
  end if;

  select planner_trial_spark_id into v_current from public.profiles where id = p_user;
  if v_current = p_spark then
    return 'continued';
  end if;
  return 'used';
end;
$$;

revoke execute on function public.claim_planner_trial(uuid, uuid) from public, anon, authenticated;
grant execute on function public.claim_planner_trial(uuid, uuid) to service_role;

-- Estado de la prueba para la app: con qué chispa se usó (o null), cuántos mensajes quedan y de cuántos.
-- Para Pro o invitados no hay prueba: devuelve una fila vacía (null).
create or replace function public.planner_trial()
returns table (spark_id uuid, spark_title text, remaining int, total int)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_user uuid := auth.uid();
  v_cap int;
  v_used int;
begin
  if v_user is null then
    raise exception 'not_authenticated';
  end if;
  if public.effective_plan(v_user) <> 'free' then
    return;
  end if;

  select max_count into v_cap from public.plan_limits
   where plan = 'free' and kind = 'planner' and period = 'total';
  if v_cap is null then
    return;
  end if;

  select coalesce(sum(used), 0) into v_used from public.usage_ledger
   where user_id = v_user and kind = 'planner' and period = 'total';

  return query
    select p.planner_trial_spark_id, s.title, greatest(v_cap - v_used, 0), v_cap
      from public.profiles p
      left join public.sparks s on s.id = p.planner_trial_spark_id and s.user_id = v_user
     where p.id = v_user;
end;
$$;

revoke execute on function public.planner_trial() from public, anon;
grant execute on function public.planner_trial() to authenticated;
