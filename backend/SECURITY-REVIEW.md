# Revisión de seguridad del backend

Paso 62 (MAT-293), parte de backend. Revisado el 2026-10-16 sobre `main` más los cambios de esta revisión. La parte de Android se repite en el paso 86 y la de la web pública (`waitlist`, `demo-spark`, `_web/`) queda fuera: tiene su propio anti-abuso y no se tocó.

Alcance: RLS y funciones de la base, claves y secretos, Edge Functions (autenticación, entradas, lectura de links, adjuntos, prompts), consentimiento para la IA, integridad del dispositivo, límites anti-abuso y logs.

## Resumen

| # | Hallazgo | Severidad | Estado |
|---|---|---|---|
| 1 | Lectura de links: un redirect a una red privada se pedía antes de revisarlo (SSRF) | Alta | Arreglado |
| 2 | Lectura de links: los hosts que empiezan con `fc` o `fd` (`fcbarcelona.com`) se trataban como privados, y las IPv6 públicas también | Baja (funcional) | Arreglado |
| 3 | Prompts: el contenido externo podía cerrar su bloque delimitado (`</contenido_externo>`) | Media | Arreglado |
| 4 | Funciones de IA sin App Attest ni Play Integrity | Media | Arreglado (detrás de `LUMBRE_ATTESTATION`) |
| 5 | Búsqueda y Hoy sin límite de frecuencia | Media | Arreglado |
| 6 | Adjuntos subidos sin captura quedaban para siempre en `capture-temp` | Media (privacidad) | Arreglado |
| 7 | El bucket temporal aceptaba 50 MB, más de lo que se procesa | Baja | Arreglado (20 MB) |
| 8 | Ninguna guarda contra funciones `security definer` nuevas expuestas a la app | Media | Arreglado (test) |
| 9 | El test de concurrencia fallaba desde el paso 20a (el trigger ya crea el perfil): el CI no lo estaba corriendo | Baja | Arreglado |
| 10 | Cobro de destilación cuando no se destiló nada (confianza baja con tesis) | Baja (negocio) | Arreglado |
| 11 | El consentimiento para la IA vivía solo en el teléfono: el servidor destilaba, generaba chispas y respondía el planificador aunque la persona hubiera dicho "No acepto" | Alta (privacidad y App Store 5.1.2) | Arreglado |
| 12 | DNS rebinding entre la resolución y el pedido del link | Baja | Riesgo aceptado |
| 13 | Moderación heurística | Media | Pendiente de clasificador real |

## Lo que se revisó y está bien

**RLS.** Todas las tablas de `public` tienen RLS (guarda en `tests/database/01_rls.sql`). Lo que el usuario edita se habilita columna por columna; el resto es solo service role. Las tablas nuevas de esta revisión (`attest_keys`, `rate_limits`) no tienen ninguna política: solo el servidor. El consentimiento para la IA (`profiles.ai_consent_at`) es una columna más que edita solo la persona, con la fecha que pone un trigger. Se sumó una guarda para funciones: las `security definer` que puede llamar la app son una lista cerrada (`capture_concept`, `create_project`, `credit_status`, `delete_my_account`, `export_my_data`, `move_concept`, `register_push_token`), ninguna se puede llamar sin sesión y todas fijan `search_path`. Las siete usan `auth.uid()` y no reciben un id de usuario por parámetro. `match_concepts` es `security invoker` (RLS filtra).

**Cuotas.** `consume_credit()` y `refund_credit()` son solo service role; el descuento es atómico (probado con 50 llamadas simultáneas). Los invitados no tienen cupo de IA de pago; su chispa diaria cuenta para el tope global en dólares.

**Claves.** Ninguna clave de IA vive en las apps ni en el repo (`git grep` de `sk-ant-`, `sb_secret_`, claves privadas PEM y AWS: sin resultados). `supabase/.env` y `supabase/functions/.env` están en `.gitignore`. La única clave en el repo es la de servicio de demostración del stack local (`seed.sql`), que solo vale contra `supabase start`. Los secretos remotos van con `supabase secrets set` y los de los crons en Vault.

**Autenticación de las funciones.** Las de la app tienen `verify_jwt = true` y además validan el token con Auth (`requireUser`). Las internas (`process`, `daily-sparks`, `send-pushes`) exigen la clave de servicio con comparación de tiempo constante; el webhook, `REVENUECAT_WEBHOOK_SECRET` (sin secreto configurado rechaza todo). `dev-plan` responde 404 salvo `LUMBRE_DEV_TOOLS=true`. El test de contrato comprueba que `verify_jwt` de `config.toml` coincide con la seguridad de cada path y que las que no lo usan validan su propio secreto.

**Entradas.** Cada función valida tipos y largos antes de tocar la base, y la base vuelve a validar (`capture_concept`). Los adjuntos solo se leen de la carpeta del propio usuario (`<user_id>/…`, sin `..`). CORS abierto es correcto: la autenticación va por header, no por cookies.

**Webhook.** Idempotente por id de evento; solo cambia el plan de ids con forma de UUID; los eventos de otros entitlements no tocan el plan.

**Logs.** Revisadas todas las llamadas a `console.*` de las funciones: una línea JSON con función, nivel, códigos, cantidades e ids; nunca texto de conceptos, búsquedas, mensajes ni páginas. Los errores pasan por `describeError` (tipo y mensaje técnico, cortado a 300). El gateway reemplaza los errores de `JSON.parse` (que en V8 incluyen un pedazo del texto) por "json inválido". Analytics tiene una lista de propiedades prohibidas (`text`, `title`, `thesis`, `body`, `query`, `message`, `email`, `note`…). `llm_calls` guarda tokens y costo, nunca contenido.

**Datos.** Texto crudo a 30 días (job diario), adjuntos borrados siempre (y ahora también los huérfanos), invitados abandonados borrados a los 30 días, exportar y borrar la cuenta desde la app.

## Detalle de los arreglos

1. **SSRF por redirect** (`_shared/links.ts`). Con `redirect: "follow"`, `fetch` seguía un 302 a `169.254.169.254` o a `kong` y recién después se revisaba la URL final: el pedido ya había salido. Ahora los redirects se siguen a mano (hasta 4) y cada salto pasa por `isFetchableUrl` antes de pedirse. Test: `_tests/content.test.ts` ("un redirect a una red privada se corta antes de pedirlo").
2. **Hosts mal clasificados.** `startsWith("fc")` marcaba como privados dominios públicos y la regla "sin punto" bloqueaba toda IPv6 literal. Ahora el chequeo de IPv6 solo aplica a direcciones con `:`, incluye `::ffff:a.b.c.d` y el resto de los rangos privados de IPv4.
3. **Delimitadores de prompt** (`asPromptData` en `_shared/text.ts`). Lo que viene de afuera o de la bóveda (página, fragmento, tesis, títulos, conceptos de la chispa, contexto del planificador) cambia `<` y `>` por `‹` y `›` antes de entrar a un bloque delimitado, así no puede cerrarlo y "salir" a instrucciones. Los prompts ya decían que ese contenido son datos; esto lo hace cumplir.
4. **Integridad del dispositivo** (paso 40, `_shared/attest/`). App Attest (atestación con la cadena hasta la raíz de Apple, nonce, keyId, App ID, contador y entorno; aserciones con firma y contador creciente) y Play Integrity (token descifrado con la API de Google y veredictos exigidos). Se prende con `LUMBRE_ATTESTATION=report|enforce`; en local y dev queda en `off`.
5. **Límites de frecuencia.** `hit_rate_limit()` (ventana fija, atómica). `/search`: 120 por hora por usuario; `/today`: 300 por hora. Responden 429 `rate_limited`. Captura, chispas extra, destilación y planificador ya tenían cupos en `plan_limits`.
6. **Adjuntos huérfanos.** Si la app sube un archivo y nunca llama a `/capture`, quedaba en Storage. `/process` (cada 5 minutos) borra con la API de Storage lo de más de una hora (`stale_capture_uploads()`); la base no deja borrar `storage.objects` directo.
7. **Tamaño del bucket.** 20 MB: es el máximo que se le manda al modelo. Además `/capture` controla tamaño, lado de la imagen (8.000 px) y páginas del PDF (30) antes de llamar al modelo.
8. **Guarda de funciones** en `01_rls.sql` (ver arriba).
9. **Test de concurrencia.** Insertaba el perfil a mano y chocaba con el que crea el trigger; ahora hace upsert.
10. **Destilación no cobrada si no hubo destilación.** Con confianza baja (o un archivo que el modelo no pudo leer) se devuelve el crédito aunque la persona haya escrito su idea.
11. **Consentimiento para la IA en el servidor** (migración `20261016130000_consentimiento_ia.sql`). Nueva columna `profiles.ai_consent_at` (timestamptz; null = no aceptó o revocó), editable por la persona con RLS de columna. Un trigger pone la hora del servidor (la del teléfono no prueba nada) y conserva la primera fecha si vuelve a aceptar. Las respuestas que la app había dejado en `user_metadata.ai_consent` se migraron. Sin fecha: `/capture` guarda sin destilar ni cobrar (`distillation: consent_required`), `/spark` y `/planner` responden 403 `ai_consent_required` antes de cobrar, `/today` no genera la diaria y `users_needing_daily_spark()` saltea a la persona (tampoco entra al batch de Anthropic). Se exige también con el proveedor local, para que dev se comporte como producción. Tests: `tests/database/11_consentimiento_ia.sql`, `e2e.sh` (aceptar, revocar y sus efectos) y una guarda en `_tests/contract.test.ts`. La fecha queda en `export_my_data()`.

## Riesgos aceptados y pendientes

- **Consentimiento: versión del texto y embeddings.** Se guarda la fecha del "Acepto", no la versión del texto que se aceptó; si el texto cambia de fondo, sumar `ai_consent_version` y volver a preguntar. Los embeddings no piden consentimiento porque hoy son locales; si se pasa a Voyage (paso 22), el texto de cada concepto y cada búsqueda saldría a un tercero y habría que nombrarlo en el consentimiento o pedirlo también ahí. Una chispa diaria que ya estaba en un batch de Anthropic cuando la persona revocó se crea igual al levantar el batch (el contenido ya había salido).
- **DNS rebinding.** Se resuelve el host y después se pide; un DNS malicioso podría responder distinto la segunda vez. En Supabase las funciones corren fuera de la red de la base y no hay metadata de nube accesible; el riesgo es bajo. Si se mueve el backend, fijar la IP resuelta en el pedido.
- **Moderación** (`_shared/moderation.ts`): heurística estrecha a propósito (no bloquea temas, solo pedidos de daño grave). Antes del lanzamiento conviene un clasificador real detrás de la misma interfaz. El reporte de contenido IA desde la app ya existe (`content_reports`).
- **App Attest con challenge de la app.** El servidor acepta el tiempo que firma la app (±5 minutos) en vez de un challenge de un solo uso pedido al servidor; el contador de las aserciones impide repetirlas. Las atestaciones se aceptan una sola vez por clave. Provisorio.
- **Invitados y costo.** Un invitado recibe su chispa diaria con IA (con Anthropic cuesta). El freno es el límite de 10 sesiones anónimas por hora por IP y el tope global diario en dólares. Con `LUMBRE_ATTESTATION=enforce`, además, solo la app real puede pedirla.
- **Cuentas de servicio.** La clave de servicio está en Vault para los crons; quien tenga acceso al SQL Editor del proyecto la puede leer. Limitar el acceso al dashboard a quien opera.

## Checklist para cada entorno remoto (paso 41)

- [ ] `LUMBRE_DEV_TOOLS` sin definir.
- [ ] `REVENUECAT_WEBHOOK_SECRET` largo y aleatorio.
- [ ] `LUMBRE_ATTESTATION=report` al publicar la app; `enforce` cuando los logs de `attest` den `ok` para casi todos.
- [ ] `APP_ATTEST_ALLOW_DEVELOPMENT=false` en prod.
- [ ] Topes de `app_config` revisados (`user_daily_usd_cap`, `global_daily_usd_cap`).
- [ ] Ajustes de Auth del dashboard (ver `README.md`, sección Auth).
- [ ] Secretos de Vault de los crons cargados (`lumbre_functions_url`, `lumbre_service_key`).

## Cómo se verificó

```bash
cd backend
supabase test db                                   # pgTAP, incluidas las guardas de RLS y de funciones
deno test -A supabase/functions/_tests/ eval/      # links, prompts, adjuntos, App Attest, Play Integrity, contrato
supabase/tests/functions/e2e.sh                    # punta a punta (con supabase functions serve)
git grep -nE "sk-ant-|sb_secret_|BEGIN (EC |RSA )?PRIVATE KEY" -- . ':!*.md'
```

## Revisión del 31/12/2026 (auditoría, ítem L8)

Revisado sobre `main` más los cambios de la auditoría del 31/12 (`docs/auditoria-2026-12-31.md`, ítems L1, L2, O2, O6, P1, P2, G4, G5). Superficies nuevas desde la revisión anterior: resumen semanal (`weekly-summary`), temas puente (`bridge-topics`), prueba del planificador (`planner_trial()`), proyecto en la mira (`set_project_aim()`, `aim` en `/today`), "Estoy trabado" (`/spark` modo `stuck`), segunda chance del onboarding (`/spark` modo `retry`) y los avisos que rotan (`send-pushes`). Mismos ejes: autenticación, RLS, cupos que se puedan saltear, inyección de prompt (lo de afuera y lo que escribe la persona es dato, nunca instrucción) y logs con contenido.

| # | Hallazgo | Severidad | Estado |
|---|---|---|---|
| 14 | `/today` con `aim`: cada cambio de mira borraba el gancho pendiente y generaba otro sin pasar por `consume_credit()`. Alternando proyecto y "libre por hoy" salían ~300 llamadas a la IA por hora | Alta (costo) | Arreglado |
| 15 | El mismo camino borraba la diaria sin mirar el consentimiento para la IA (la persona se quedaba sin gancho) y regeneraba aunque `project_aim_enabled` estuviera apagado | Media | Arreglado |
| 16 | Segunda chance (`retry`): no pasaba por `consume_credit()` y la condición se leía y se escribía en dos pasos; dos pedidos simultáneos pasaban los dos | Media (costo) | Arreglado |
| 17 | Planificador: el resumen del hilo (texto que escribió el modelo con lo que dijo la persona) entraba al prompt sin delimitar ni escapar | Baja | Arreglado |
| 18 | La guarda de funciones `security definer` de `01_rls.sql` no listaba `answer_followup`, `planner_trial` ni `set_project_aim` (el test fallaría al correrlo) | Baja | Arreglado |
| 19 | `02_cuotas.sql` quedó viejo respecto de los cupos de los pasos 92, 99, 102 y 103 (planificador free total 10, filas nuevas de `credit_status`) | Baja (tests) | Pendiente |

### Lo que se revisó y está bien

**Autenticación.** `weekly-summary`, `bridge-topics`, `today`, `spark` y `planner` validan el token con `requireUser`; `send-pushes` y `daily-sparks` exigen la clave de servicio. Los invitados no tienen resumen semanal, temas puente ni "Estoy trabado" (`account_required` o respuesta vacía).

**Funciones de la base.** Las `security definer` que llama la app son once y todas toman el usuario de `auth.uid()`: `answer_followup`, `capture_concept`, `create_project`, `credit_status`, `delete_my_account`, `export_my_data`, `move_concept`, `planner_trial`, `register_push_token`, `save_spark` y `set_project_aim` (esta además valida que el proyecto sea de la persona). Las nuevas de esta revisión (`claim_first_retry`, `claim_comeback_push`, `due_spark_pushes`, `due_weekly_nudge_pushes`) son solo service role, con `revoke` explícito a `anon` y `authenticated` y `search_path` fijo. `match_concepts`, `pending_followup` y `planned_ideas_count` son `security invoker`.

**Cupos.** Resumen semanal (`weekly_summary`), temas puente (`bridge_topics`), "Estoy trabado" (`stuck`) y planificador pasan por `consume_credit()` antes de llamar a la IA y devuelven el cupo si la IA falla antes de responder. "Estoy trabado" con razón `start` no llama a la IA (elige una pregunta fija) pero igual consume cupo.

**Inyección de prompt.** Los textos de la persona y de afuera pasan por `asPromptData` dentro de bloques delimitados: ganchos y principios en `weekly.v1`, ejemplos en `bridge.v1` (el nombre del dominio sale de la lista cerrada `domains`, no lo escribe la persona), proyecto y nota de "Estoy trabado" en `projectBrief`, conceptos en `spark.v1`/`spark.v2` y el contexto del planificador. Las push no pasan por la IA: el único dato de la persona que llevan es el nombre de la categoría del gancho, como pista, nunca el texto de una nota.

**Logs.** Revisados los `console.*` de las funciones nuevas: JSON con función, nivel, códigos, ids y cantidades. Analytics manda el id del texto de la push (`copy: "d2"`), nunca el texto. Los tests de `/capture` y `/spark` comprueban que los logs no llevan el contenido de la nota.

### Detalle de los arreglos

14. **Cambio de mira con cupo** (migración `20261231120000_cupos_mira_y_segunda_chance.sql`, `today/index.ts`). Nuevo tipo de cupo `aim_change`: 3 por día en todos los planes. Cambiar la mira siempre se guarda; regenerar la diaria pendiente consume uno y, sin cupo, la diaria queda como estaba hasta mañana. La respuesta trae `aim: { regenerated, limit_reached }`. Si la generación falla o no hay par, se devuelve el cupo. Tests: `_tests/today.test.ts`.
15. **Consentimiento y flag** en el mismo camino: la diaria solo se borra y se rehace con `ai_consent_at` y con `project_aim_enabled` prendido.
16. **Segunda chance atómica** (misma migración, `spark/index.ts`, `_shared/first-retry.ts`). `claim_first_retry(p_user)` bloquea la fila del perfil (`for update`), revisa los últimos ganchos y consume el cupo `first_retry` (2 en total, de por vida) en la misma transacción: el segundo pedido simultáneo espera el bloqueo y ve el cupo ya usado. Se devuelve el cupo si no hay par, si la IA falla o si no se creó el gancho. Tests: `_tests/spark.test.ts` (incluida la carrera).
17. **Resumen del planificador** (`planner/index.ts`): va dentro de `<resumen>` y pasa por `asPromptData`.
18. **Guarda de funciones** (`tests/database/01_rls.sql`): lista actualizada a las once de arriba.

### Pendiente

- `tests/database/02_cuotas.sql` y los pgTAP nuevos (`22_auditoria_cupos_y_avisos.sql`) no se corrieron: en esta máquina no hay Docker para `supabase test db`. Correrlos en CI o con el stack local antes de aplicar las migraciones al remoto, y poner al día `02_cuotas.sql`.
- La demo web (`demo-spark/prompt.ts`) todavía pide un gancho "accionable esta semana"; no se tocó porque es la superficie pública con su propio anti-abuso.
