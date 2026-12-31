-- Proyectos en la mira (paso 99): problema, un solo proyecto en la mira, cupo de "Estoy trabado" y el par
-- cercano-lejano. Vectores en un plano, como en 07_emparejamiento.sql: la distancia coseno es 1 − cos(θa − θb).
begin;
create extension if not exists pgtap with schema extensions;
select plan(13);

create function pg_temp.vec(theta float8) returns extensions.vector language sql immutable as $$
  select (array[cos(theta), sin(theta)] || array_fill(0::float8, array[1022]))::extensions.vector(1024);
$$;

create function pg_temp.concept(p_id uuid, p_user uuid, p_domain text, p_theta float8)
returns void language sql as $$
  insert into public.concepts (id, user_id, domain, title, thesis, source_type, embedding, embedding_model)
  values (p_id, p_user, p_domain, 'C ' || left(p_id::text, 8), 'Tesis.', 'text', pg_temp.vec(p_theta), 'test');
$$;

create function pg_temp.login(p_user uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_user, 'role', 'authenticated')::text, true);
$$;

insert into auth.users (id, email, aud, role) values
  ('99000000-0000-4000-8000-000000000001', 'mira@proyectos.test', 'authenticated', 'authenticated');

-- ---------------------------------------------------------------
-- Crear con problema y la mira
-- ---------------------------------------------------------------
select pg_temp.login('99000000-0000-4000-8000-000000000001');
set local role authenticated;

select lives_ok($$ select public.create_project('Revista', 'Que la lean y no la tiren', null, null, true) $$,
  'crea un proyecto con su problema y en la mira');
select is((select count(*)::int from public.projects where aimed_at is not null), 1, 'queda en la mira');
select throws_ok($$ select public.create_project('Larga', repeat('x', 281)) $$, '22023', 'invalid_request',
  'un problema de más de 280 caracteres no entra');
select throws_ok($$ update public.projects set aimed_at = now() $$, '42501', null,
  'la mira no se toca a mano: va por set_project_aim()');

reset role;
-- Pro, para tener un segundo proyecto.
update public.profiles set plan = 'pro' where id = '99000000-0000-4000-8000-000000000001';
set local role authenticated;

select lives_ok($$ select public.create_project('Charla', 'Que la charla deje algo para hacer') $$, 'un segundo proyecto');
select lives_ok($$ select public.set_project_aim((select id from public.projects where name = 'Charla')) $$,
  'pone otro en la mira');
select is((select name from public.projects where aimed_at is not null), 'Charla', 'solo uno en la mira a la vez');
select lives_ok($$ select public.create_project('Sin problema') $$, 'un proyecto sin problema');
select throws_ok($$ select public.set_project_aim((select id from public.projects where name = 'Sin problema')) $$,
  '22023', 'invalid_request', 'sin problema no se pone en la mira');
update public.projects set problem = '' where name = 'Charla';
select is((select count(*)::int from public.projects where aimed_at is not null), 0,
  'borrar el problema lo saca de la mira');

reset role;

-- ---------------------------------------------------------------
-- Cupo de "Estoy trabado"
-- ---------------------------------------------------------------
update public.profiles set plan = 'free' where id = '99000000-0000-4000-8000-000000000001';
select ok(public.consume_credit('99000000-0000-4000-8000-000000000001', 'stuck'), 'free: uno por semana');
select ok(not public.consume_credit('99000000-0000-4000-8000-000000000001', 'stuck'), 'free: el segundo, no');

-- ---------------------------------------------------------------
-- El par: una cercana al problema y una lejana
-- ---------------------------------------------------------------
-- El problema está en θ = 0. Cercanas: n1 (0.1). Lejanas: f1 (1.5), f2 (2.6), en otros dominios.
select pg_temp.concept('99000000-0000-4000-8000-0000000000c1', '99000000-0000-4000-8000-000000000001', 'diseno', 0.10);
select pg_temp.concept('99000000-0000-4000-8000-0000000000c2', '99000000-0000-4000-8000-000000000001', 'biologia', 1.50);
select pg_temp.concept('99000000-0000-4000-8000-0000000000c3', '99000000-0000-4000-8000-000000000001', 'musica', 2.60);
update public.projects set problem_embedding = pg_temp.vec(0), problem_embedding_model = 'test'
 where name = 'Revista';
select ok((select bool_and('99000000-0000-4000-8000-0000000000c1' in (p.concept_lo, p.concept_hi))
             from generate_series(1, 20) g,
                  lateral public.pick_project_pair('99000000-0000-4000-8000-000000000001',
                                                   (select id from public.projects where name = 'Revista'),
                                                   g < 0) p),
  'el par siempre lleva la ramita cercana al problema');

select * from finish();
rollback;
