-- Auditoría del 31/12/2026 (P1): el gancho es la idea en una frase más un ejemplo (prompt spark.v2); "Probala esta
-- semana" solo con un proyecto en la mira. Flag del servidor para volver a spark.v1 sin publicar nada.

insert into public.app_config (key, value, description) values
  ('spark_prompt_version', '"spark.v2"',
   'Versión del prompt del gancho: spark.v2 (la idea en una frase y un ejemplo) o spark.v1 (la anterior, accionable esta semana).')
on conflict (key) do nothing;
