-- Auditoría del 2026-12-31, producto: elegir antes de leer a la IA (P7), principios desde Tu semana (P9), qué pasó y
-- por qué en el seguimiento (P8) y el gusto propio de vuelta (P11).
--
-- - weekly_summaries.chosen_spark_id: el gancho que la persona eligió en "Tu semana" ("¿Con cuál seguirías vos?"),
--   antes de ver la recomendación. Lo escribe choose_weekly_spark(), que devuelve cuántas semanas eligió en total:
--   a las 3 la app pide los principios propios (también en free, donde las ideas con plan son pocas).
-- - idea_followups.note y reason: después de "Sí, hice algo", "¿Qué pasó?" (texto corto, opcional); después de
--   "La dejo", "¿Por qué?" (un motivo de una lista y texto opcional). Lo escribe annotate_followup(). Los eventos
--   llevan si hubo nota y el motivo, nunca el texto.
-- - followup_notes(): lo que la persona anotó, para ofrecérselo al escribir sus principios.
-- - taste_echo(): las palabras que más se repiten en lo que contestó a "¿Qué te gustó?" al guardar algo de afuera.
--   Sin IA: cuenta palabras de 5 letras o más (menos las vacías) en los hallazgos de link, PDF, audio y video de los
--   últimos 60 días. En los destilados la respuesta está en raw_text (vence a los 30 días); en los otros, en la tesis.

-- ---------------------------------------------------------------
-- Tu semana: la elección propia
-- ---------------------------------------------------------------
alter table public.weekly_summaries
  add column chosen_spark_id uuid,
  add column chosen_at timestamptz,
  add constraint weekly_summaries_chosen_in_list check (chosen_spark_id is null or chosen_spark_id = any (spark_ids));

comment on column public.weekly_summaries.chosen_spark_id is
  'El gancho que la persona eligió antes de ver la recomendación ("¿Con cuál seguirías vos?").';

-- Elige (o cambia) el gancho de la semana. Devuelve cuántas semanas eligió en total. Errores: not_authenticated ·
-- not_found (el resumen no es suyo o el gancho no está en la lista).
create function public.choose_weekly_spark(p_summary uuid, p_spark uuid)
returns int
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user uuid := auth.uid();
  v_row public.weekly_summaries;
  v_first boolean;
  v_count int;
begin
  if v_user is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;
  select chosen_spark_id is null into v_first from public.weekly_summaries where id = p_summary and user_id = v_user;
  update public.weekly_summaries
     set chosen_spark_id = p_spark, chosen_at = now()
   where id = p_summary and user_id = v_user and p_spark = any (spark_ids)
  returning * into v_row;
  if v_row.id is null then
    raise exception 'not_found' using errcode = 'P0002';
  end if;
  select count(*)::int into v_count from public.weekly_summaries where user_id = v_user and chosen_spark_id is not null;
  if v_first then
    perform public.track_event(v_user, 'weekly_spark_chosen', jsonb_build_object(
      'matches_recommendation', p_spark = v_row.recommended_spark_id,
      'choices', v_count
    ));
  end if;
  return v_count;
end;
$$;

revoke execute on function public.choose_weekly_spark(uuid, uuid) from public, anon;
grant execute on function public.choose_weekly_spark(uuid, uuid) to authenticated;

-- ---------------------------------------------------------------
-- Seguimiento: qué pasó y por qué la deja
-- ---------------------------------------------------------------
alter table public.idea_followups
  add column note text check (note is null or char_length(note) between 1 and 280),
  add column reason text check (reason is null or reason in ('no_time', 'lost_interest', 'too_big', 'found_better', 'other'));

comment on column public.idea_followups.note is
  'Después de "Sí, hice algo" ("¿Qué pasó?") o de "La dejo" ("¿Por qué?"): hasta 280 caracteres, en sus palabras.';
comment on column public.idea_followups.reason is
  'Por qué deja la idea (solo con answer = dropped): no_time · lost_interest · too_big · found_better · other.';

-- Anota una respuesta ya dada ("done" o "dropped"). El texto se limpia (espacios) y vacío no cambia nada; el motivo
-- solo vale para "dropped". Errores: invalid_request (motivo desconocido o texto de más de 280).
create function public.annotate_followup(p_id uuid, p_note text default null, p_reason text default null)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_note text := nullif(btrim(regexp_replace(coalesce(p_note, ''), '\s+', ' ', 'g')), '');
  v_row public.idea_followups;
begin
  if p_reason is not null and p_reason not in ('no_time', 'lost_interest', 'too_big', 'found_better', 'other') then
    raise exception 'invalid_request' using errcode = '22023';
  end if;
  if char_length(v_note) > 280 then
    raise exception 'invalid_request' using errcode = '22023';
  end if;
  update public.idea_followups
     set note = coalesce(v_note, note),
         reason = case when answer = 'dropped' then coalesce(p_reason, reason) else reason end
   where id = p_id and user_id = (select auth.uid()) and answer in ('done', 'dropped')
  returning * into v_row;
  if v_row.id is null then
    return false;
  end if;
  perform public.track_event(v_row.user_id, 'idea_followup_noted', jsonb_build_object(
    'answer', v_row.answer,
    'has_note', v_note is not null,
    'reason', case when v_row.answer = 'dropped' then p_reason end
  ));
  return true;
end;
$$;

revoke execute on function public.annotate_followup(uuid, text, text) from public, anon;
grant execute on function public.annotate_followup(uuid, text, text) to authenticated;

-- Lo que anotó en los seguimientos, lo más nuevo primero (RLS: solo lo propio). Material para sus principios.
create function public.followup_notes(p_limit int default 6)
returns table (spark_title text, answer text, note text, reason text, answered_at timestamptz)
language sql
stable
security invoker
set search_path = ''
as $$
  select coalesce(s.title, ''), f.answer, f.note, f.reason, f.answered_at
  from public.idea_followups f
  join public.sparks s on s.id = f.spark_id
  where f.user_id = (select auth.uid())
    and (f.note is not null or f.reason is not null)
  order by f.answered_at desc nulls last
  limit least(greatest(coalesce(p_limit, 6), 1), 20);
$$;

revoke execute on function public.followup_notes(int) from public, anon;
grant execute on function public.followup_notes(int) to authenticated;

-- ---------------------------------------------------------------
-- Tu gusto: lo que más se repite en "¿Qué te gustó?"
-- ---------------------------------------------------------------
-- Palabras de 5 letras o más que no dicen nada del gusto de nadie (es y en).
create function public.taste_stopwords()
returns text[]
language sql
immutable
set search_path = ''
as $$
  select array[
    'about', 'after', 'again', 'already', 'always', 'another', 'because', 'before', 'being', 'between', 'could',
    'every', 'thing', 'things', 'something', 'their', 'there', 'these', 'those', 'think', 'through', 'where', 'which',
    'while', 'would', 'should', 'really', 'other', 'liked', 'still', 'makes', 'using',
    'ahora', 'algún', 'alguna', 'algunas', 'algunos', 'antes', 'aunque', 'cada', 'cómo', 'cosas', 'cuando', 'cuándo',
    'desde', 'donde', 'dónde', 'después', 'entonces', 'entre', 'estaba', 'están', 'estas', 'estos', 'forma', 'gusta',
    'gustó', 'gustan', 'hacer', 'hacía', 'hasta', 'idea', 'ideas', 'manera', 'mejor', 'menos', 'mientras', 'mismo',
    'misma', 'mucho', 'mucha', 'muchas', 'muchos', 'nunca', 'otras', 'otros', 'parece', 'porque', 'puede', 'pueden',
    'quizás', 'sería', 'según', 'siempre', 'sobre', 'también', 'tener', 'tiene', 'tienen', 'todas', 'todos', 'tanto',
    'nosotros', 'ellos', 'ellas', 'pero', 'bastante', 'tiempo', 'hecho', 'puedo', 'quiero', 'cuenta'
  ]::text[];
$$;

-- Hasta 3 palabras que aparecen en al menos `p_min` hallazgos distintos de los últimos `p_days` días (RLS: solo lo
-- propio). Sin texto de la persona en los logs: la función solo lee.
create function public.taste_echo(p_days int default 60, p_min int default 3)
returns table (term text, mentions int)
language sql
stable
security invoker
set search_path = ''
as $$
  with liked as (
    select c.id, case when c.distilled then coalesce(c.raw_text, '') else c.thesis end as body
    from public.concepts c
    where c.user_id = (select auth.uid())
      and c.source_type in ('link', 'pdf', 'audio', 'video')
      and c.created_at > now() - make_interval(days => least(greatest(coalesce(p_days, 60), 7), 90))
  ),
  words as (
    select distinct l.id, lower(w) as term
    from liked l, regexp_split_to_table(l.body, '[^a-zA-ZáéíóúüñÁÉÍÓÚÜÑàèìòùç]+') as w
    where char_length(w) >= 5
  )
  select w.term, count(*)::int
  from words w
  where not (w.term = any (public.taste_stopwords()))
  group by w.term
  having count(*) >= greatest(coalesce(p_min, 3), 2)
  order by count(*) desc, w.term
  limit 3;
$$;

revoke execute on function public.taste_stopwords() from public, anon;
grant execute on function public.taste_stopwords() to authenticated;
revoke execute on function public.taste_echo(int, int) from public, anon;
grant execute on function public.taste_echo(int, int) to authenticated;
