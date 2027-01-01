-- Hacé gancho con alguien (flag shared_hook en la app; decidido el 2026-12-31, G6 de docs/diseno-app.md): la mecánica
-- del squad. Alguien pasa uno de sus hallazgos con un link; quien lo abre elige uno de los suyos y Lumbre hace el gancho
-- entre los dos, por el camino normal (writeSpark) y con consume_credit().
--
-- Privacidad: de cada lado se copian solo el título y el principio del hallazgo elegido, en el momento de elegirlo. Nada
-- más de la Colección ni de la cuenta de nadie viaja al otro. Antes de aceptar, quien abre el link ve solo el título.
-- El nombre con el que firma cada uno es opcional y vive solo en este gancho (no hay nombres en profiles).
--
-- - Invitar descuenta `shared_hook_invite` (free 5 por día, Pro 10 por día); hacer el gancho descuenta `shared_hook` a
--   quien lo completa (free 3 por semana, Pro 10 por día). Los invitados no tienen ninguno: tienen que crear la cuenta.
-- - El link vence a los 7 días. Lo toma una sola persona: claim_shared_hook() bloquea la fila, así dos que aceptan a la
--   vez no pasan los dos. Si la IA falla, la Edge Function lo libera (vuelve a pending) y devuelve el cupo; uno que quedó
--   en generating más de 2 minutos (la función se cortó) se puede volver a tomar.
-- - Lo leen solo los dos que participan (RLS). Se escribe solo desde la Edge Function shared-hook (service role).
-- - Se reporta como el resto del contenido de IA: content_reports suma shared_hook_id.

create table public.shared_hooks (
  id uuid primary key default gen_random_uuid(),
  -- Va en el link: 16 bytes al azar en base64url. No dice nada de nadie.
  token text not null unique check (token ~ '^[A-Za-z0-9_-]{16,64}$'),
  inviter_id uuid not null references auth.users on delete cascade,
  inviter_concept_id uuid references public.concepts (id) on delete set null,
  inviter_title text not null check (char_length(inviter_title) between 1 and 120),
  inviter_principle text check (char_length(inviter_principle) <= 300),
  inviter_name text check (char_length(inviter_name) between 1 and 24),
  invitee_id uuid references auth.users on delete cascade,
  invitee_concept_id uuid references public.concepts (id) on delete set null,
  invitee_title text check (char_length(invitee_title) between 1 and 120),
  invitee_principle text check (char_length(invitee_principle) <= 300),
  invitee_name text check (char_length(invitee_name) between 1 and 24),
  status text not null default 'pending' check (status in ('pending', 'generating', 'ready')),
  -- El gancho entre los dos, cuando está listo.
  title text check (char_length(title) <= 80),
  body text check (char_length(body) <= 600),
  claimed_at timestamptz,
  accepted_at timestamptz,
  expires_at timestamptz not null default now() + interval '7 days',
  created_at timestamptz not null default now(),
  check (invitee_id is null or invitee_id <> inviter_id),
  check (status = 'pending' or invitee_id is not null),
  check (status <> 'ready' or (title is not null and body is not null))
);

create index shared_hooks_inviter_idx on public.shared_hooks (inviter_id, created_at desc);
create index shared_hooks_invitee_idx on public.shared_hooks (invitee_id, created_at desc) where invitee_id is not null;
create index shared_hooks_inviter_concept_idx on public.shared_hooks (inviter_concept_id);
create index shared_hooks_invitee_concept_idx on public.shared_hooks (invitee_concept_id);

comment on table public.shared_hooks is
  'Hacé gancho con alguien: un gancho entre un hallazgo de cada persona. Solo guarda título y principio de los dos hallazgos.';

alter table public.shared_hooks enable row level security;
revoke all on public.shared_hooks from anon, authenticated;
grant select on public.shared_hooks to authenticated;
create policy "shared_hooks: lo leen los dos que participan" on public.shared_hooks
  for select to authenticated
  using (inviter_id = (select auth.uid()) or invitee_id = (select auth.uid()));

-- ---------------------------------------------------------------
-- Tomar el link (atómico)
-- ---------------------------------------------------------------
-- Devuelve claimed, not_found, expired, own o taken. Con claimed, la fila queda en generating con el hallazgo del que
-- acepta; la Edge Function escribe el gancho y la pasa a ready, o la libera si la IA falla.
create function public.claim_shared_hook(
  p_token text,
  p_user uuid,
  p_concept uuid,
  p_title text,
  p_principle text,
  p_name text
)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_row public.shared_hooks;
begin
  select * into v_row from public.shared_hooks where token = p_token for update;
  if not found then
    return 'not_found';
  end if;
  if v_row.inviter_id = p_user then
    return 'own';
  end if;
  if v_row.status = 'ready'
     or (v_row.status = 'generating' and v_row.claimed_at > now() - interval '2 minutes') then
    return 'taken';
  end if;
  if v_row.expires_at <= now() then
    return 'expired';
  end if;

  update public.shared_hooks
     set status = 'generating',
         invitee_id = p_user,
         invitee_concept_id = p_concept,
         invitee_title = p_title,
         invitee_principle = p_principle,
         invitee_name = p_name,
         claimed_at = now()
   where id = v_row.id;
  return 'claimed';
end;
$$;

revoke execute on function public.claim_shared_hook(text, uuid, uuid, text, text, text) from public, anon, authenticated;
grant execute on function public.claim_shared_hook(text, uuid, uuid, text, text, text) to service_role;

-- ---------------------------------------------------------------
-- Reportes
-- ---------------------------------------------------------------
-- El reporte de un gancho con alguien lo escribe la Edge Function (verifica que la persona participe).
alter table public.content_reports
  add column shared_hook_id uuid references public.shared_hooks (id) on delete cascade;
-- El check de "algo reportado" no tiene nombre propio: se busca por su definición.
do $$
declare
  v_name text;
begin
  for v_name in
    select conname from pg_constraint
     where conrelid = 'public.content_reports'::regclass and contype = 'c'
       and pg_get_constraintdef(oid) like '%spark_id IS NOT NULL%planner_message_id IS NOT NULL%'
  loop
    execute format('alter table public.content_reports drop constraint %I', v_name);
  end loop;
end;
$$;
alter table public.content_reports
  add constraint content_reports_check
  check (spark_id is not null or planner_message_id is not null or shared_hook_id is not null);
create index content_reports_shared_hook_idx on public.content_reports (shared_hook_id);

-- ---------------------------------------------------------------
-- Cupos
-- ---------------------------------------------------------------
-- La lista de tipos la redefinen varias migraciones: esta suma los suyos a los que ya haya, sin reescribirla.
do $$
declare
  v_def text;
  v_kinds text[];
begin
  select pg_get_constraintdef(oid) into v_def
    from pg_constraint
   where conrelid = 'public.plan_limits'::regclass and conname = 'plan_limits_kind_check';
  select coalesce(array_agg(distinct m[1]), '{}') into v_kinds
    from regexp_matches(coalesce(v_def, ''), '''([a-z_]+)''', 'g') as m;
  v_kinds := array(select distinct k from unnest(v_kinds || array['shared_hook', 'shared_hook_invite']) as k order by k);
  alter table public.plan_limits drop constraint if exists plan_limits_kind_check;
  execute format('alter table public.plan_limits add constraint plan_limits_kind_check check (kind = any (%L::text[]))', v_kinds);
end;
$$;

insert into public.plan_limits (plan, kind, period, max_count) values
  ('free', 'shared_hook_invite', 'day', 5),
  ('pro', 'shared_hook_invite', 'day', 10),
  ('free', 'shared_hook', 'week', 3),
  ('pro', 'shared_hook', 'day', 10)
on conflict (plan, kind, period) do update set max_count = excluded.max_count;
