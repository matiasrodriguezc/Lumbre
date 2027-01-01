-- Primera bandada (docs/diseno-app.md E3): quienes se anotan en la fila antes del lanzamiento.
--
-- - La fila guarda, si la persona quiere, su nombre para los créditos de la app (`founder_credits` y `credits_name`).
--   El nombre se limpia: sin espacios de más, hasta 40 caracteres y sin links. `credits_hidden` lo saca a mano
--   (moderación) sin borrar la fila.
-- - `claim_founding_member()`: cuando alguien entra a la app con un email verificado que está confirmado en la fila,
--   su perfil queda como `founding_member`. Lo llama la app al arrancar; nadie más escribe esa columna.
--   Solo cuentan las cuentas con email (no los invitados) y con el email confirmado por Supabase Auth, y las filas
--   confirmadas por el mail de la fila: así nadie se adjudica la fila de otro escribiendo su email.
--   `first_flock_until` (app_config) pone una fecha de corte: quien se anotó después no es de la primera bandada.
-- - `founding_credits`: la vista de los créditos. Expone solo los nombres y su orden de llegada (1, 2, 3…; nunca
--   emails, ids ni el puesto en la fila) de quienes marcaron la casilla, confirmaron y no fueron ocultados.
--   La leen los usuarios autenticados.
--
-- Ojo con el lanzamiento: la política de privacidad dice que la fila se borra después. Antes de borrarla hay que pasar
-- los nombres de los créditos a su propio lugar (o dejar solo esas filas), porque esta vista los lee de la fila.

-- ---------------------------------------------------------------
-- Configuración
-- ---------------------------------------------------------------
insert into public.app_config (key, value, description) values
  ('first_flock_enabled', 'true', 'Primera bandada: en false, claim_founding_member no marca a nadie y la vista de créditos queda vacía.'),
  ('first_flock_until', 'null', 'Fecha de corte de la primera bandada (timestamptz en texto). En null cuenta toda la fila.')
on conflict (key) do nothing;

-- ---------------------------------------------------------------
-- Fila: créditos
-- ---------------------------------------------------------------
alter table public.waitlist
  add column founder_credits boolean not null default false,
  add column credits_name text
    check (credits_name is null or (
      credits_name = btrim(credits_name)
      and char_length(credits_name) between 1 and 40
      and credits_name !~* '(https?://|www\.|[a-z0-9-]+\.(com|net|org|io|app|ar|co|me|ly|xyz)(/|$|\s))'
    )),
  add column credits_hidden boolean not null default false;

-- Limpia el nombre: sin caracteres de control, espacios colapsados, hasta 40. Si parece un link, no se guarda.
create or replace function public.waitlist_clean_credits_name(p_name text)
returns text
language sql
immutable
set search_path = ''
as $$
  select case
    when v is null or v = '' then null
    when v ~* '(https?://|www\.|[a-z0-9-]+\.(com|net|org|io|app|ar|co|me|ly|xyz)(/|$|\s))' then null
    else v
  end
  from (select btrim(left(btrim(regexp_replace(regexp_replace(p_name, '[[:cntrl:]]', '', 'g'), '\s+', ' ', 'g')), 40)) as v) s;
$$;

revoke execute on function public.waitlist_clean_credits_name(text) from public, anon, authenticated;
grant execute on function public.waitlist_clean_credits_name(text) to service_role;

-- Anotarse, ahora con los créditos. Se reemplaza la firma de 9 argumentos (una sobrecarga haría ambiguas las llamadas).
drop function public.waitlist_join(text, text, text, text, text, text, text, text, text);

create or replace function public.waitlist_join(
  p_email text,
  p_token_hash text,
  p_confirm_hash text,
  p_referral_code text default null,
  p_locale text default 'es',
  p_source text default 'landing',
  p_utm_source text default null,
  p_utm_medium text default null,
  p_utm_campaign text default null,
  p_founder_credits boolean default false,
  p_credits_name text default null
)
returns public.waitlist_entry
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_email text := lower(btrim(p_email));
  v_id uuid;
  v_referrer uuid;
  v_credits boolean := coalesce(p_founder_credits, false);
begin
  -- Si ya estaba, no cambia nada (tampoco los créditos: eso se hace desde su página de la fila, con su token).
  select id into v_id from public.waitlist where email = v_email;
  if v_id is not null then
    return public.waitlist_entry_of(v_id, false);
  end if;

  if p_referral_code is not null then
    select id into v_referrer from public.waitlist where referral_code = lower(btrim(p_referral_code));
  end if;

  insert into public.waitlist (email, referral_code, token_hash, confirm_hash, referred_by, locale, source,
                               utm_source, utm_medium, utm_campaign, founder_credits, credits_name)
  values (v_email, public.waitlist_new_code(), p_token_hash, p_confirm_hash, v_referrer,
          case when p_locale = 'en' then 'en' else 'es' end,
          case when p_source = 'demo' then 'demo' else 'landing' end,
          left(p_utm_source, 100), left(p_utm_medium, 100), left(p_utm_campaign, 100),
          v_credits, case when v_credits then public.waitlist_clean_credits_name(p_credits_name) end)
  on conflict (email) do nothing
  returning id into v_id;

  -- Dos altas simultáneas del mismo email: gana una, la otra ve la fila existente.
  if v_id is null then
    select id into v_id from public.waitlist where email = v_email;
    return public.waitlist_entry_of(v_id, false);
  end if;
  return public.waitlist_entry_of(v_id, true);
end;
$$;

revoke execute on function public.waitlist_join(text, text, text, text, text, text, text, text, text, boolean, text) from public, anon, authenticated;
grant execute on function public.waitlist_join(text, text, text, text, text, text, text, text, text, boolean, text) to service_role;

-- Cambiar los créditos desde la página de la fila (con cualquiera de sus dos tokens): sumarse, cambiar el nombre o
-- sacarse. Sin casilla, el nombre se borra. Devuelve false si el token no existe.
create or replace function public.waitlist_set_credits(p_token_hash text, p_founder_credits boolean, p_credits_name text default null)
returns boolean
language sql
volatile
security definer
set search_path = ''
as $$
  with changed as (
    update public.waitlist
       set founder_credits = coalesce(p_founder_credits, false),
           credits_name = case when coalesce(p_founder_credits, false) then public.waitlist_clean_credits_name(p_credits_name) end
     where token_hash = p_token_hash or confirm_hash = p_token_hash
    returning 1
  )
  select exists (select 1 from changed);
$$;

revoke execute on function public.waitlist_set_credits(text, boolean, text) from public, anon, authenticated;
grant execute on function public.waitlist_set_credits(text, boolean, text) to service_role;

-- ---------------------------------------------------------------
-- Perfil: miembro de la primera bandada
-- ---------------------------------------------------------------
-- Sin grant de update: el usuario no la puede escribir (los grants de update de profiles son por columna).
alter table public.profiles add column founding_member boolean not null default false;

-- La llama la app al arrancar. Si el email verificado de la cuenta está confirmado en la fila (antes del corte),
-- marca el perfil. Una vez marcado queda así aunque la fila se borre. Devuelve si la persona es de la bandada.
create or replace function public.claim_founding_member()
returns boolean
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
  v_email text;
  v_until timestamptz;
  v_member boolean;
begin
  if v_uid is null then
    return false;
  end if;

  select founding_member into v_member from public.profiles where id = v_uid;
  if coalesce(v_member, false) then
    return true;
  end if;
  if coalesce((public.app_config_value('first_flock_enabled', 'true') #>> '{}')::boolean, true) is not true then
    return false;
  end if;

  -- Solo cuentas con email verificado (un invitado anónimo no tiene email; uno sin verificar no cuenta).
  select lower(btrim(u.email)) into v_email
    from auth.users u
   where u.id = v_uid
     and not coalesce(u.is_anonymous, false)
     and u.email_confirmed_at is not null;
  if v_email is null then
    return false;
  end if;

  v_until := nullif(public.app_config_value('first_flock_until', 'null') #>> '{}', '')::timestamptz;

  if exists (
    select 1 from public.waitlist w
     where w.email = v_email
       and w.confirmed_at is not null
       and (v_until is null or w.created_at < v_until)
  ) then
    update public.profiles set founding_member = true where id = v_uid;
    return found;
  end if;
  return false;
end;
$$;

revoke execute on function public.claim_founding_member() from public, anon;
grant execute on function public.claim_founding_member() to authenticated;

-- ---------------------------------------------------------------
-- Créditos: solo nombres
-- ---------------------------------------------------------------
-- La fila no se abre a los usuarios: la vista lee de esta función, que devuelve solo los nombres.
create or replace function public.founding_credit_names()
returns table (name text, place int)
language sql
stable
security definer
set search_path = ''
as $$
  select w.credits_name, (row_number() over (order by w.seq))::int
    from public.waitlist w
   where w.founder_credits
     and w.credits_name is not null
     and not w.credits_hidden
     and w.confirmed_at is not null
     and coalesce((public.app_config_value('first_flock_enabled', 'true') #>> '{}')::boolean, true)
     and (public.app_config_value('first_flock_until', 'null') #>> '{}' is null
          or w.created_at < (public.app_config_value('first_flock_until', 'null') #>> '{}')::timestamptz)
   order by w.seq;
$$;

revoke execute on function public.founding_credit_names() from public, anon;
grant execute on function public.founding_credit_names() to authenticated;

create view public.founding_credits
with (security_invoker = true) as
  select name, place from public.founding_credit_names();

revoke all on public.founding_credits from anon, authenticated;
grant select on public.founding_credits to authenticated;
