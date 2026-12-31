-- Auditoría del 31/12/2026 (L1 y L2): el cambio de mira y la segunda chance pasan por consume_credit().
--
-- L1. Cambiar la mira desde Hoy rehacía el gancho diario sin abrir sin descontar nada: alternando un proyecto y
--     "Libre por hoy" se llegaba a 300 generaciones por hora. Ahora rehacerlo descuenta `aim_change` (3 por día, en
--     todos los planes). Sin cupo, la mira cambia igual pero el gancho de hoy queda como está: la mira nueva rige desde
--     mañana (la Edge Function today responde aim.regenerated = false y aim.limit_reached = true).
-- L2. La segunda chance (paso 104) no pasaba por consume_credit() y dos pedidos simultáneos pasaban los dos.
--     Ahora es el cupo `first_retry` (2 en total, para siempre) y claim_first_retry() decide y descuenta en un solo
--     paso, con el perfil bloqueado: el segundo pedido simultáneo ve el descuento del primero.

alter table public.plan_limits drop constraint plan_limits_kind_check;
alter table public.plan_limits
  add constraint plan_limits_kind_check
  check (kind in ('capture', 'distill', 'spark_extra', 'planner', 'planner_deep', 'projects', 'import', 'bridge_topics',
                  'weekly_summary', 'stuck', 'aim_change', 'first_retry'));

insert into public.plan_limits (plan, kind, period, max_count) values
  ('guest', 'aim_change', 'day', 3),
  ('free', 'aim_change', 'day', 3),
  ('pro', 'aim_change', 'day', 3),
  ('guest', 'first_retry', 'total', 2),
  ('free', 'first_retry', 'total', 2),
  ('pro', 'first_retry', 'total', 2)
on conflict (plan, kind, period) do update set max_count = excluded.max_count;

-- ---------------------------------------------------------------
-- Segunda chance atómica
-- ---------------------------------------------------------------
-- Vale mientras la persona tenga 1 o 2 ganchos y todos estén descartados (la misma regla que retriesLeft() en
-- functions/_shared/first-retry.ts). Con n ganchos, ya usó n − 1 reintentos: si el ledger dice que usó n o más,
-- otro pedido ya tomó este reintento y todavía no creó su gancho. El lock del perfil serializa los pedidos.
create or replace function public.claim_first_retry(p_user uuid)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_statuses text[];
  v_count int;
  v_used int;
begin
  perform 1 from public.profiles where id = p_user for update;
  if not found then
    return false;
  end if;

  select coalesce(array_agg(s.status), '{}') into v_statuses
    from (select status from public.sparks where user_id = p_user order by created_at desc limit 3) s;
  v_count := cardinality(v_statuses);
  if v_count = 0 or v_count > 2 or exists (select 1 from unnest(v_statuses) st where st <> 'discarded') then
    return false;
  end if;

  select coalesce(sum(used), 0) into v_used from public.usage_ledger
   where user_id = p_user and kind = 'first_retry' and period = 'total';
  if v_used >= v_count then
    return false;
  end if;

  return public.consume_credit(p_user, 'first_retry');
end;
$$;

revoke execute on function public.claim_first_retry(uuid) from public, anon, authenticated;
grant execute on function public.claim_first_retry(uuid) to service_role;
