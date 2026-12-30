-- Principios propios: cada uno edita los suyos (hasta 3, de hasta 140 caracteres) y las ideas con plan se cuentan
-- solo para quien llama.
begin;
select plan(8);

insert into auth.users (id, email, aud, role) values
  ('00000000-0000-0000-0000-0000000000a2', 'principios-a@test.local', 'authenticated', 'authenticated'),
  ('00000000-0000-0000-0000-0000000000b2', 'principios-b@test.local', 'authenticated', 'authenticated');

set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"00000000-0000-0000-0000-0000000000a2","role":"authenticated"}', true);

update public.profiles
  set principles = array['Nada que no pueda explicar en una frase', 'Primero lo que se puede probar esta semana'],
      principles_asked_at = now()
  where id = '00000000-0000-0000-0000-0000000000a2';
select is((select cardinality(principles) from public.profiles where id = '00000000-0000-0000-0000-0000000000a2'),
          2, 'cada uno puede escribir sus principios');

select throws_ok(
  $$update public.profiles set principles = array['a', 'b', 'c', 'd'] where id = '00000000-0000-0000-0000-0000000000a2'$$,
  '23514', null, 'más de 3 no entran');

select throws_ok(
  $$update public.profiles set principles = array[repeat('x', 141)] where id = '00000000-0000-0000-0000-0000000000a2'$$,
  '23514', null, 'uno de más de 140 caracteres no entra');

select throws_ok(
  $$update public.profiles set principles = array['  '] where id = '00000000-0000-0000-0000-0000000000a2'$$,
  '23514', null, 'uno en blanco no entra');

update public.profiles set principles = array['Hackeado'] where id = '00000000-0000-0000-0000-0000000000b2';
reset role;
select is((select cardinality(principles) from public.profiles where id = '00000000-0000-0000-0000-0000000000b2'),
          0, 'los de otro no se pueden tocar');

-- Ideas con plan: una chispa guardada con respuesta del planificador cuenta; una sin respuesta o sin guardar, no.
insert into public.domains (slug, name_es, name_en, description) values ('principios_test', 'Prueba', 'Test', 'Dominio de los tests de principios.');
insert into public.concepts (id, user_id, domain, title, thesis, source_type) values
  ('00000000-0000-0000-0000-00000000c0a1', '00000000-0000-0000-0000-0000000000a2', 'principios_test', 'Uno', 'Tesis uno.', 'text'),
  ('00000000-0000-0000-0000-00000000c0a2', '00000000-0000-0000-0000-0000000000a2', 'principios_test', 'Dos', 'Tesis dos.', 'text'),
  ('00000000-0000-0000-0000-00000000c0a3', '00000000-0000-0000-0000-0000000000a2', 'principios_test', 'Tres', 'Tesis tres.', 'text');
insert into public.sparks (id, user_id, concept_lo, concept_hi, mode, status) values
  ('00000000-0000-0000-0000-00000000d0a1', '00000000-0000-0000-0000-0000000000a2',
   '00000000-0000-0000-0000-00000000c0a1', '00000000-0000-0000-0000-00000000c0a2', 'extra', 'saved'),
  ('00000000-0000-0000-0000-00000000d0a2', '00000000-0000-0000-0000-0000000000a2',
   '00000000-0000-0000-0000-00000000c0a1', '00000000-0000-0000-0000-00000000c0a3', 'extra', 'saved'),
  ('00000000-0000-0000-0000-00000000d0a3', '00000000-0000-0000-0000-0000000000a2',
   '00000000-0000-0000-0000-00000000c0a2', '00000000-0000-0000-0000-00000000c0a3', 'extra', 'revealed');
insert into public.planner_threads (id, user_id, spark_id) values
  ('00000000-0000-0000-0000-00000000e0a1', '00000000-0000-0000-0000-0000000000a2', '00000000-0000-0000-0000-00000000d0a1'),
  ('00000000-0000-0000-0000-00000000e0a2', '00000000-0000-0000-0000-0000000000a2', '00000000-0000-0000-0000-00000000d0a2'),
  ('00000000-0000-0000-0000-00000000e0a3', '00000000-0000-0000-0000-0000000000a2', '00000000-0000-0000-0000-00000000d0a3');
insert into public.planner_messages (thread_id, user_id, role, content, mode) values
  ('00000000-0000-0000-0000-00000000e0a1', '00000000-0000-0000-0000-0000000000a2', 'user', 'Hola', 'quick'),
  ('00000000-0000-0000-0000-00000000e0a1', '00000000-0000-0000-0000-0000000000a2', 'assistant', 'Plan', 'quick'),
  ('00000000-0000-0000-0000-00000000e0a2', '00000000-0000-0000-0000-0000000000a2', 'user', 'Hola', 'quick'),
  ('00000000-0000-0000-0000-00000000e0a3', '00000000-0000-0000-0000-0000000000a2', 'user', 'Hola', 'quick'),
  ('00000000-0000-0000-0000-00000000e0a3', '00000000-0000-0000-0000-0000000000a2', 'assistant', 'Plan', 'quick');

set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"00000000-0000-0000-0000-0000000000a2","role":"authenticated"}', true);
select is(public.planned_ideas_count(), 1, 'cuenta solo las guardadas con respuesta del planificador');

select set_config('request.jwt.claims', '{"sub":"00000000-0000-0000-0000-0000000000b2","role":"authenticated"}', true);
select is(public.planned_ideas_count(), 0, 'las de otro no cuentan');

reset role;
set local role anon;
select throws_ok($$select public.planned_ideas_count()$$, '42501', null, 'anon no puede contar');

select * from finish();
rollback;
