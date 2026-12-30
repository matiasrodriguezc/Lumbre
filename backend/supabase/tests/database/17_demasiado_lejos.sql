-- "No me sirve" con el motivo "demasiado lejos" (paso 97): se guarda, corre la banda hacia pares más cercanos
-- y deja el evento con el motivo para PostHog.
begin;
create extension if not exists pgtap with schema extensions;
select plan(5);

insert into auth.users (id, email, aud, role) values
  ('17000000-0000-4000-8000-000000000001', 'l@lejos.test', 'authenticated', 'authenticated');

insert into public.concepts (id, user_id, domain, title, thesis, source_type) values
  ('17000000-0000-4000-8000-0000000000a1', '17000000-0000-4000-8000-000000000001', 'cocina', 'A', 'Tesis.', 'text'),
  ('17000000-0000-4000-8000-0000000000a2', '17000000-0000-4000-8000-000000000001', 'fisica', 'B', 'Tesis.', 'text');
insert into public.sparks (id, user_id, concept_lo, concept_hi, title, body, mode, status, distance_percentile) values
  ('17000000-0000-4000-8000-0000000005a1', '17000000-0000-4000-8000-000000000001',
   '17000000-0000-4000-8000-0000000000a1', '17000000-0000-4000-8000-0000000000a2', 'A × B', 'Cuerpo.', 'extra', 'revealed', 78);

select is((select round(target_distance::numeric, 2) from public.profiles where id = '17000000-0000-4000-8000-000000000001'), 0.6,
  'banda: arranca en el percentil 60');

select lives_ok($$ update public.sparks set feedback = 'too_far', status = 'discarded'
                   where id = '17000000-0000-4000-8000-0000000005a1' $$,
  'feedback: "demasiado lejos" se guarda');

select is((select round(target_distance::numeric, 2) from public.profiles where id = '17000000-0000-4000-8000-000000000001'), 0.57,
  'feedback: "demasiado lejos" corre la banda hacia pares más cercanos');

select ok(exists (select 1 from public.analytics_outbox
                  where distinct_id = '17000000-0000-4000-8000-000000000001' and event = 'spark_feedback_given'
                    and properties ->> 'reason' = 'too_far' and (properties ->> 'distance_percentile')::int = 78),
  'evento: spark_feedback_given lleva el motivo y el percentil');

select throws_ok($$ update public.sparks set feedback = 'too_close' where id = '17000000-0000-4000-8000-0000000005a1' $$,
  '23514', null, 'feedback: un motivo fuera de la lista no entra');

select * from finish();
rollback;
