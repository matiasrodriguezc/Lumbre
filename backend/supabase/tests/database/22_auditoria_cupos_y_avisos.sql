-- Auditoría del 31/12/2026: cupo del cambio de mira (L1), segunda chance atómica por consume_credit() (L2) y los
-- datos de las push que rotan (G4 y G5).
begin;
create extension if not exists pgtap with schema extensions;
select plan(15);

-- M: mira · R: segunda chance · P: push
insert into auth.users (id, email, aud, role) values
  ('22000000-0000-4000-8000-000000000001', 'm@auditoria.test', 'authenticated', 'authenticated'),
  ('22000000-0000-4000-8000-000000000002', 'r@auditoria.test', 'authenticated', 'authenticated'),
  ('22000000-0000-4000-8000-000000000003', 'p@auditoria.test', 'authenticated', 'authenticated');
update public.profiles set spark_hour = '00:00', timezone = 'America/Argentina/Buenos_Aires'
 where id in ('22000000-0000-4000-8000-000000000001', '22000000-0000-4000-8000-000000000002',
              '22000000-0000-4000-8000-000000000003');

-- ---------------------------------------------------------------
-- L1: aim_change
-- ---------------------------------------------------------------
select is((select count(*)::int from public.plan_limits where kind = 'aim_change' and period = 'day' and max_count = 3), 3,
  'aim_change: 3 por día en invitado, free y pro');
select is((select count(*) filter (where ok)::int
             from (select public.consume_credit('22000000-0000-4000-8000-000000000001', 'aim_change') as ok
                     from generate_series(1, 5)) calls), 3,
  'aim_change: el cuarto cambio del día ya no rehace el gancho');

-- ---------------------------------------------------------------
-- L2: claim_first_retry
-- ---------------------------------------------------------------
insert into public.concepts (id, user_id, domain, title, thesis, source_type) values
  ('22000000-0000-4000-8000-0000000000a1', '22000000-0000-4000-8000-000000000002', 'cocina', 'A', 'Tesis.', 'text'),
  ('22000000-0000-4000-8000-0000000000a2', '22000000-0000-4000-8000-000000000002', 'fisica', 'B', 'Tesis.', 'text'),
  ('22000000-0000-4000-8000-0000000000a3', '22000000-0000-4000-8000-000000000002', 'musica', 'C', 'Tesis.', 'text');
insert into public.sparks (user_id, concept_lo, concept_hi, title, body, mode, status, created_at) values
  ('22000000-0000-4000-8000-000000000002', '22000000-0000-4000-8000-0000000000a1', '22000000-0000-4000-8000-0000000000a2',
   'A × B', 'Gancho.', 'extra', 'discarded', now() - interval '2 hours');

select ok(public.claim_first_retry('22000000-0000-4000-8000-000000000002'),
  'con el primer gancho descartado hay segunda chance');
select ok(not public.claim_first_retry('22000000-0000-4000-8000-000000000002'),
  'un segundo pedido antes de que exista el gancho nuevo no pasa');
select ok(public.refund_credit('22000000-0000-4000-8000-000000000002', 'first_retry'),
  'si la IA falla, el reintento se devuelve');
select ok(public.claim_first_retry('22000000-0000-4000-8000-000000000002'),
  'y se puede volver a pedir');

insert into public.sparks (user_id, concept_lo, concept_hi, title, body, mode, status, created_at) values
  ('22000000-0000-4000-8000-000000000002', '22000000-0000-4000-8000-0000000000a1', '22000000-0000-4000-8000-0000000000a3',
   'A × C', 'Gancho.', 'extra', 'discarded', now() - interval '1 hour');
select ok(public.claim_first_retry('22000000-0000-4000-8000-000000000002'),
  'el reintento descartado deja uno más');
insert into public.sparks (user_id, concept_lo, concept_hi, title, body, mode, status, created_at) values
  ('22000000-0000-4000-8000-000000000002', '22000000-0000-4000-8000-0000000000a2', '22000000-0000-4000-8000-0000000000a3',
   'B × C', 'Gancho.', 'extra', 'discarded', now());
select ok(not public.claim_first_retry('22000000-0000-4000-8000-000000000002'),
  'después del segundo reintento no hay más');
select is((select sum(used)::int from public.usage_ledger
            where user_id = '22000000-0000-4000-8000-000000000002' and kind = 'first_retry'), 2,
  'first_retry: dos en total, para siempre');
select ok(not public.claim_first_retry('22000000-0000-4000-8000-000000000001'),
  'sin ganchos no hay segunda chance');
select ok(not has_function_privilege('authenticated', 'public.claim_first_retry(uuid)', 'execute'),
  'claim_first_retry: la app no puede llamarla');

-- ---------------------------------------------------------------
-- G4: la pista de la categoría y los últimos avisos
-- ---------------------------------------------------------------
insert into public.categories (id, user_id, name, normalized) values
  ('22000000-0000-4000-8000-0000000000c0', '22000000-0000-4000-8000-000000000003', 'Cocina', 'cocina');
insert into public.concepts (id, user_id, domain, title, thesis, source_type, category_id) values
  ('22000000-0000-4000-8000-0000000000b1', '22000000-0000-4000-8000-000000000003', 'cocina', 'A', 'Tesis.', 'text',
   '22000000-0000-4000-8000-0000000000c0'),
  ('22000000-0000-4000-8000-0000000000b2', '22000000-0000-4000-8000-000000000003', 'fisica', 'B', 'Tesis.', 'text', null),
  ('22000000-0000-4000-8000-0000000000b3', '22000000-0000-4000-8000-000000000003', 'musica', 'C', 'Tesis.', 'text', null),
  ('22000000-0000-4000-8000-0000000000b4', '22000000-0000-4000-8000-000000000003', 'biologia', 'D', 'Tesis.', 'text', null);
-- Hoy, por avisar (con la ramita de Cocina), y cinco diarios anteriores avisados que siguen sin abrir.
insert into public.sparks (id, user_id, concept_lo, concept_hi, title, body, mode, status, scheduled_for, notified_at)
select ('22000000-0000-4000-8000-0000000005' || lpad(g::text, 2, '0'))::uuid,
       '22000000-0000-4000-8000-000000000003', p.lo, p.hi, 'X × Y', 'Gancho.', 'daily', 'pending',
       (now() at time zone 'America/Argentina/Buenos_Aires')::date - g,
       case when g = 0 then null else now() - make_interval(days => g) end
  from (values
          (0, '22000000-0000-4000-8000-0000000000b1'::uuid, '22000000-0000-4000-8000-0000000000b2'::uuid),
          (1, '22000000-0000-4000-8000-0000000000b1'::uuid, '22000000-0000-4000-8000-0000000000b3'::uuid),
          (2, '22000000-0000-4000-8000-0000000000b1'::uuid, '22000000-0000-4000-8000-0000000000b4'::uuid),
          (3, '22000000-0000-4000-8000-0000000000b2'::uuid, '22000000-0000-4000-8000-0000000000b3'::uuid),
          (4, '22000000-0000-4000-8000-0000000000b2'::uuid, '22000000-0000-4000-8000-0000000000b4'::uuid),
          (5, '22000000-0000-4000-8000-0000000000b3'::uuid, '22000000-0000-4000-8000-0000000000b4'::uuid)
       ) as p(g, lo, hi);

select is((select category_name from public.due_spark_pushes() where spark_id = '22000000-0000-4000-8000-000000000500'),
  'Cocina', 'la push diaria trae el nombre de la categoría como pista');
select is((select recent_statuses from public.due_spark_pushes() where spark_id = '22000000-0000-4000-8000-000000000500'),
  array['pending', 'pending', 'pending', 'pending', 'pending'],
  'y los estados de los últimos cinco avisos, del más nuevo al más viejo');

select ok(public.claim_comeback_push('22000000-0000-4000-8000-000000000003', 7), 'volver sin culpa: la primera sale');
select ok(not public.claim_comeback_push('22000000-0000-4000-8000-000000000003', 7), 'y no otra en la misma semana');

select * from finish();
rollback;
