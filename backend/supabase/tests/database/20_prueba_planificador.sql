-- Prueba del planificador en free (paso 103): 10 mensajes en total, atados a una sola chispa, y el estado para la app.
begin;
select plan(11);

insert into auth.users (id, email, aud, role) values
  ('00000000-0000-0000-0000-0000000000a4', 'prueba-a@test.local', 'authenticated', 'authenticated'),
  ('00000000-0000-0000-0000-0000000000b4', 'prueba-b@test.local', 'authenticated', 'authenticated');
update public.profiles set plan = 'pro' where id = '00000000-0000-0000-0000-0000000000b4';

select is((select max_count from public.plan_limits where plan = 'free' and kind = 'planner' and period = 'total'), 10,
          'free tiene una prueba de 10 mensajes que no se renueva');
select is((select count(*)::int from public.plan_limits where plan = 'free' and kind = 'planner_deep'), 0,
          'el plan profundo sigue siendo solo Pro');

-- Atar la prueba
select is(public.claim_planner_trial('00000000-0000-0000-0000-0000000000a4', '00000000-0000-0000-0000-00000000e1a1'),
          'started', 'la primera chispa arranca la prueba');
select is(public.claim_planner_trial('00000000-0000-0000-0000-0000000000a4', '00000000-0000-0000-0000-00000000e1a1'),
          'continued', 'la misma chispa sigue en la prueba');
select is(public.claim_planner_trial('00000000-0000-0000-0000-0000000000a4', '00000000-0000-0000-0000-00000000e1a2'),
          'used', 'otra chispa ya no entra en la prueba');

-- El cupo: 10 y se corta
select is((select count(*)::int from generate_series(1, 12) g
            where public.consume_credit('00000000-0000-0000-0000-0000000000a4', 'planner')), 10,
          'de 12 pedidos pasan 10');
select is((select period_start from public.usage_ledger
            where user_id = '00000000-0000-0000-0000-0000000000a4' and kind = 'planner'), date '1970-01-01',
          'el cupo de la prueba no tiene mes');

-- El estado para la app
set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"00000000-0000-0000-0000-0000000000a4","role":"authenticated"}', true);
select is((select remaining from public.planner_trial()), 0, 'la app ve que no quedan mensajes');
select is((select spark_id from public.planner_trial()), '00000000-0000-0000-0000-00000000e1a1'::uuid,
          'la app ve con qué chispa se usó');
select is((select count(*)::int from public.planner_trial()), 1, 'free tiene una fila de prueba');
select set_config('request.jwt.claims', '{"sub":"00000000-0000-0000-0000-0000000000b4","role":"authenticated"}', true);
select is((select count(*)::int from public.planner_trial()), 0, 'Pro no tiene prueba');
reset role;

select * from finish();
rollback;
