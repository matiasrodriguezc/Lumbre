# Web

Landing con la fila (waitlist con referidos) y la demo web del gancho. Pasos 5 y 6 de `plan-ejecucion.md`.

HTML, CSS y JS sin build: lo que está en esta carpeta es exactamente lo que se publica. Tema gris (paleta Gris neurona), Fraunces solo para marca y títulos, fuente del sistema para todo lo demás. La identidad es el cuervo de Nueva Caledonia, como en la app (`plan.md` §3).

## Páginas

| Archivo | Qué es |
|---|---|
| `index.html` | Landing: hero con la fila y la historia del cuervo que talla ganchos (con fuentes), cómo funciona, los lugares donde aparecen los hallazgos (flag `web_setting`), demo del gancho (con el reveal de la horquilla), la franja del monte del cuervo (mismo flag) y cierre con la fila. El título es provisorio: "Donde tus ideas hacen gancho", la línea de la app, hasta elegir la frase de posicionamiento (auditoría, G13) |
| `notas.html`, `contenido.html`, `negocio.html` | Páginas por ángulo para anuncios (flag `web_angles`): la situación en palabras de la persona, un gancho de ejemplo, el producto y la fila. El home no las enlaza. Si el anuncio no trae `utm_campaign`, el alta se guarda con `angulo-<página>`. Su `og:image` (`assets/img/og-<página>.png`) la genera `design/anuncios/generar.py --og`. Guía en `docs/marketing/angulos.md` |
| `fila.html` | "Estás en el puesto N": confirma el email (link del mail), muestra el puesto, el link para compartir y permite salir de la fila |
| `privacidad.html` | Aviso de privacidad (texto provisorio hasta la revisión legal) |
| `404.html` | Página no encontrada (Netlify, Vercel y Cloudflare Pages la usan solas) |
| `_headers` | CSP y caché para Netlify y Cloudflare Pages |
| `assets/config.js` | URL de las Edge Functions, PostHog opcional y valores por defecto de los flags |
| `assets/lumbre.js` | Lo compartido: llamadas a la API, textos, flags, analytics y almacenamiento local |
| `assets/landing.js`, `assets/fila.js` | La lógica de cada página |
| `assets/tokens.css`, `assets/img/`, `assets/fonts/` | Copias del design system (ver "Actualizar los assets") |
| `scripts/` | `sync-assets.sh`, `og.py` y `escenas.py` (los escenarios). No hace falta publicarlos |

## Backend

Dos Edge Functions públicas (`verify_jwt = false`), sin ninguna clave en el front:

| Función | Qué hace |
|---|---|
| `waitlist` | `join` (anota y manda el mail de confirmación), `status` (puesto; con el token del mail, confirma) y `leave` (borra el email) |
| `demo-spark` | Dos ideas → un gancho por el gateway de IA (`_shared/ai`), una por email y por día, y el email entra a la fila |

- Base: `backend/supabase/migrations/20261014100000_waitlist.sql` (tablas `waitlist`, `demo_sparks`, `web_rate_limits`, todo solo service role) y sus tests en `tests/database/09_waitlist.sql`.
- Lo compartido entre las dos funciones está en `backend/supabase/functions/_web/` (HTTP, anti-abuso, mails y alta).
- **Fila:** orden de llegada; cada referido que confirma su email sube `waitlist_referral_boost` puestos (10) a quien lo invitó.
- **Tokens:** cada persona tiene dos. El de su página vuelve al navegador al anotarse; el de confirmación viaja solo por mail. Confirmar exige el del mail. En la base se guarda solo el sha256 de cada uno. Los links usan el fragmento (`fila.html#c=…`), que no llega a los servidores ni a los logs.
- **Email repetido:** la web no dice si estaba (responde "revisá tu mail") y le reenvía su link por mail, hasta 3 por día.
- **Anti-abuso:** por IP (hasheada con sal) 10 altas por hora y 30 por día, 60 consultas por hora, 5 ganchos por hora y 10 por día; campo trampa y tiempo mínimo de 1,5 s; máximo global de ganchos por día (`web_demo_daily_max`, 500); tope diario en dólares del gateway.
- **Demo:** las ideas van delimitadas en el prompt (`demo-spark/prompt.ts`, versión `demo_spark.v0`) y se tratan como datos; moderación de entrada y salida; no se guardan ni se loguean. Se registra en `llm_calls` como `demo_spark`, sin usuario.
- **Flags:** en el servidor, `app_config.web_waitlist_enabled` y `web_demo_enabled` (se cambian sin publicar). En la web, `web_waitlist`, `web_demo_spark`, `web_setting` (el escenario), `web_angles` (las páginas por ángulo), `web_bandada` (el cierre "Sumate a la primera bandada") y `web_bandada_credits` (la casilla de créditos, apagada hasta que `/waitlist` la guarde; ver `docs/marketing/angulos.md`) de PostHog (si hay clave), con los valores por defecto de `config.js`.
- **Limpieza diaria** (`limpiar-web`, 06:37 UTC): ventanas de límites de más de 2 días, ganchos de la demo de más de 30 y emails sin confirmar de más de 30.
- **Analytics** (`docs/analytics.md`, fuente W): `waitlist_joined` y `demo_spark_generated` salen del servidor con el id de la fila; `referral_link_copied` sale de la web solo si hay clave de PostHog, sin cookies. Nunca el email.

## Correrlo en local

1. Stack de Supabase y funciones (ver `backend/README.md`):

   ```bash
   cd backend && supabase start
   cd backend && supabase functions serve   # en otra terminal
   ```

2. El sitio, desde la raíz del repo (o el servidor `web` de `.claude/launch.json`):

   ```bash
   python3 -m http.server 55580 --bind 127.0.0.1 --directory web
   ```

3. Abrir http://localhost:55580. Los mails llegan a Mailpit: http://127.0.0.1:55524. El link del mail apunta a `http://localhost:55580/fila.html#c=…` (cambiar con `LUMBRE_SITE_URL`).

En local las funciones mandan los mails a Mailpit solas (detectan el stack local) y el gancho sale del proveedor `local` del gateway (determinístico y sin costo). Para probar los límites otra vez: `delete from web_rate_limits;` en la base local.

## Variables de entorno (Edge Functions)

Van en `backend/supabase/functions/.env` en local y con `supabase secrets set` en remoto. Todas opcionales.

| Variable | Default | Para qué |
|---|---|---|
| `LUMBRE_SITE_URL` | `http://localhost:55580` | Base de los links de los mails (`/fila.html#c=…` y `/?ref=…`) |
| `LUMBRE_WEB_ORIGINS` | (vacío: cualquiera) | Orígenes permitidos por CORS, separados por coma. En prod, el dominio de la web |
| `LUMBRE_MAIL_PROVIDER` | `mailpit` en local, `log` en remoto | Proveedor de mails. `log` no manda nada (solo deja una línea sin datos) |
| `MAILPIT_URL` | `http://supabase_inbucket_lumbre:8025` | Mailpit dentro de la red de Docker del stack |
| `LUMBRE_MAIL_FROM`, `LUMBRE_MAIL_FROM_NAME` | `hola@lumbre.local`, `Lumbre` | Remitente |
| `LUMBRE_RATE_SALT` | derivada de la clave de servicio | Sal de los hashes de IP y email de los límites |
| `ANTHROPIC_API_KEY` | — | Con clave, la demo usa Anthropic (`LUMBRE_MODEL_FAST`); sin clave, el proveedor local |
| `POSTHOG_API_KEY` | — | Eventos de servidor; sin clave van al log |

## Publicar (cuando estén las cuentas de H1)

Hosting estático: Cloudflare Pages, Netlify o Vercel, con `web/` como carpeta de salida y sin comando de build.

1. **Dominio** (MAT-214): apuntarlo al hosting.
2. **Supabase de prod** (paso 41): `supabase db push` (aplica la migración) y `supabase functions deploy waitlist demo-spark` (con `verify_jwt = false`, ya en `config.toml`).
3. **`assets/config.js`**: `apiUrl` con el ref del proyecto de prod. **`_headers`**: el mismo ref en `connect-src`. **`index.html`**: `og:image` con la URL absoluta (`https://<dominio>/assets/img/og.png`).
4. **Secretos:** `LUMBRE_SITE_URL=https://<dominio>`, `LUMBRE_WEB_ORIGINS=https://<dominio>`, `ANTHROPIC_API_KEY`, `POSTHOG_API_KEY` y una `LUMBRE_RATE_SALT` propia.
5. **Proveedor de email:** sumar su clase en `functions/_web/mail.ts` (la interfaz es `Mailer.send`), elegirlo con `LUMBRE_MAIL_PROVIDER`, verificar el dominio (SPF, DKIM, DMARC) y poner un remitente real en `LUMBRE_MAIL_FROM`.
6. **PostHog (opcional):** `posthogKey` en `config.js` y crear los flags `web_waitlist` y `web_demo_spark`.
7. Revisar el texto de privacidad con el abogado (MAT-213).

## Actualizar los assets

Tokens, logos, las piezas del cuervo (el hero, el gancho y el estado vacío, sacados de `design/system/identidad.html`), el ícono, la fuente (Fraunces recortada a latín, peso 600 y SOFT 100) y la imagen para compartir salen del design system:

```bash
web/scripts/sync-assets.sh   # requiere Pillow y fonttools
```

## Escenario

La web y las capturas de tienda ponen a Lumbre en un lugar, como hacen las marcas de lujo silencioso: el mundo de una persona curiosa que junta hallazgos, y alrededor el monte del cuervo (dirección de arte en `docs/tiendas/capturas.md`, "Escenario"). Las piezas las dibuja `scripts/escenas.py` con las mismas formas de `design/system/identidad/generar.py` (requiere shapely; `sync-assets.sh` lo corre si está):

| Archivo | Qué es |
|---|---|
| `assets/img/lugar-lectura.svg`, `lugar-calle.svg`, `lugar-museo.svg`, `lugar-cocina.svg` | Los lugares donde aparecen los hallazgos (280 × 200): naturalezas muertas en grises, sin personas, con la ramita o la pluma como única pieza en tinta |
| `assets/img/escena-monte.svg` | El monte: una araucaria con sus pisos y un pandano (1200 × 240), en `surface-alt`. La araucaria es paisaje de Nueva Caledonia, no un dato del cuervo |

Ningún escenario lleva rosa: el único de cada vista sigue siendo el ojo del cuervo o el nudo de la horquilla. La franja del monte va entre secciones y nunca detrás de texto; en pantallas angostas se recorta y queda la araucaria.
