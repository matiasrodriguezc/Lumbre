-- Auditoría del 31/12/2026, producto: el principio editable vacía el embedding (P5), la elección propia en Tu semana
-- (P7, P9), qué pasó y por qué en el seguimiento (P8) y las palabras que más se repiten en lo que te gustó (P11).
begin;
select plan(16);

insert into auth.users (id, email, aud, role) values
  ('00000000-0000-0000-0000-0000000000a7', 'producto-a@test.local', 'authenticated', 'authenticated'),
  ('00000000-0000-0000-0000-0000000000b7', 'producto-b@test.local', 'authenticated', 'authenticated');

insert into public.domains (slug, name_es, name_en, description) values ('producto_test', 'Prueba', 'Test', 'Dominio de los tests de producto.');
insert into public.concepts (id, user_id, domain, title, thesis, principle, source_type, embedding_model) values
  ('00000000-0000-0000-0000-00000000c7a1', '00000000-0000-0000-0000-0000000000a7', 'producto_test', 'Uno', 'El ritmo de la ciudad, siempre.', 'Viejo.', 'link', 'voyage-3'),
  ('00000000-0000-0000-0000-00000000c7a2', '00000000-0000-0000-0000-0000000000a7', 'producto_test', 'Dos', 'Me gustó el ritmo lento, siempre.', null, 'link', null),
  ('00000000-0000-0000-0000-00000000c7a3', '00000000-0000-0000-0000-0000000000a7', 'producto_test', 'Tres', 'Tesis.', null, 'pdf', null);
update public.concepts set distilled = true, raw_text = 'Otra vez el ritmo, siempre el ritmo.'
 where id = '00000000-0000-0000-0000-00000000c7a3';

-- P5: cambiar el principio vacía el embedding (lo recalcula /concept) y el largo tiene techo
update public.concepts set principle = 'Lo escaso se cuida.' where id = '00000000-0000-0000-0000-00000000c7a1';
select is((select embedding_model from public.concepts where id = '00000000-0000-0000-0000-00000000c7a1'), null,
          'cambiar el principio vacía el embedding');
select throws_ok(
  $$update public.concepts set principle = repeat('a', 601) where id = '00000000-0000-0000-0000-00000000c7a1'$$,
  '23514', null, 'el principio tiene hasta 600 caracteres');

-- P11: la palabra que se repite en tres hallazgos de afuera; las vacías no cuentan
set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"00000000-0000-0000-0000-0000000000a7","role":"authenticated"}', true);
select is((select term from public.taste_echo(60, 3) limit 1), 'ritmo', 'la palabra que más se repite');
select is((select mentions from public.taste_echo(60, 3) limit 1), 3, 'cuenta hallazgos, no apariciones');
select is((select count(*)::int from public.taste_echo(60, 3) where term = 'siempre'), 0, 'las palabras vacías no cuentan');
select set_config('request.jwt.claims', '{"sub":"00000000-0000-0000-0000-0000000000b7","role":"authenticated"}', true);
select is((select count(*)::int from public.taste_echo(60, 2)), 0, 'no ve lo que le gustó a otro');
reset role;

-- P7: elegir el gancho de la semana
insert into public.sparks (id, user_id, concept_lo, concept_hi, mode, status, title) values
  ('00000000-0000-0000-0000-00000000d7a1', '00000000-0000-0000-0000-0000000000a7',
   '00000000-0000-0000-0000-00000000c7a1', '00000000-0000-0000-0000-00000000c7a2', 'extra', 'saved', 'Primera'),
  ('00000000-0000-0000-0000-00000000d7a2', '00000000-0000-0000-0000-0000000000a7',
   '00000000-0000-0000-0000-00000000c7a1', '00000000-0000-0000-0000-00000000c7a3', 'extra', 'saved', 'Segunda');
insert into public.weekly_summaries (id, user_id, week_of, spark_ids, recommended_spark_id, content, locale, prompt_version, model)
values ('00000000-0000-0000-0000-00000000f7a1', '00000000-0000-0000-0000-0000000000a7', date '2026-12-27',
        array['00000000-0000-0000-0000-00000000d7a1'::uuid, '00000000-0000-0000-0000-00000000d7a2'::uuid],
        '00000000-0000-0000-0000-00000000d7a1', '{}', 'es', 'weekly.v1', 'local');

set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"00000000-0000-0000-0000-0000000000a7","role":"authenticated"}', true);
select is(public.choose_weekly_spark('00000000-0000-0000-0000-00000000f7a1', '00000000-0000-0000-0000-00000000d7a2'), 1,
          'elegir devuelve cuántas semanas eligió');
select throws_ok(
  $$select public.choose_weekly_spark('00000000-0000-0000-0000-00000000f7a1', '00000000-0000-0000-0000-00000000c7a1')$$,
  'P0002', 'not_found', 'solo un gancho de la lista');
select set_config('request.jwt.claims', '{"sub":"00000000-0000-0000-0000-0000000000b7","role":"authenticated"}', true);
select throws_ok(
  $$select public.choose_weekly_spark('00000000-0000-0000-0000-00000000f7a1', '00000000-0000-0000-0000-00000000d7a1')$$,
  'P0002', 'not_found', 'no elige en el resumen de otro');
reset role;
select is((select chosen_spark_id from public.weekly_summaries where id = '00000000-0000-0000-0000-00000000f7a1'),
          '00000000-0000-0000-0000-00000000d7a2'::uuid, 'la elección queda guardada');

-- P8: qué pasó y por qué la deja
insert into public.idea_followups (id, user_id, spark_id, attempt, due_at, answer, answered_at) values
  ('00000000-0000-0000-0000-00000000e7a1', '00000000-0000-0000-0000-0000000000a7', '00000000-0000-0000-0000-00000000d7a1', 1, now(), 'done', now()),
  ('00000000-0000-0000-0000-00000000e7a2', '00000000-0000-0000-0000-0000000000a7', '00000000-0000-0000-0000-00000000d7a2', 1, now(), 'dropped', now()),
  ('00000000-0000-0000-0000-00000000e7a3', '00000000-0000-0000-0000-0000000000a7', '00000000-0000-0000-0000-00000000d7a2', 2, now(), null, null);

set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"00000000-0000-0000-0000-0000000000a7","role":"authenticated"}', true);
select ok(public.annotate_followup('00000000-0000-0000-0000-00000000e7a1', '  Lo   probé con amigos.  ', 'too_big'),
          'anota lo que pasó');
select ok(public.annotate_followup('00000000-0000-0000-0000-00000000e7a2', null, 'found_better'), 'anota por qué la deja');
select ok(not public.annotate_followup('00000000-0000-0000-0000-00000000e7a3', 'Nada', null), 'sin respuesta no se anota');
select throws_ok($$select public.annotate_followup('00000000-0000-0000-0000-00000000e7a2', null, 'porque si')$$,
                 '22023', 'invalid_request', 'solo motivos de la lista');
select is((select note || '|' || coalesce(reason, '-') from public.followup_notes(6) where answer = 'done'),
          'Lo probé con amigos.|-', 'el texto se limpia y "done" no lleva motivo');
select set_config('request.jwt.claims', '{"sub":"00000000-0000-0000-0000-0000000000b7","role":"authenticated"}', true);
select is((select count(*)::int from public.followup_notes(6)), 0, 'no ve lo que anotó otro');

select * from finish();
rollback;
