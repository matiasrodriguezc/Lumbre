-- Principios propios (paso 101, flag own_principles en la app; decidido el 2026-12-30): la persona escribe 2 o 3
-- principios de criterio con sus palabras ("nada que no pueda explicar en una frase"). Lumbre los pide después de
-- guardar 3 ideas con plan, nunca el primer día, y se editan en el perfil. Entran en los prompts del planificador
-- como datos, no como instrucciones.

-- Hasta 3 principios, cada uno de 1 a 140 caracteres sin contar espacios de los bordes.
create function public.principles_valid(p text[])
returns boolean
language sql
immutable
set search_path = ''
as $$
  select cardinality(p) <= 3
     and coalesce((select bool_and(char_length(btrim(x)) between 1 and 140) from unnest(p) as x), true);
$$;

alter table public.profiles
  add column principles text[] not null default '{}'
    constraint profiles_principles_shape check (public.principles_valid(principles)),
  -- Cuándo Lumbre se los pidió (los haya escrito o haya tocado "Ahora no"): no se vuelven a pedir.
  add column principles_asked_at timestamptz;

comment on column public.profiles.principles is
  'Principios de criterio de la persona, en sus palabras (hasta 3, de hasta 140 caracteres). Contexto del planificador, como dato.';
comment on column public.profiles.principles_asked_at is
  'Cuándo Lumbre pidió los principios (después de 3 ideas con plan). Null: todavía no se pidieron.';

-- Cada uno edita los suyos (RLS de la tabla: solo su fila).
grant update (principles, principles_asked_at) on public.profiles to authenticated;

-- ---------------------------------------------------------------
-- Ideas con plan: chispas guardadas cuyo hilo del planificador ya tiene al menos una respuesta.
-- Con los permisos de quien llama (RLS): cada uno cuenta solo las suyas.
-- ---------------------------------------------------------------
create function public.planned_ideas_count()
returns integer
language sql
stable
security invoker
set search_path = ''
as $$
  select count(*)::int
  from public.sparks s
  where s.user_id = (select auth.uid())
    and s.status = 'saved'
    and exists (
      select 1
      from public.planner_threads t
      join public.planner_messages m on m.thread_id = t.id
      where t.spark_id = s.id and m.role = 'assistant'
    );
$$;

revoke execute on function public.planned_ideas_count() from public, anon;
grant execute on function public.planned_ideas_count() to authenticated;
