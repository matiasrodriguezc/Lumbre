-- Resumen semanal y seguimiento: saved_at al guardar, las chispas de la semana, las dos preguntas por idea con plan,
-- la respuesta que cierra la idea y las push solo para quien tiene el flag.
begin;
select plan(14);

insert into auth.users (id, email, aud, role) values
  ('00000000-0000-0000-0000-0000000000a3', 'semanal-a@test.local', 'authenticated', 'authenticated'),
  ('00000000-0000-0000-0000-0000000000b3', 'semanal-b@test.local', 'authenticated', 'authenticated');

insert into public.domains (slug, name_es, name_en, description) values ('semanal_test', 'Prueba', 'Test', 'Dominio de los tests del resumen.');
insert into public.concepts (id, user_id, domain, title, thesis, source_type) values
  ('00000000-0000-0000-0000-00000000c1a1', '00000000-0000-0000-0000-0000000000a3', 'semanal_test', 'Uno', 'Tesis uno.', 'text'),
  ('00000000-0000-0000-0000-00000000c1a2', '00000000-0000-0000-0000-0000000000a3', 'semanal_test', 'Dos', 'Tesis dos.', 'text'),
  ('00000000-0000-0000-0000-00000000c1a3', '00000000-0000-0000-0000-0000000000a3', 'semanal_test', 'Tres', 'Tesis tres.', 'text');
insert into public.sparks (id, user_id, concept_lo, concept_hi, mode, status, title) values
  ('00000000-0000-0000-0000-00000000d1a1', '00000000-0000-0000-0000-0000000000a3',
   '00000000-0000-0000-0000-00000000c1a1', '00000000-0000-0000-0000-00000000c1a2', 'extra', 'revealed', 'Primera'),
  ('00000000-0000-0000-0000-00000000d1a2', '00000000-0000-0000-0000-0000000000a3',
   '00000000-0000-0000-0000-00000000c1a1', '00000000-0000-0000-0000-00000000c1a3', 'extra', 'saved', 'Segunda'),
  ('00000000-0000-0000-0000-00000000d1a3', '00000000-0000-0000-0000-0000000000a3',
   '00000000-0000-0000-0000-00000000c1a2', '00000000-0000-0000-0000-00000000c1a3', 'extra', 'revealed', 'Tercera');

-- saved_at
select ok((select saved_at is not null from public.sparks where id = '00000000-0000-0000-0000-00000000d1a2'),
          'una chispa que nace guardada tiene saved_at');
update public.sparks set status = 'saved' where id = '00000000-0000-0000-0000-00000000d1a1';
select ok((select saved_at is not null from public.sparks where id = '00000000-0000-0000-0000-00000000d1a1'),
          'guardar una chispa le pone saved_at');

-- Las chispas de la semana: la que termina el último domingo (las dos se guardaron el sábado anterior)
update public.sparks
   set saved_at = ((public.weekly_summary_week('00000000-0000-0000-0000-0000000000a3') - 1)::timestamp + interval '12 hours')
                  at time zone 'America/Argentina/Buenos_Aires'
 where id in ('00000000-0000-0000-0000-00000000d1a1', '00000000-0000-0000-0000-00000000d1a2');
select is((select count(*)::int from public.weekly_summary_sparks('00000000-0000-0000-0000-0000000000a3',
          public.weekly_summary_week('00000000-0000-0000-0000-0000000000a3'))), 2, 'entran las guardadas de la semana');
select is(extract(dow from public.weekly_summary_week('00000000-0000-0000-0000-0000000000a3'))::int, 0,
          'la semana termina en domingo');
select throws_ok(
  $$insert into public.weekly_summaries (user_id, week_of, spark_ids, recommended_spark_id, content, locale, prompt_version, model)
    values ('00000000-0000-0000-0000-0000000000a3', date '2026-12-28', array['00000000-0000-0000-0000-00000000d1a1'::uuid, '00000000-0000-0000-0000-00000000d1a2'::uuid],
            '00000000-0000-0000-0000-00000000d1a1', '{}', 'es', 'weekly.v1', 'local')$$,
  '23514', null, 'week_of tiene que ser domingo');

-- Seguimiento: la primera respuesta del planificador agenda dos preguntas; las siguientes no agregan
insert into public.planner_threads (id, user_id, spark_id) values
  ('00000000-0000-0000-0000-00000000e1a1', '00000000-0000-0000-0000-0000000000a3', '00000000-0000-0000-0000-00000000d1a1');
insert into public.planner_messages (thread_id, user_id, role, content, mode, created_at) values
  ('00000000-0000-0000-0000-00000000e1a1', '00000000-0000-0000-0000-0000000000a3', 'user', 'Hola', 'quick', now() - interval '8 days'),
  ('00000000-0000-0000-0000-00000000e1a1', '00000000-0000-0000-0000-0000000000a3', 'assistant', 'Plan', 'quick', now() - interval '8 days'),
  ('00000000-0000-0000-0000-00000000e1a1', '00000000-0000-0000-0000-0000000000a3', 'assistant', 'Más', 'quick', now());
select is((select count(*)::int from public.idea_followups where spark_id = '00000000-0000-0000-0000-00000000d1a1'), 2,
          'dos preguntas por idea con plan');
select is((select due_at::date from public.idea_followups where spark_id = '00000000-0000-0000-0000-00000000d1a1' and attempt = 1),
          (now() - interval '1 day')::date, 'la primera, a los 7 días de la primera respuesta');

-- Las push solo van a quien tiene el flag
select is((select count(*)::int from public.due_followup_pushes(500) where user_id = '00000000-0000-0000-0000-0000000000a3'), 0,
          'sin el flag no hay push de seguimiento');
update public.profiles set weekly_summary_since = now() where id = '00000000-0000-0000-0000-0000000000a3';
select is((select count(*)::int from public.due_followup_pushes(500) where user_id = '00000000-0000-0000-0000-0000000000a3'), 1,
          'con el flag, la pregunta vencida tiene push');

-- La app ve la suya y responde
set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"00000000-0000-0000-0000-0000000000a3","role":"authenticated"}', true);
select is((select attempt from public.pending_followup()), 1::smallint, 'la app ve la pregunta vencida');
select ok(public.answer_followup((select id from public.pending_followup()), 'done'), 'puede responder');
select is((select count(*)::int from public.idea_followups where spark_id = '00000000-0000-0000-0000-00000000d1a1'), 1,
          '"done" cierra la idea: la de los 21 días se borra');

select set_config('request.jwt.claims', '{"sub":"00000000-0000-0000-0000-0000000000b3","role":"authenticated"}', true);
select is((select count(*)::int from public.idea_followups), 0, 'no ve las de otro');
select ok(not public.answer_followup((select id from public.idea_followups limit 1), 'dropped'), 'no responde las de otro');

select * from finish();
rollback;
