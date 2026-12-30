-- Paso 97 (MAT-328): "No me sirve" suma el motivo "demasiado lejos" (too_far), detrás del flag `too_far_reason`.
-- Es la señal directa para la banda de distancia: corre el centro hacia pares más cercanos, como "irrelevante"
-- hasta ahora. "Irrelevante" sigue moviendo la banda mientras haya usuarios sin el flag; cuando el flag esté al
-- 100 % deja de hacerlo (dice "no es para mí", no "está lejos").
-- El evento `spark_feedback_given` (sparks_track_events) ya manda el motivo tal cual: llega a PostHog sin cambios.

alter table public.sparks drop constraint if exists sparks_feedback_check;
alter table public.sparks
  add constraint sparks_feedback_check check (feedback in ('obvious', 'irrelevant', 'already_had', 'too_far'));

create or replace function public.feedback_delta(p_feedback text)
returns real
language sql
immutable
set search_path = ''
as $$
  select case p_feedback
    when 'obvious' then 0.03
    when 'too_far' then -0.03
    when 'irrelevant' then -0.03
    else 0
  end::real;
$$;
