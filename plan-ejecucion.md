# Lumbre: plan de ejecución del backlog

Cómo se trabaja el backlog de Linear (proyecto **Lumbre**, issues MAT-199 a MAT-320) de a **un paso por sesión**. Las decisiones de producto están en `plan.md`; si algo de acá lo contradice, manda `plan.md`.

## Cómo se ejecuta cada paso

1. Leer este archivo y tomar el **primer paso sin tildar** cuyo "Necesita" esté cumplido. Si está bloqueado por una tarea tuya (H1, H2…), avisar y proponer el siguiente paso desbloqueado.
2. Pasar sus issues a **In Progress** en Linear.
3. Hacer el trabajo y verificarlo contra "Listo cuando" (tests, build, preview o revisión del documento).
4. Commit en git (a partir del paso 1).
5. Comentar en cada issue qué se hizo y dónde quedó, y pasarlo a **Done**.
   - Los pasos marcados **prep** preparan material para una tarea tuya: el issue no se cierra, queda con el material en un comentario.
6. Tildar el paso acá con la fecha y una línea de notas. Fin de la sesión.

**Prioridad actual (27/9/2026):** el bloque D (iOS) se adelantó y se hace ahora con datos de prueba (`MockLumbreAPI`), para validar lo visual antes de tener backend. Se toman primero los pasos sin tildar del bloque D que no dependan del backend; el 43 (cliente real) y el 59 (TestFlight) esperan al bloque C y a H1. Los bloques A, B y C siguen pendientes en su orden.

Reglas:
- Un paso que resulta más grande de lo previsto se parte acá mismo (16a, 16b) en vez de estirar la sesión.
- Si un paso obliga a tomar una decisión que no está en `plan.md`, se pregunta antes de seguir.
- Cada bloque termina con una **compuerta** (el criterio de salida de la fase). El primer paso del bloque siguiente la revisa.

---

## A. Arranque (F0 Validar)

- [x] **1. Monorepo, git y CLAUDE.md** · MAT-321 · ✅ 2026-09-27: estructura armada, design system en `design/system/`, esquema en `backend/db/`, plan maestro y backlog en `docs/`; issues MAT-321 a MAT-324 creados; push a GitHub.
  Estructura `/ios`, `/android`, `/backend`, `/design`, `/web`, `/docs`; mover `design-system/` y `db/` a su lugar y actualizar las rutas del README; `CLAUDE.md` con las reglas del proyecto y un puntero a este plan; `.gitignore`; primer commit. Crear en Linear los issues que faltan (ver "Issues a crear").
  Listo cuando: el repo tiene su primer commit, las rutas del README funcionan y los issues nuevos existen.
- [x] **2. Métrica norte y plan de eventos** · MAT-218 · ✅ 2026-09-27: `docs/analytics.md` con la definición de activo, 10 métricas, ~50 eventos y reglas de privacidad; quedan 3 decisiones abiertas en su §10.
  `docs/analytics.md`: métrica norte, eventos con propiedades y nombres idénticos en iOS y Android, funnels de activación y de Pro.
- [x] **3. Kit de entrevistas** · prep MAT-212 · ✅ 2026-09-27: guía, reclutamiento y plantilla en `docs/entrevistas/`. Además, 12 entrevistas simuladas para ensayar la guía (no cuentan para la compuerta); la guía quedó en versión 2 con lo aprendido.
  Guion, filtro de reclutamiento (4 devs, 4 creadores, 4 emprendedores), mensaje de invitación y plantilla de síntesis.
- [x] **4. Paquete de trámites** · MAT-214, prep MAT-213, MAT-216, MAT-217 · ✅ 2026-10-16: Chequeo del 13/10 en `docs/tramites/`: el nombre está tomado en casi todos lados y hay tres Lumbre de software (diario iOS, tutor de IA argentino, SaaS inmobiliario); lumbre.app es de un tercero. Brief para el abogado, cuentas en orden y preguntas al contador listos.
  Chequeo real de dominios, handles y nombre en tiendas (cierra MAT-214); brief para el abogado (INPI, USPTO, EUIPO, clases 9 y 42, alternativas); lista de cuentas en orden, con el D-U-N-S primero porque tarda; preguntas para el contador.
- [ ] **5. Landing con waitlist y referidos** · MAT-215 (parte 1), MAT-220 · Adelantado el 2026-10-16: landing estática en `web/` con fila, referidos confirmados (+10 puestos), doble opt-in y anti-abuso, probada en local. Falta publicar (H1).
  Sitio en `/web` con la marca, tabla `waitlist` con código de referido y posición en la fila, email de confirmación.
  Necesita: H1 para publicarla (se puede construir en local antes).
- [ ] **6. Demo web de chispa** · MAT-215 (parte 2) · Adelantado el 2026-10-16: Edge Function `demo-spark` con el prompt `demo_spark.v0`, una chispa por email por día y límites por IP, probada en local. Faltan la clave de Anthropic y publicar (H1).
  Pegás dos ideas y aparece una chispa. Edge Function con un prompt v0, límite por email y por IP, una chispa por día por email.
  Necesita: H1 (clave de Anthropic y proveedor de email).
- [x] **7. Kit de build in public** · prep MAT-219 · ✅ 2026-10-16: `docs/build-in-public/`: calendario de 4 semanas, 20 chispas del día, plantillas por red y plantilla visual HTML con 3 formatos.
  Calendario de 4 semanas, 20 "chispas del día" escritas, plantillas de post por red y plantilla visual.

**Compuerta F0:** Lumbre confirmado como marca, 150+ en la waitlist, 3 dolores repetidos en las entrevistas.

## B. Diseño (F1)

- [x] **8. Wordmark en curvas y exportes del ícono** · MAT-222 · ✅ 2026-10-13: con la identidad neuronal nueva. Wordmark en curvas desde la Fraunces variable (ahora empaquetada en LumbreDesign); PNG de iOS en el AppIcon del proyecto y en `design/system/logo/exportes/`, Android adaptive + monochrome por densidad y Google Play 512. Todo sale de `design/system/identidad/generar.py`.
  Wordmark pasado a trazos con Fraunces; PNG de iOS 1024 (claro, dark y tinted) y de Android (adaptive foreground/background y monochrome).
- [x] **9. Tokens listos para Figma** · prep MAT-221 · ✅ 2026-10-16: `design/figma/`: plugin "Lumbre tokens" y JSON DTCG desde `tokens.json` (Gris/Grafito, tipografía iOS/Android). Falta importarlo en Figma (H5).
  `tokens.json` exportado como variables de Figma con modos oscuro y claro, más instrucciones de importación.
- [x] **10. Copy es/en de todas las pantallas** · MAT-226 · ✅ 2026-10-16: `design/copy/`: 621 textos es/en y `copy.py` para String Catalog y `strings.xml`. El catálogo de iOS estaba vacío (el copy vive en los .swift): se carga cuando la app lo adopte.
  Archivo de claves en `design/copy/` que después alimenta los String Catalogs y `strings.xml`.
- [x] **11. Estados vacíos, error, offline y contenido inaccesible** · MAT-227 · ✅ 2026-10-16: `design/estados/`: 67 estados con especificación, copy es/en y mockups iOS/Android.
  Especificación, copy y mockups HTML de cada estado.
- [x] **12. Coreografía del reveal** · MAT-225 · ✅ 2026-10-16: `design/reveal/`: línea de tiempo de 900 ms con háptico a los 650, prototipo animado con Reducir movimiento y las diferencias con `SparkReveal.swift`.
  Tiempos, curvas y hápticos del reveal de 900 ms, más un prototipo HTML animado con la variante de Reducir movimiento.
- [x] **13. Tarjeta para compartir y widget** · MAT-228, MAT-229 · ✅ 2026-10-16: `design/compartir/`: tarjeta 1080×1920 y widgets de iOS y Glance en tamaño real.
  Mockups HTML en tamaño real (historia 1080×1920; tamaños de widget de iOS y de Glance).
- [x] **14. Prototipo navegable del loop** · MAT-223 · ✅ 2026-10-16: `design/prototipo/`: loop clickeable iOS/Android con los dos caminos de entrada y panel para el test. Lo que puede hacer el invitado está en `invitado.md`, a confirmar.
  HTML clickeable: onboarding → Hoy → Capturar → Bóveda → detalle → paywall, con selector iOS/Android. Incluye los dos caminos de entrada (crear cuenta o entrar como invitado) y define qué puede hacer el invitado y cuándo se le pide la cuenta. Se publica para el test.
- [x] **15. Kit de test del prototipo y del ícono** · prep MAT-224, MAT-210 · ✅ 2026-10-16: `design/test/`: guion, test del ícono solo y planilla para 5 personas. El test lo corrés vos (H6).
  Guion de tareas, preguntas sobre el ícono solo y planilla de resultados.

**Compuerta F1:** 4 de 5 testers completan el onboarding y guardan una idea sin ayuda.

## C. Backend e IA (F2)

Todo arranca en local con Supabase CLI y Docker; los entornos remotos se conectan en el paso 41.

- [x] **16. Supabase local y migraciones** · MAT-230 (parte 1) · ✅ 2026-09-27: migración base con RLS reforzado (el usuario ya no puede cambiarse el plan, gastar cuota ajena ni insertar conceptos directo), seed con usuarios A y B, puertos 555xx para convivir con Ronda. `backend/db/schema.sql` quedó reemplazado.
  `supabase init` en `/backend`, `schema.sql` pasado a migraciones, seed y scripts de arranque. Renombrar `concepts.is_guest` a `from_library` para no confundirlo con el usuario invitado, y usar en `creative_profiles` los mismos slugs que `docs/analytics.md`.
- [x] **17. RLS y tests "usuario A no ve datos de B"** · MAT-232 · ✅ 2026-09-27: 35 tests de pgTAP en `backend/supabase/tests/database/01_rls.sql`, más una guarda que falla si una tabla nueva no tiene RLS. Verificado rompiendo permisos a propósito.
  pgTAP sobre cada tabla con datos de usuario.
- [x] **18. Cuotas** · MAT-233 · ✅ 2026-09-27: chispas extra ganadas (antes free las pedía sin ganarlas), plan `guest` por sesión anónima, `refund_credit()` y `credit_status()`. 26 tests de pgTAP y una prueba de 50 llamadas simultáneas, que falla con una versión no atómica.
  `consume_credit()` atómico, `plan_limits` cargado con los valores de `plan.md` (más límites para invitados), `usage_ledger` y un test de concurrencia.
- [x] **19. CI del backend** · MAT-254 (parte 1) · ✅ 2026-09-27: `.github/workflows/backend.yml` (Postgres desde cero, lint, pgTAP y concurrencia). Verificado en local desde una base vacía. En GitHub todavía no corre: la cuenta tiene Actions bloqueado por facturación (H13).
  GitHub Actions corre las migraciones y los tests en cada PR.
  Necesita: H2.
- [x] **20a. Auth: invitado, email mágico y perfil** · MAT-231 · ✅ 2026-09-27: sesión anónima con límites propios, vinculación de email sin perder datos, email mágico con vuelta a `lumbre://auth-callback`, perfil automático con zona e idioma del teléfono y limpieza diaria de invitados abandonados. 15 tests de pgTAP y una prueba de punta a punta con la API de Auth y Mailpit, que también corre en CI. Migración aplicada en `lumbre-dev`; faltan sus ajustes de Auth en el dashboard (H14).
- [ ] **20b. Auth: Apple y Google** · MAT-231
  Activar los dos proveedores con las credenciales y probar el flujo nativo (`signInWithIdToken`) y `linkIdentity()` para invitados. Ya están configurados en `config.toml` y apagados.
  Necesita: H1 (credenciales de Apple y Google).
- [x] **21. Lista cerrada de dominios** · MAT-234 · ✅ 2026-09-28: 25 dominios con descripciones para embeber e íconos de iOS y Android (verificados), en `20260927230000_dominios.sql`; `urbanismo` pasó a `arquitectura`. 6 tests de pgTAP. Aplicada en `lumbre-dev`.
  20 a 25 dominios con una descripción cada uno, pensada para embeberla; seed. Desde el 27/9 los dominios no se muestran: quedan por debajo de las categorías propias del usuario.
- [ ] **22. Elegir el modelo de embeddings** · MAT-235
  Comparar 2 o 3 candidatos multilingües con un set chico de pares es/en; decisión documentada.
  Necesita: H1 (claves).
- [x] **23. Gateway de IA** · MAT-246, MAT-247 (parte 1) · ✅ 2026-10-16: gateway en `_shared/ai/` con reintentos, respaldo, topes en dólares y `llm_calls`. Con Anthropic falta probarlo con clave (H1).
  Módulo compartido de Edge Functions: reintentos, backoff, modelo de respaldo, tope diario en dólares y registro de cada llamada en `llm_calls`.
- [x] **24. Endpoint de captura** · MAT-236 · ✅ 2026-10-16: `/capture` completo (valida, cobra, destila si se pide, embebe y clasifica); voz y OCR llegan como texto. Sin consentimiento para IA guarda sin destilar.
  Texto, voz, selección y OCR; limpieza del texto; límite de 30 por día. Adelantado el 27/9: `capture_concept()` en la base ya guarda textos y links con la categoría y la cuota. Falta la Edge Function que suma embedding y destilación.
- [x] **25. Destilación** · MAT-237 · ✅ 2026-10-16: `distill.v1` con confianza alta/media/baja y devolución del cupo si falla. Con Haiku real falta H1.
  Haiku 4.5 con JSON estructurado y nivel de confianza (alta se guarda, media queda en borrador, baja cae a "¿Qué idea te deja esto?").
- [x] **26. Lectura de links** · MAT-238 · ✅ 2026-10-16: `_shared/links.ts` con SSRF cerrado también en los redirects y contenido externo delimitado como datos.
  Contenido más Open Graph, priorizando lo que llegó en la captura; el contenido externo se trata como datos.
- [x] **27. Clasificación de dominio por embedding** · MAT-240 · ✅ 2026-10-16: categoría → dominio por embedding (60% nombre, 40% conceptos) y los conceptos lo heredan. La calidad final depende del paso 22.
  Clasifica cada categoría del usuario en un dominio (por el embedding de su nombre y sus conceptos), y el concepto lo hereda.
- [x] **28. Emparejamiento** · MAT-241 · ✅ 2026-10-16: `pick_spark_pair` con banda por usuario, pares únicos, descanso de 3 días y top 20; tests con vectores sintéticos.
  Banda media por usuario, pares únicos, descanso de 3 días y elección entre los 20 mejores; tests con datos sintéticos.
- [x] **29. Set de evaluación y harness** · MAT-243 (parte 1) · ✅ 2026-10-16: `backend/eval/`: 500 pares (100 por perfil), harness con el pedido de producción, planilla para puntuar y `score.ts`. Puntuar es el paso 30 (H6).
  100 pares por perfil, un script que genera las chispas y una planilla para puntuar "sorprende" y "sirve".
- [ ] **30. Prompt de chispa** · MAT-243 (parte 2)
  Iterar el prompt con tus puntajes hasta un promedio de 3,5 o más; prompt versionado. Sumar un autochequeo de coherencia (el "guardián del absurdo", 2026-10-17): si la chispa no se sostiene, se descarta y se genera otra.
  Necesita: H6.
- [x] **31. Biblioteca de conceptos invitados** · MAT-242 · ✅ 2026-10-16: biblioteca ampliada a ~30 conceptos por perfil, de al menos 14 dominios y sin el mundo propio del perfil.
- [ ] **32. Batch nocturno y push** · MAT-244 · Adelantado el 2026-10-16: `daily-sparks` por zona horaria (local o Batches API), cada minuto desde la prueba de carga, y `send-pushes` que sin claves registra. Faltan claves de APNs (H1), Anthropic real y FCM con Android. Usa `spark_jobs` en vez de pgmq (a confirmar).
  pg_cron por zona horaria, Batches API, pgmq, APNs y FCM.
  Necesita: H1 (claves de push).
- [ ] **33. Moderación y reporte de contenido IA** · MAT-249 · Adelantado el 2026-10-16: moderación heurística de entrada y salida y reportes en `content_reports`. Falta un clasificador real antes del lanzamiento.
- [x] **34. Imágenes y PDFs** · MAT-239 · ✅ 2026-10-16: adjuntos en `capture-temp` (20 MB) con límites antes del modelo, borrado siempre y huérfanos a la hora.
- [x] **35. Planificador (backend)** · MAT-245 · ✅ 2026-10-16: SSE, Haiku o Sonnet según el modo, prompt caching y resumen cada 10 mensajes; método Disney.
  Streaming, Haiku o Sonnet según el modo, prompt caching y resumen incremental del hilo.
- [x] **36. Webhook de RevenueCat** · MAT-248 · ✅ 2026-10-16: idempotente por evento, solo entitlement pro, rechaza sin secreto. Falta configurarlo en RevenueCat (H1).
- [x] **37. Exportar datos, borrar cuenta y job de borrado** · MAT-252, MAT-251 · ✅ 2026-10-16: `export_my_data()`, `delete_my_account()` y los jobs de retención (invitados, texto crudo, web).
- [x] **38. Tablero de costos y alertas** · MAT-247 (parte 2) · ✅ 2026-10-16: vistas `llm_cost_dashboard`/`month`/`signals`, `cost_alerts` diario y `scripts/costos.sh`. Las alertas no salen por mail ni Slack.
- [x] **39. Contrato OpenAPI y clientes generados** · MAT-250 · ✅ 2026-10-16: `openapi.yaml` al día, test de contrato en CI y `scripts/generate-clients.sh` (Swift y Kotlin). La app sigue con su cliente a mano.
- [x] **40. App Attest y Play Integrity (verificación en el servidor)** · MAT-253 (parte 1) · ✅ 2026-10-16: App Attest (atestación y aserciones) y Play Integrity en `_shared/attest/`, detrás de `LUMBRE_ATTESTATION=off/report/enforce`. Falta probar con dispositivo y Play (H1).
- [ ] **41. Entornos remotos y deploy a staging** · MAT-230 (parte 2) · Adelantado en parte el 2026-09-27: `lumbre-dev` (`udewtaksxfnnchuhydnr`) creado en São Paulo, con las 3 migraciones y datos de prueba; verificado por SQL y por la API pública. Faltan staging y prod.
  Conectar dev, staging y prod; deploy a staging; medir el costo real por chispa en `llm_calls`.
  Necesita: H1.

**Compuerta F2:** evaluación ≥ 3,5 y chispa < US$ 0,005.

## D. iOS (F3)

Adelantado: se hace con datos de prueba. Las pantallas llaman a `LumbreAPI`; hoy responde `MockLumbreAPI` y en el paso 43 se cambia por el cliente real.

- [x] **42. Setup iOS** · MAT-255, MAT-272 (parte iOS) · ✅ 2026-09-27: proyecto con carpetas sincronizadas, LumbreDesign (tokens generados, tipografía, 5 componentes) y LumbreCore (modelos, `LumbreAPI`, mock, tests). Falta el archivo de Fraunces: usa New York como respaldo.
  Proyecto de Xcode, paquetes LumbreDesign y LumbreCore, generador de tokens a Swift, Fraunces incluida, String Catalog cargado con el copy del paso 10.
- [ ] **43. LumbreCore** · MAT-322, MAT-253 (parte iOS) · Adelantado en parte el 2026-09-27: `SupabaseLumbreAPI` sobre supabase-swift, conectado a `lumbre-dev`, con sesión en Keychain, un solo login compartido y login de desarrollo en Debug. Faltan Apple, Google y email en la UI (con el onboarding), la caché en SwiftData, App Attest y el cliente de las Edge Functions. · Ampliado el 2026-10-16: App Attest del lado de la app, cuenta con email, consentimiento en la cuenta y sesión en el Keychain compartido. Faltan Apple y Google (H1).
  Cliente de la API, auth (Apple, Google, email), sesión en Keychain, caché en SwiftData y App Attest.
- [ ] **44. Analytics y crashes** · MAT-270
  PostHog y Sentry con los eventos del paso 2. Va antes de las pantallas para que cada una se instrumente al construirse.
- [x] **45. TabView flotante y botón Capturar** · MAT-258 · ✅ 2026-09-27: Liquid Glass con Capturar separado a la derecha (lugar de la pestaña de búsqueda). Además quedaron versiones visuales con datos de prueba de Hoy, Bóveda, Perfil y la sheet de Capturar; sus pasos (47, 48, 51, 57) siguen abiertos para la funcionalidad completa.
- [x] **46. Onboarding** · MAT-256 · ✅ 2026-10-16: cuenta con email (flag `account_email`), copy neuronal y consentimiento para IA en el recorrido. Apple y Google con el 20b.
  Perfil, semillas, hora de la chispa, permiso de push y registro del token; crear cuenta o entrar como invitado.
- [x] **47. Hoy con reveal y contador** · MAT-257 · ✅ 2026-10-16: reveal en modal con Reducir movimiento; sin consentimiento no pide la chispa. 2026-10-17: coreografía del paso 12 aplicada (900 ms, háptico a los 650, cierre con fundido, cruz de 44 pt, `entry` de push y widget; flag `reveal_synapse`) y el contador pasa a usado después del reveal.
- [x] **48. Sheet de Capturar y cola offline** · MAT-259 · ✅ 2026-10-16: ya estaba completo; sin consentimiento no ofrece destilar y las animaciones respetan Reducir movimiento.
- [x] **49. Share Extension** · MAT-260 · ✅ 2026-10-17: Share Extension con texto, links, selección de Safari, imagen y PDF. Probada en el simulador: desde Fotos aparece "Lumbre" en la hoja de compartir, pide la idea y la categoría, y la neurona llegó a la base local directo con la sesión compartida. Falta probarla en un dispositivo con el App Group firmado (H1).
- [x] **50. OCR con VisionKit** · MAT-261 · ✅ 2026-10-16: VisionKit y Vision ya estaban; revisado sin cambios.
- [x] **51. Bóveda con búsqueda y filtros** · MAT-262 · ✅ 2026-10-16: búsqueda, filtros, borradores y estados ya estaban; revisado en AX5.
- [x] **52. Detalle de chispa y de concepto** · MAT-263 · ✅ 2026-10-16: "No me sirve" con motivo ya estaba; la chispa elegida pide consentimiento y los títulos se apilan en AX5.
  Incluye el feedback "No me sirve" con motivo.
- [x] **53. Planificador** · MAT-264 · ✅ 2026-10-16: sin consentimiento no manda; `account_required` ofrece cuenta; scroll con Reducir movimiento.
- [ ] **54. Paywall y RevenueCat** · MAT-265
  Necesita: H1 (RevenueCat y productos en App Store Connect).
- [x] **55. Widget y App Intents** · MAT-266, MAT-267 · ✅ 2026-10-16: widget de la chispa de hoy y de captura (todos los tamaños, pantalla bloqueada y control de iOS 18), App Intents y atajos de Siri, links `lumbre://`. Falta probarlo en dispositivo.
- [x] **56. Tarjeta para compartir** · MAT-268 · ✅ 2026-10-16: 1080×1920 con la chispa centrada. 2026-10-17: margen de 340 y categoría en una línea (flag `share_card_safe_zones`) y formato feed 1080×1350 como segunda opción (flag `share_card_feed`).
- [x] **57. Perfil y ajustes** · MAT-269 · ✅ 2026-10-16: "Crear cuenta" con email; cerrar sesión y borrar la cuenta limpian el consentimiento.
  Incluye exportar datos y borrar cuenta.
- [ ] **58. Accesibilidad** · MAT-271 · Adelantado el 2026-10-16: AX5 revisado en Hoy, Red, Perfil y Capturar (dos cortes arreglados) y Reducir movimiento en Capturar, planificador y chispa. 2026-10-17: AX5 recorrido también en detalle, planificador, paywall y onboarding, y la app en inglés. Falta VoiceOver en dispositivo.
  VoiceOver, Dynamic Type al máximo y Reducir movimiento en todas las pantallas.
- [ ] **59. fastlane y TestFlight interno** · MAT-254 (parte 2)
  Necesita: H1 (Apple Developer).

**Compuerta F3:** loop completo en TestFlight interno, sin crashes en 7 días de uso propio (H7).

## E. Beta iOS (F4)

- [x] **60. Kit de beta** · prep MAT-273, MAT-274 · ✅ 2026-10-16: `docs/beta/`: invitación, notas de TestFlight, encuesta de los 7 días, guion de llamadas y tablero de D1/D7 definido.
  Invitación a la waitlist, notas de TestFlight, encuesta de los 7 días, guion de llamadas y tablero de D1/D7 en PostHog.
- [ ] **61. Iterar con datos reales** · MAT-275
  Prompts, onboarding y hora de la chispa, a partir de los datos y el feedback de la beta.
  Necesita: H8 (unas 2 semanas de beta).

**Compuerta F4:** D7 ≥ 15%. Si D7 < 10%, no se arranca Android hasta arreglar el loop.

## F. Endurecer (F6)

- [x] **62. Revisión de seguridad** · MAT-293 · ✅ 2026-10-16: parte de backend e iOS en `backend/SECURITY-REVIEW.md`: 11 hallazgos arreglados (incluido el consentimiento para IA en el servidor) y 3 riesgos anotados. Suite completa en verde. La de Android va en el 86.
  RLS, claves, App Attest, rate limits y logs sin contenido de notas. La parte de Android se repite en el paso 86.
- [x] **63. Prueba de carga del batch (10x)** · MAT-294 · ✅ 2026-10-17: 10x completo, 5.000 usuarios × 20 conceptos: 5.000 chispas en 56 s (27 llamadas de 200, 0 errores) y 5.000 push en 12 s. El cron pasó de 15 min a cada minuto (de ~800 a ~12.000 usuarios por hora). Ver `backend/LOAD-TEST.md`.
- [x] **64. Borradores de términos, privacidad y consentimiento para IA** · MAT-295 · ✅ 2026-10-16: `docs/legal/`: borradores es/en de privacidad, términos y consentimiento para IA, coherentes con el backend. Esperan al abogado (H3).
  Para que los revise el abogado (H3).
- [x] **65. Privacy manifest, etiquetas de App Store y Data safety de Play** · MAT-296 · ✅ 2026-10-16: `PrivacyInfo.xcprivacy` y las respuestas de App Privacy y Data safety en `docs/tiendas/`.
- [x] **66. Fichas de tienda es/en y capturas de iOS** · MAT-297 · ✅ 2026-10-17: fichas es/en y guion en `docs/tiendas/`; las 7 capturas de iOS en español y en inglés (1320×2868) en `design/tiendas/capturas/`, compuestas con `componer.sh`. Para el inglés, los datos de prueba se pasan con `-mockLanguage en`. De paso: el título de la chispa en Hoy ya no se corta y "Planificador" tiene su traducción.
  Las capturas muestran el choque, no la lista. Las de Android se hacen en el paso 86.

**Compuerta F6:** checklist de deploy de App Store de `plan.md` §10 completo.

## G. Lanzamiento iOS (F7)

- [ ] **67. Paquete de revisión de App Store** · MAT-299 · Adelantado el 2026-10-16: notas para el revisor, procedimiento de la cuenta demo y checklist de §10 en `docs/lanzamiento/revision-app-store.md`. Falta crear la cuenta.
  Cuenta demo con Pro, notas para el revisor y el checklist revisado.
- [x] **68. Kit de lanzamiento iOS** · MAT-301, prep MAT-300, MAT-302, MAT-303 · ✅ 2026-10-16: `docs/lanzamiento/`: Product Hunt, comunidades, email a la waitlist, pitch de featuring y mensaje para los creadores.
  Product Hunt, posts para comunidades, email a la waitlist, pitch de featuring y mensaje para los 20 creadores.

**Compuerta F7:** crash-free > 99,5% y costos de IA dentro de lo previsto.

## H. Android (F5)

Android va después del lanzamiento de iOS en vez de solaparse como en `plan.md` §9: con una sola persona, solapar no ahorra tiempo, y el resultado de la beta decide si se hace Android. Si preferís el orden de `plan.md`, este bloque se mueve antes del F.
Necesita: H9 (Android Studio y SDK, que hoy no están instalados).

- [ ] **69. Setup Android** · MAT-276, MAT-272 (se cierra acá)
  Módulos Gradle, Hilt, ColorScheme generado desde `tokens.json`, `strings.xml` desde el copy del paso 10.
- [ ] **70. Core Android** · MAT-323, MAT-324, MAT-253 (parte Android)
  Cliente de la API, auth, almacenamiento cifrado, Room, PostHog, Sentry y Play Integrity.
- [ ] **71. Floating toolbar y FAB** · MAT-279
- [ ] **72. Onboarding** · MAT-277
- [ ] **73. Hoy con reveal** · MAT-278
- [ ] **74. Capturar e intent ACTION_SEND** · MAT-280
- [ ] **75. Cola offline con WorkManager** · MAT-281
- [ ] **76. OCR con ML Kit y Document Scanner** · MAT-282
- [ ] **77. Bóveda** · MAT-283
- [ ] **78. Detalle de chispa y de concepto** · MAT-284
- [ ] **79. Planificador** · MAT-285
- [ ] **80. Paywall con Play Billing** · MAT-286
- [ ] **81. Widget con Glance** · MAT-287
- [ ] **82. Tarjeta para compartir** · MAT-288
- [ ] **83. Perfil y ajustes** · MAT-289
- [ ] **84. Accesibilidad** · MAT-291
- [ ] **85. Baseline Profiles y gama media** · MAT-290
- [ ] **86. Preparación de Play** · prep MAT-292
  fastlane supply, capturas de Android, revisión de seguridad de la app Android e invitación para los 12+ testers.

**Compuerta F5:** paridad con iOS, arranque en frío < 1,5 s en gama media y prueba cerrada cumplida (H10).

## I. Lanzamiento Android (F8)

- [ ] **87. Kit de lanzamiento LATAM y rollout** · MAT-305, prep MAT-304
  Campaña con creadores regionales y prensa tech, y la guía de rollout 10% → 50% → 100% mirando Android Vitals.

**Compuerta F8:** ANR y crashes por debajo de los umbrales de Play Vitals.

## J. Ideas nuevas (agregadas el 2026-10-17)

Salen de una lista de ideas revisada el 2026-10-17; las elegidas están en `plan.md` §4 (versión 1.1). Van en orden de valor. Cada una detrás de su feature flag, con sus eventos en `docs/analytics.md`, en iOS primero (Android las toma al llegar a su paso). Las que no dependen de cuentas (88, 90, 93) se pueden adelantar antes del lanzamiento si sobra tiempo.

- [x] **88. La chispa guardada se vuelve neurona** · flag `spark_neuron` · ✅ 2026-10-17: migración `20261017100000_chispa_neurona.sql` (`save_spark()` con `p_as_neuron`, apagable con `app_config.spark_neuron_enabled`; dominio por cercanía al embeberse; `spark_pairs`/`create_spark` y `/spark` pick nunca la cruzan con sus padres; no cuenta para la extra), pgTAP `12_chispa_neurona.sql`, e2e, y en iOS "Nació de una chispa" con "Ver la chispa original". Falta verlo a ojo en el simulador.
  Al guardar una chispa se crea una neurona con su título y su cuerpo (embebidos en el servidor) y la referencia a sus dos neuronas de origen. El emparejamiento nunca la cruza con sus padres; no gasta cupo de captura ni suma para la chispa extra (si no, guardar chispas daría chispas). En la Red se ve con "Nació de una chispa" y desde ahí se llega a la chispa original. Migración, pgTAP y tests del emparejamiento.
  Listo cuando: una chispa guardada aparece en la Red, puede salir en una chispa nueva con otra neurona y nunca con sus padres.
- [x] **89. Importar notas: Markdown y Apple Notes** · flag `import_notes` · ✅ 2026-10-17: Red › Más › Importar notas (archivos `.md` o una bóveda de Obsidian) y `ImportNotesIntent` para el atajo de Apple Notes, con vista previa (elegir, descartar, categoría por carpeta, tesis editable); las largas se conceptualizan desde la nota entera con Acepto y cupo; cupo `import` de 50 en free e invitado y cada nota cuenta como captura (lo que sobra sigue mañana desde la cola, con aviso). Tests de LumbreCore, pgTAP, e2e de `/capture` y verificado en el simulador con `-mock`. Provisorio: 500 por tanda en Pro y que cuenten para la chispa extra (ios/README.md).
  Markdown: archivos `.md` sueltos o una carpeta de Obsidian (desde Archivos). Apple Notes: un atajo de Atajos que busca las notas y se las pasa a un App Intent de Lumbre (no hay API para leerlas en bloque). Cada nota entra por `/capture`, con la cola offline, y con los límites de §4: 50 en free, ilimitado en Pro. Vista previa antes de importar, con elegir y descartar.
  Decidido el 2026-10-17: las notas largas se conceptualizan con IA (gastan el cupo de conceptualización y necesitan el "Acepto"); si no hay cupo o consentimiento, la tesis es la primera línea, editable en la vista previa. Importar cuenta para el tope de 30 capturas por día: lo que pase del tope queda en la cola y sigue al día siguiente, con aviso.
- [x] **90. Lentes en el planificador** · flag `planner_lenses` · ✅ 2026-10-17: prompt `planner_lens.v1` como bloque aparte sobre planner.v2 (o v1), con la chispa delimitada; `/planner` con `lens`, respuestas con `[[lens:…]]` que no mueven los cuartos de Disney; evento `planner_lens_used` y `lens` en `planner_message_sent`; tests de Deno, e2e (las tres lentes, 400 y 403 sin consentimiento) y verificado en el simulador con `-mockPro`. El formato con el modelo real queda para cuando haya clave de Anthropic.
  Tres atajos más en el planificador (Pro): "Modelo de negocio", "Trama" y "Post". Cada uno es un pedido con su formato de salida, sobre `planner.v2`. Evento con la lente elegida.
  Listo cuando: los tres atajos responden con su formato y respetan el consentimiento para IA.
- [ ] **91. Perilla de distancia** · flag `distance_dial`
  Lineal, Serendipia (por defecto) y Caos al pedir una chispa a mano (extra y Pro); la diaria no cambia. Cada posición corre la banda de `pick_spark_pair` (provisorio: percentiles 20–50, 40–80 y 70–95, a calibrar con el set de evaluación). "Caos" se evalúa aparte con el harness del paso 29.
  Necesita: paso 30 (prompt de chispa evaluado).
- [x] **92. Temas puente** · flag `bridge_topics` · ✅ 2026-10-17: solo Pro; `bridge_domain_pair()` (5 neuronas propias por dominio y como mucho 1 chispa entre los dos, en `app_config`), cupo semanal `bridge_topics` por `consume_credit()`, Edge Function `bridge-topics` con `bridge.v1` que descarta links y obras, tarjeta en la Red y en Hoy (con pocos pares) y eventos `bridge_topics_shown` y `bridge_topic_tapped`. Probado con pgTAP, Deno, e2e y en el simulador con `-mockPro`; queda provisorio tocar un tema (buscar en la web con `x-web-search` o copiar) y los umbrales.
  Si la Red tiene mucho de dos dominios que casi no se cruzaron, Lumbre sugiere 2 o 3 temas para leer que los unan ("bioarte" entre biología y arte). Solo temas, nunca artículos ni links. Una llamada por semana como mucho; se puede sumar al resumen semanal. Se muestra en la Red, y en Hoy cuando quedan pocos pares buenos.
  Decidido el 2026-10-17: solo Pro.
- [x] **93. Swipe en el reveal** · flag `reveal_swipe` · ✅ 2026-10-17: gesto en `design/reveal/` (README §12 y prototipo); en iOS, `UIPanGestureRecognizer` en el scroll del modal (un `DragGesture` le ganaba al scroll en iOS 18), `SparkActionRequest` en `SparkActions`, acciones de VoiceOver y evento `spark_swiped`. Probado en el simulador en los dos sentidos y en AX5; quedan provisorios la rotación, los hápticos, que el swipe cierre el modal y el popover del motivo en iOS 26.
  En el modal, ya revelada (desde los 900 ms): deslizar a la derecha guarda (abre la elección de circuito si está `projects`) y a la izquierda abre "No me sirve" con su motivo. La tarjeta sigue al dedo, con umbral, háptico y vuelta si no llega al umbral; con Reducir movimiento, sin fling. Los botones se quedan y VoiceOver usa acciones (`accessibilityAction`). Primero el gesto en `design/reveal/`.
  Listo cuando: el swipe funciona en los dos sentidos, no choca con el scroll del panel en AX5 y VoiceOver puede hacer lo mismo sin gesto.

Lo demás de la versión 1.1 en adelante (F9) se planifica aparte después del lanzamiento. Si falta tiempo, se recorta en el orden de `plan.md` §4.

---
- [x] **94a. Logo del cuervo en el sistema y en la app** · MAT-325 · ✅ 2026-12-30: el cuervo en `generar.py` (silueta del borrador, ojo calado de radio 3,4), `lumbre-mark.svg`, `lumbre-mark-compacto.svg`, lockups con el wordmark (el ojo calado junto al punto), `lumbre-app-icon.svg` al 80% y mono; exportes de iOS (claro, dark, tinted) en el AppIcon y de Android; `LumbreMark` dibuja el cuervo (`NeuralArt.markCrow`) y el punto del splash sale del ojo; tarjeta para compartir con el cuervo a 96 pt; la neurona en `logo/anteriores/lumbre-neurona-*` y vigente en `MiniNeuron` y la sinapsis hasta el paso 95. Sin flag: el ícono no se puede gatear. Visto en el simulador (iPhone 18 Pro, iOS 27): ícono en la pantalla de inicio, splash cuadro por cuadro con `-splashAt` (el punto sale del ojo, que queda calado) y tarjeta para compartir. La web no se tocó.
- [ ] **94b. Cuervo en las fichas, la web y con personas** · MAT-325 · Necesita: 94a.
  Revisar el ícono dark y tinted en un iPhone con esos modos de ícono (el simulador mostró solo el claro). Rehacer las capturas de tienda si muestran la neurona, subir `playstore-512.png` a Play y el ícono de App Store con la próxima build, y sumar el cuervo a la web (`web/scripts/sync-assets.sh`, sin publicar sin avisar). Probar el ícono solo con 5 personas sin contexto (que se lea como cuervo a 29 px).
  Listo cuando: el ícono nuevo está en las fichas de tienda y en la web, y el test con personas está hecho.
- ~~**94. Logo del cuervo** · MAT-325~~ (partido en 94a y 94b el 2026-12-30)
  Decidido el 2026-12-30: el logo pasa a ser un cuervo de Nueva Caledonia de perfil, negro, con el ojo en `spark` (borrador en `design/exploraciones/opciones-cuervo/`, `cuervo-final-*.svg`). Pasarlo a `design/system/logo/` y a `generar.py`, armar la versión larga con el wordmark (pasado a curvas), rehacer los exportes de ícono de iOS (claro, dark, tinted) y Android (adaptive, monochrome), el ícono de la app, la tarjeta para compartir y el splash, y mover la neurona a `anteriores/`. Probar el ícono solo con 5 personas sin contexto (que se lea como cuervo a 29 px).
  Listo cuando: el ícono nuevo está en la app de iOS y en las fichas de tienda, y el test con personas está hecho.
- [x] **95a. Vocabulario Hallazgos en el copy** · MAT-326 · ✅ 2026-12-30: neurona → hallazgo, Red → Colección, Circuitos → Proyectos; en inglés *discovery*, *Collection* y *Projects* (decidido hoy). Sin flag, como el cambio de octubre. `copy.json` (105 textos reescritos y los del widget y otros 8 que faltaban), los 5 String Catalogs sincronizados y con inglés completo, literales de Swift (app, Share Extension, widgets, push local, mocks y tests), prompts del planificador (`planner.v2`, lentes y proveedor local, sin subir versión), web (sin publicar), fichas y capturas de tienda, borradores legales, READMEs de copy y del sistema, y `CLAUDE.md`. Se quedan a propósito "la red" (conexión) y la bóveda de Obsidian; comentarios, base, tokens y "Gris neurona" no cambian. `copy.py validar` OK (759 textos), 61 tests de Deno OK, build OK y visto en el simulador en español e inglés (pestañas Hoy, Colección, Proyectos; "connect your discoveries").
- [x] **95b. Diseño del universo del cuervo** · MAT-326 · Necesita: 95a. · ✅ 2026-12-30: propuesta aprobada en `design/exploraciones/universo-cuervo/index.html` (generada con `generar.py` y `pagina.py` de esa carpeta): reveal "el roce", cuatro gestos, ramita como hallazgo, contador con la cabeza del cuervo, pestañas, fondos (rama en splash y onboarding, ramitas caídas en encabezados) y estados vacíos. Datos del cuervo con fuente y lista de lo que no se dice. Sin nombre para el cuervo por ahora. Decisiones en `plan.md` §3.
- [x] **95c. El mundo visual del cuervo en la app** · MAT-326 · Necesita: 95b.
  Llevar la propuesta a `generar.py` (formas en `NeuralArt`) y a LumbreDesign: reemplazar la sinapsis del reveal por el roce, `MiniNeuron` por la ramita, `SparkMeter` por la cabeza del cuervo y las ramitas, `NeuralNetworkBackground` por la rama y las ramitas caídas, `NeuralIllustration` por las escenas del cuervo, `ImpulseLoader` por el picoteo y `GrowthConeSynapse` por el roce; íconos de pestaña nuevos y Perfil sin cerebro; gestos del cuervo (ladeo, picoteo, parpadeo, pisar la ramita) con Reducir movimiento. Widget y tarjeta para compartir. Actualizar los documentos y maquetas de `design/` que todavía hablan de neurona, Red y Circuitos (estados, prototipo, identidad, reveal, compartir, guion del test, Figma).
  Listo cuando: ninguna pieza visual ni documento de diseño vigente usa el mundo neuronal para el usuario, y el reveal, Hoy, Colección, Proyectos, el widget y la tarjeta se ven en el simulador con el mundo del cuervo.
  Hecho 2026-12-30: flag `crow_world`. `CrowWorld.swift` (cuervo con ladeo, picoteo y parpadeo; `CrowCounter`, `Twig`, `TwigCross`, `CrowScene`, `PeckLoader`, `CrowKeepsTwig`) y los componentes neuronales dibujan el cuervo con el flag prendido; pestañas `tab-cuervo/ramitas/gancho` y Perfil sin cerebro; widget y tarjeta con el roce. Visto en el simulador: splash, Hoy (antes y después del reveal), reveal, compartir, Colección, Proyectos, onboarding, estados vacíos y widgets renderizados. `identidad.html` y los previews de componentes salen del generador con el cuervo; docs y maquetas de `design/` con el vocabulario nuevo. Pendiente: las maquetas HTML y el prototipo siguen dibujando neuronas (con aviso), y el aviso de "pisar la ramita" no se llegó a capturar en el simulador.

- [x] **95d. La horquilla y el gancho** · Necesita: 95c. Decisiones en `plan.md` §3 ("La horquilla y el gancho"): verbo "hacer gancho", Proyectos con la herramienta escalonada y el nombre Lumbre se mantiene.
  Reemplazar el roce por la horquilla (reveal, Hoy, widget, tarjeta, onboarding), "chispa" por "gancho" en toda la interfaz en español e inglés (app, notificaciones, widgets, Share Extension, web, fichas, legales, prompts y `CLAUDE.md`), "Encender" por "Hacer gancho", el ícono de Proyectos por la herramienta escalonada, la hoja de pandano en el historial (Anteriores) y el pico de cincel en el logo y sus exportes. Detrás de un flag de PostHog.
  Listo cuando: ningún texto vigente dice "chispa" ni dibuja el roce, y el reveal, Hoy, el historial, el widget y la tarjeta se ven en el simulador con la horquilla y el gancho.
  Hecho el 2026-12-30 (MAT-336): el roce pasa a ser la horquilla (`ForkHook`: el mango, la otra ramita y el gancho tallado con el rosa en el nudo) en el reveal, Hoy, el widget, la tarjeta y el onboarding; la hoja de pandano (`PandanusLeaf`) arriba de Anteriores, con un negativo por gancho hecho (hasta 7); Proyectos con `tab-escalonada`; el pico de cincel en el cuervo y en todos los exportes. Lo visual va detrás de `fork_hook`; el vocabulario (chispa → gancho, "Hacé gancho", *Make the hook*) va sin flag, como el cambio del paso 95. Textos en app, widgets, Share Extension, push, prompts, contrato, web, fichas, legales, diseño y `CLAUDE.md`. Probado: build, 169 tests de LumbreCore, 79 de Deno y el simulador (Hoy, reveal, Anteriores, widgets, onboarding y tarjeta). La lente "post" pasó de "Gancho" y "Otros dos ganchos" a "Primera línea" y "Otras dos primeras líneas", para no chocar con el vocabulario. `docs/plan-maestro.html` sigue con el vocabulario viejo por ser histórico.
- [x] **95e. El movimiento del cuervo y el logo Pro** · MAT-337 · flag `crow_motion` · ✅ 2026-12-31: el paso se partió (95e / 95f). Hecho: formas nuevas en `generar.py` (ala, cuerpo con el ala abierta, pluma, rama de araucaria, escalones, herramienta); `CrowMotion.swift` en LumbreDesign con `CrowProMark`, `CrowFlight`, `CrowKeepsHook`, `HookPull`, `HookStash`, `SteppedToolCut`, `TwigDrop`, `TwigPile`, `PandanusLeafReveal`, `QuillLine` y `FeatherSway`. En la app: splash en vuelo de derecha a izquierda sobre la araucaria, "Ya sos Pro" con el ala y la pluma, marca Pro en el Perfil y en el paywall, onboarding (pila de ramitas y contador que se despierta con la hora), guardar (el cuervo pisa el gancho), guardar en un proyecto (el gancho entra al tronco), No me sirve (la ramita cae), "¡Picó!" en el seguimiento, hoja de pandano en Anteriores, filas que entran y caen en la Colección, "Proyecto creado" con la herramienta escalonada, pluma al tirar para actualizar, picoteo en las esperas largas (planificador, hallazgo, importar, tarjeta, guardar) y en el planificador mientras piensa, escalones del método y la pluma en los campos "con tus palabras" (¿Qué te gustó?, Tu opinión, principios). Textos nuevos en español e inglés. Build OK, 169 tests de LumbreCore OK; en el simulador vistos el splash, Pro, guardar, guardar en proyecto, ¡Picó!, la hoja, el método y la pluma. Lo que falta pasó al 95f.
  Necesita: 95d. Decisión en `plan.md` §3 ("Logo Pro y movimiento"); catálogo aprobado en `design/exploraciones/movimiento/index.html`.
  Llevar a la app los 27 momentos del catálogo: el logo Pro con el ala estirada (al comprar, en el Perfil y en "ya sos Pro"), la pluma (campos de texto, tirar para actualizar, Pro), el splash en vuelo sobre la rama de araucaria, "¡Picó!" en el seguimiento, el ladeo para mirar con un ojo, el lado preferido del gancho, el picoteo en lugar de los spinners donde la espera es del cuervo, y el resto (guardar, No me sirve, contador, gancho extra, hoja, filas, vacíos, Proyectos, método, síntesis, onboarding, error, conexión y pestañas). Un gesto a la vez, un solo rosa, Reducir movimiento apaga todo, hápticos según el catálogo. Detrás de un flag de PostHog.
  Listo cuando: cada momento se ve en el simulador con su animación y su háptico, y con Reducir movimiento no se anima nada.
- [x] **95f. El resto del movimiento del cuervo** · MAT-338 · flag `crow_motion` · ✅ 2026-12-31: `SnappedTwig` en LumbreDesign: con un error, la ramita se quiebra hacia arriba (Λ, para que no se lea como un tilde); cuando se manda lo que esperaba conexión, las mitades se juntan y la Colección dice "Volvió la conexión: ya se guardó lo que esperaba." El contador de Hoy se vuelve a despertar cuando se gana un gancho extra; en el método del planificador, el contador parpadea al llegar a la síntesis. El ladeo al terminar la prueba ya estaba (paso 103). "Proyecto creado" ahora muestra la herramienta inclinada como el ícono de Proyectos. Opciones de prueba solo en Debug: `-mockLoadError` y `-mockReconnect`. Vistos en el simulador: error, vuelta de la conexión, marca Pro del Perfil, "Proyecto creado", pila de ramitas del onboarding y filas de la Colección; con Reducir movimiento, el splash y "¡Picó!" arrancan en el cuadro final. Sin ver: tirar para actualizar (el mock responde antes de poder capturarlo) y el contador de la hora del onboarding (necesita aceptar los avisos). Las pestañas quedan sin gesto: el TabView del sistema no anima íconos propios y el catálogo pide no tocar la navegación del sistema. Decidido el 2026-12-31: las pestañas quedan sin gesto, porque la barra es del sistema y la navegación no se toca.
  Necesita: 95e. Mismo catálogo y flag `crow_motion`.
  Lo que quedó del 95e: error (ramitas partidas) y vuelve la conexión (las dos mitades se juntan), el gesto chico de cada pestaña, el gancho extra que se gana, el parpadeo cuando la síntesis está lista y el ladeo al terminar la prueba del planificador. Revisar en el simulador lo que todavía no se vio: el onboarding, las filas de la Colección, la Colección vacía, "Proyecto creado" y tirar para actualizar (que el indicador del sistema no asome). Probar todo con Reducir movimiento prendido.
  Listo cuando: cada momento del catálogo se ve en el simulador con su animación y su háptico, y con Reducir movimiento no se anima nada.
- [x] **95g. Cómo funciona: el cuervo explicado desde cero** · MAT-339 · flag `how_it_works` · ✅ 2026-12-31: paso `story` en el onboarding con `HowItWorksPager` (4 tarjetas con `HowItWorksArt` de LumbreDesign: el cuervo que llega a la araucaria, la pila de ramitas, la horquilla y el cuervo sobre su gancho), "Saltar" y "Entendido"; fila "Cómo funciona" en Perfil; evento `how_it_works_closed`. El lema de la marca pasó a "Donde tus ideas hacen gancho" (*Where your ideas find their hook*) en la bienvenida, la tarjeta para compartir, la web y las piezas de diseño; `docs/plan-maestro.html` queda como estaba. Visto en el simulador en español e inglés. 169 tests de LumbreCore OK.
  Decidido el 2026-12-31: un paso nuevo del onboarding, después de la bienvenida, con 4 tarjetas para quien no sabe nada del cuervo de Nueva Caledonia: el cuervo que talla ganchos, los hallazgos como ramitas, el gancho que sale del nudo de dos ramitas (Hunt y Gray 2004) y guardar el gancho como el cuervo que pisa su herramienta (Klump et al. 2015). Se puede saltear. También: fila "Cómo funciona" en Perfil y el título de la bienvenida pasa a "Donde tus ideas hacen gancho".
  Listo cuando: un usuario nuevo ve las 4 tarjetas con su dibujo y puede saltearlas, la fila de Perfil las abre, los textos están en español e inglés, y se ve en el simulador.
- [x] **95h. Pantallas más simples** · MAT-340 · flag `quiet_screens` · ✅ 2026-12-31: Hoy muestra el cuervo con el ojo rosa mientras espera el gancho y después una sola línea; "Otro gancho" es una fila y Anteriores pasa a su pantalla con la hoja de pandano. Colección: cuenta, fila de borradores y filas de dos líneas con la categoría en texto, el filtro va al menú. Proyectos: la herramienta escalonada y "+ Nuevo proyecto" en texto. Perfil: el cuervo (o el de Pro) arriba, Pro en una fila, "Tu gancho" y "Cuenta y privacidad" como subpantalla. Capturar: la pluma, Texto/Voz/Link/Foto como palabras y la categoría en un chip. Pestañas con la pluma y la ramita con «+». `QuietRow`, `QuietLinkLabel` y `QuietChevron` en LumbreDesign. 169 tests de LumbreCore OK, build OK y las cinco pantallas vistas en el simulador. Con el flag apagado el código vuelve a las vistas de antes, pero eso no lo miré en el simulador. Después, el mismo día: pestañas con el gancho (Hoy), la cabeza del cuervo (Perfil) y la pluma (Capturar); la ramita vuelve a cada hallazgo de Colección; `BrandIcon`, `SelectionMark` y `.quietIcon` reemplazan los íconos del sistema a la vista en el detalle del gancho y del hallazgo, el paywall, Tu semana, temas puente, guardar en proyecto y el onboarding, y las categorías pasan a texto (sin el ícono del backend). Quedan los símbolos del sistema dentro de menús y acciones de deslizar, el de enviar del planificador y Importar notas.
  Aprobado el 2026-12-31: propuesta en `design/exploraciones/pantallas-quiet/index.html`. Hoy, Colección, Proyectos, Perfil y Capturar con la misma estructura (título serif, un elemento principal, una lista como mucho, una sola acción), menos información y sin íconos del sistema a la vista. Pestañas: la pluma para Perfil y la ramita con «+» para Capturar.
  Listo cuando: las cinco pantallas se ven como las maquetas en el simulador, sin íconos del sistema en ellas, y con el flag apagado quedan como antes.
- [x] **95i. El cuervo talla el gancho** · MAT-341 · flag `crow_craft`
  Pedido el 2026-12-31: el gancho tiene que verse hecho de dos ramas, el cuervo lo arma al tocar "Hacé gancho", "¿Por qué no te sirve?" no puede verse genérico y en Hoy van plumas en vez de puntos.
  Listo cuando: se ve en el simulador y con el flag apagado queda como antes.
  Hecho el 2026-12-31: el mango es rama con corteza (oscura, con muñones) y el gancho, madera pelada (clara, con borde en tinta). En el reveal el cuervo se para en la ramita clara, talla el nudo con tres picotazos (Hunt y Gray 2004) y se va; el rosa pasa de su ojo al nudo. El reveal dura 1,5 s. "¿Por qué no te sirve?" es una hoja con el cuervo y la ramita caída; las listas de Hoy usan plumas. Revisado cuadro por cuadro con `-revealAt`; 173 tests de LumbreCore.

- [x] **95j. El gancho como el de verdad** · MAT-342 · flags `crow_craft` y `toast_after_close`
  Pedido el 2026-12-31: buscar cómo hace el cuervo el gancho para que se vea real, que el cuervo se ponga triste con la cruz, motivos de "No me sirve" que se entiendan y que los avisos salgan después de cerrar el panel.
  Listo cuando: se ve en el simulador y con los flags apagados queda como antes.
  Hecho el 2026-12-31: el gancho copia la herramienta real (Klump et al. 2015, fig. 1h): vara larga con corteza y curva, punta pelada y ganchito corto que apunta a la vara. El cuervo se para sobre la vara y talla el nudo mientras la otra ramita cae. Antes de tocar "Hacé gancho" las dos ramitas se ven enteras. La hoja de la cruz tiene al cuervo triste (cabeza baja, ojo entrecerrado) y los motivos nuevos. "Hallazgo guardado" sale arriba de las pestañas cuando el panel ya se cerró; lo mismo "Idea guardada" (con el cuervo sobre el gancho o el gancho en el tronco), el gracias de "No me sirve" (la ramita cae), el de Reportar y "Proyecto creado" (la herramienta escalonada). Los errores siguen al lado de lo que falló. 173 tests de LumbreCore pasan; visto en el simulador.
- [x] **95k. Botones del gancho editoriales y Capturar en un círculo** · MAT-343 · flag `editorial_actions`
  Pedido el 2026-12-31: los botones "Guardar idea", "Planificar" y "Compartir" no se veían de la marca (se eligió la opción A de las maquetas); Capturar tenía que distinguirse en la barra; el cuervo del aviso de "Guardar idea" se veía un instante.
  Listo cuando: se ve en el simulador y con el flag apagado queda como antes.
  Hecho el 2026-12-31: titular en serif entre filetes y versalitas abajo, con la ramita que se pasa y la ramita con brotes; Capturar es la pluma calada en un círculo; el aviso de las ideas dura 2,4 s y sale con el reveal ya cerrado (el instante del cuervo era el aviso viejo, adentro del reveal). 173 tests de LumbreCore pasan; visto en el simulador sin guardar, guardado y con el menú Más.
- [x] **95l. Botones de la marca y recorrida de lo genérico** · MAT-344 · flag `brand_buttons`
  Necesita: 95k. Listo cuando: todos los botones usan el estilo de la marca, el reveal tiene un solo rosa y las pantallas principales y sus hojas se ven sin chevrones, tres puntos ni tildes del sistema.
  Hecho el 2026-12-31: `LumbreButtonStyle` con esquinas casi rectas (3), versalitas espaciadas, filete en tinta en los secundarios y el spinner del color del texto (arregla los spinners invisibles sobre negro). Las acciones del gancho vuelven a ser botones (Guardar idea / Planificar · Compartir con la ramita que se pasa · Más con la ramita con brotes en un cuadrado). Íconos nuevos de línea: flecha, flecha abajo y cruz; reemplazan chevrones, tres puntos y "Cancelar" en barras y filas. Reveal: cruz fina, ramita que se pasa y el gancho blanco en el botón negro (se va el tilde rosa: queda solo el nudo). Hoja de guardar sin la lista del sistema y con el cuervo de carga solo si tarda más de medio segundo (era el cuervo fugaz). Perfil y "Cuenta y privacidad" sin tarjetas de Ajustes ni íconos del sistema; los cupos cargan en su propia sección (antes se quedaban esperando). Avisos de éxito con el gancho en tinta en vez del tilde verde, estados vacíos con escena del cuervo y título en serif, plumas como indicador en "Cómo funciona", campo de Capturar con las esquinas nuevas. "Sin conexión" ya no dice "lo guardamos" en un error de carga. Verificado en el simulador; 173 tests de LumbreCore pasan.
- [x] **95m. Capturar fuera de la barra** · MAT-344 · flag `separate_capture`
  Necesita: 95l. Listo cuando: la barra es un bloque con las cuatro pestañas y Capturar es un círculo aparte a la derecha, con la pluma sola.
  Hecho el 2026-12-31: barra propia (`BrandTabBar` en `RootView.swift`), vidrio del sistema en iOS 26+ y material fino antes; sin el `TabView` del sistema (`BrandTabContainer`): su controlador ignoraba el lugar reservado abajo y la barra tapaba lo último de las listas en todas las pestañas y en las pantallas empujadas (el planificador incluido). Ahora el contenido de cada pestaña termina arriba de la barra. Se pierde el minimizar al bajar. Visto en el simulador: el final de Perfil y Colección, Hoy y Proyectos.
- [x] **95n. Sin adelantar el par y el aviso de "No me sirve"** · MAT-344 · flag `hidden_pair`
  Necesita: 95m. Listo cuando: antes de hacer gancho no se ven los dos hallazgos en Hoy ni en el widget, y el aviso de "Gracias" tiene al cuervo.
  Hecho el 2026-12-31: Hoy muestra solo las dos ramitas, la línea y el botón; el widget pendiente no nombra el par. El aviso de "No me sirve" usa el cuervo triste de su hoja. Visto en el simulador: Hoy y el aviso; el widget no.
- [x] **95o. El cuervo llega a la horquilla** · MAT-344 · flag `fork_arrival`
  Necesita: 95n. Listo cuando: antes de hacer gancho, al entrar a Hoy el cuervo llega a una rama viva y queda con el pico en el nudo de la horquilla, con "Tenés un gancho disponible"; con Reducir movimiento aparece quieto en esa pose.
  Hecho el 2026-12-31: `CrowArrivesAtFork` (vuelo del splash, ladeo y se inclina al nudo) con la rama nueva `forkBush` del generador; reemplaza al cuervo de arriba y a las dos ramitas sueltas. Vuelve a llegar en cada visita a Hoy (`todayVisits`). Maquetas en `design/exploraciones/hoy-antes-del-gancho/`. Visto en el simulador: la pose final y la llegada al volver a Hoy; Reducir movimiento no.
- [x] **95p. El cuervo trae una ramita de cada lado** · MAT-344 · flag `crow_craft`
  Necesita: 95o. Listo cuando: en el reveal el cuervo trae la vara desde la izquierda y la otra ramita desde la derecha antes de juntarlas y tallar, y los avisos de "No me sirve" y de reporte son de una o dos palabras.
  Hecho el 2026-12-31: `CrowCarving` con dos viajes en vuelo (`carryA`, `carryB`) y `CraftedHook` con `shaftIn`/`branchIn`; el nudo se prende a los 2,55 s (antes 1,25) y el título sale con él. "Gracias. Con esto elegimos mejor los próximos." pasa a "Anotado" y "Gracias por avisar. Lo vamos a revisar." a "Reporte enviado". Visto en el simulador: los dos viajes, el tallado y el final; los avisos nuevos no.
- [x] **95q. Botones del reveal y gancho centrado** · MAT-344 · flag `crow_craft` · 2026-12-31: el botón negro de guardar lleva el gancho en rosa (rosa sobre negro, junto al nudo: pedido explícito), los botones claros pasan a un borde suave (`border`, 1 pt) y la animación del cuervo armando el gancho baja hacia el medio de la tarjeta.
- [x] **96. Volver sin culpa** · MAT-327 · flag `return_no_guilt` · ✅ 2026-12-30: la versión de 5 minutos es un repaso rápido (decidido hoy, `plan.md` §4): en Hoy, "Chispas sin abrir" con hasta 3 diarias de días anteriores, fijas desde que aparece el repaso, cada una con el título y los dos hallazgos, y Guardar o Dejar pasar (la marca como vista, sin "No me sirve"); tocarla abre la chispa entera y las más viejas siguen en Anteriores. `CatchUpCard`, `TodayState.missedDailySparks`, eventos `catch_up_shown` y `catch_up_action`, y `-mockMissed` para probarlo. Con el flag, lo que llega de afuera (link, PDF, Share Extension) pregunta "¿Qué te gustó?". Reglas de voz "volver sin culpa" y "no prometer ciencia que no hay" en `design/system/README.md`; el copy de la app, la push, el widget, la web y las fichas ya las cumplía. 147 tests de LumbreCore OK (4 nuevos), build OK y visto en el simulador.
  Decidido el 2026-12-30 (ver `docs/propuestas-diseno-nuevo.md`). Hoy muestra las chispas que no viste, hasta 3, y ofrece una versión de 5 minutos; ningún texto, push ni widget habla de días perdidos. Sumar a `design/system/README.md` la regla de voz "no prometer ciencia que no hay" y revisar con ella el copy de la app, la landing y las fichas. En la captura, preguntar "¿qué te gustó?" en lugar de pedir solo la idea.
  Listo cuando: volver después de 4 días muestra hasta 3 chispas sin ningún reproche, y el copy pasó la revisión de voz.
- [x] **97. "No me sirve" más fino** · MAT-328 · flag `too_far_reason` · ✅ 2026-12-30: motivo `too_far` ("Está demasiado lejos" / "It's too far-fetched") en la base (`20261230100000_motivo_demasiado_lejos.sql`: check y `feedback_delta` −0,03), el contrato, `SparkFeedback` y el diálogo de "No me sirve" (solo con el flag). El evento `spark_feedback_given` ya lleva el motivo a PostHog. Banco de descartes evaluado: queda afuera (`plan.md` §4). Test de pgTAP `17_demasiado_lejos.sql` escrito pero sin correr (no hay Docker en la Mac y el CI espera H13); 61 tests de Deno y 147 de LumbreCore OK, build OK y visto en el simulador.
  Sumar el motivo "demasiado lejos" y usarlo para calibrar la banda de distancia por usuario. A evaluar en el mismo paso: que una chispa marcada como "obvia" pueda volver como neurona con su motivo (banco de descartes).
  Listo cuando: el motivo nuevo se guarda, mueve la banda y aparece en PostHog.
- [ ] **98. Chispa híbrida y operadores** · MAT-329 · flags `spark_hybrid`, `spark_operators`
  Decidido el 2026-12-30. Prompt `spark.v2`: además del título y el cuerpo, devuelve el operador (de una lista cerrada de 12 recetas de 3 pasos: transportar, chocar, cambiar la escala, imponer un límite y otras) y 1 o 2 preguntas que empujan a apropiarse de la idea. El reveal las muestra y guardar pide una línea propia ("¿qué harías vos con esto?"). La tarjeta para compartir sigue mostrando la chispa escrita.
  Necesita: paso 30 (prompt de chispa evaluado).
  Listo cuando: `spark.v2` iguala o supera a `spark.v1` en "sorprende" y "sirve" con el harness del paso 29, y el reveal con preguntas está en iOS.
- [x] **99. Proyectos en la mira y "Estoy trabado"** · MAT-330 · flags `project_aim`, `stuck_button`; experimento `project_pair`
  Decidido el 2026-12-31 (reemplaza al modo problema con brief; ver "Proyectos en la mira" en `plan.md` §3 y las maquetas de `design/exploraciones/proyectos-con-rumbo/`). Backend: `projects` suma el problema y el detalle opcional, y un proyecto en la mira por usuario; `pick_spark_pair` con proyecto elige una ramita cercana al problema (embedding del problema) y una lejana de la banda; el prompt del gancho recibe el problema como dato delimitado; el planificador recibe el problema completo. "Estoy trabado": 1 por semana en free en `plan_limits`, sin tope en Pro. iOS: problema al crear y editar un proyecto, poner y sacar de la mira, la línea "Para…" en Hoy con "Libre por hoy", el encabezado del reveal, guardar directo al proyecto, "Estoy trabado" adentro del proyecto y la notificación con el nombre del proyecto.
  Necesita: paso 98.
  Listo cuando: con un proyecto en la mira, el gancho de cada mañana cae sobre el problema (visto en el simulador con el mock y con el proveedor local), "Estoy trabado" devuelve un gancho o una consigna, el free respeta su tope y el experimento cercano-lejano contra la banda está midiendo en PostHog.
  Hecho el 2026-12-31, antes que el 98 por decisión del usuario: el problema del proyecto entra al prompt v1 como un bloque `<proyecto>` (versión `spark.v1+project`); cuando llegue el 98 se suma al prompt nuevo. Backend: migración `20261231100000_proyectos_en_la_mira.sql` (problema, detalle, un proyecto en la mira, `pick_project_pair` cercano-lejano, tope de "Estoy trabado" 1 por semana en free y 50 por día en Pro), `_shared/projects.ts`, el modo `stuck` en `/spark`, `aim` en `/today`, la push "Tu gancho para X" y el planificador con el problema completo. El experimento `project_pair` se reparte en el servidor por hash del usuario y se mide con `pair_strategy` en `spark_generated`. iOS: hoja nueva de proyecto, la cabeza del cuervo en el de la mira, "Para X" con "Libre por hoy" en Hoy, "Tu gancho para X" en el reveal, guardar directo al proyecto y "Estoy trabado". Tests: Deno 92, eval 5, LumbreCore 181. Visto en el simulador con `-mock -mockAim`: Hoy, reveal, guardar directo, Proyectos, detalle, consigna y tope free; el gancho de "Estoy trabado" en Pro y "Libre por hoy" quedaron cubiertos con tests del mock. Falta: correr el test pgTAP `21_proyectos_en_la_mira.sql` (no hay Docker acá), aplicar la migración y verlo con el proveedor local.
- [x] **100a. Planificador v3 en la app y el proveedor local** · MAT-331 · flag `planner_v3` · ✅ 2026-12-30: prompt `planner.v3` (método `disney_v3` en `/planner`, contrato y analytics): apertura con la idea en una frase, el insight y qué toma de cada hallazgo; el Soñador pide dos versiones opuestas; paso nuevo "Tu opinión" (`[[room:instinct]]`, no se saltea) antes del Crítico; el Crítico pregunta de a una, con las dos fijas y una del banco del oficio (7 preguntas, una por hilo); la síntesis suma "Tu instinto" y el estado del método lleva lo que dijo, así sobrevive al resumen (`planner_summary.v3`). Lentes `three_places` y `pitch` (`planner_lens.v2`). En iOS: método, paso, lentes, indicador de 5 pasos e intro nueva detrás del flag, con textos en español e inglés. Proveedor local y mock con el mismo flujo. 69 tests de Deno (5 hilos simulados: orden de pasos, una pregunta por mensaje, Crítico y "Tu opinión") y 152 de LumbreCore OK, build OK y recorrido completo visto en el simulador.
  Decidido el 2026-12-30. Prompt `planner.v3` sobre el método Disney: primer mensaje con el núcleo de la idea (en una frase, el insight, qué tomó de cada concepto); antes del Crítico, el usuario dice en una línea qué le parece; el Crítico pregunta en vez de dictaminar, una pregunta por turno, con dos fijas (¿insight u observación? ¿responde al problema?) y un banco del oficio; el Soñador suma "dos versiones opuestas". Lentes nuevas: "probarla en 3 lugares" y "presentarla" (ensayo de objeciones e historia en 5 líneas).
  Listo cuando: el planificador v3 está en iOS detrás del flag y 5 hilos de prueba respetan una pregunta por turno.
- [ ] **100b. Planificador v3 con el modelo real** · MAT-331 · necesita H1
  Correr los 5 hilos de prueba con Claude (no con el proveedor local) y revisar que respeten una pregunta por mensaje, que el Crítico no dictamine y que "Tu opinión" no se saltee. Ajustar el prompt si hace falta.
  Listo cuando: 5 hilos reales respetan las reglas del prompt.
- [x] **101. Principios propios** · MAT-334 · flag `own_principles` · ✅ 2026-12-30: columnas `profiles.principles` (hasta 3, 140 caracteres) y `principles_asked_at`, y `planned_ideas_count()`; el planificador los suma al contexto, una pregunta del Crítico los usa y la síntesis agrega "Tus principios"; en iOS, pedido en el planificador después de 3 ideas con plan y fila "Tus principios" en el perfil. 72 tests de Deno y 157 de LumbreCore; probado en el simulador. El test pgTAP `18_principios_propios.sql` está escrito pero no corrió (sin Docker; CI frenado por H13).
  Decidido el 2026-12-30. Después de guardar 3 ideas con plan, Lumbre le pide al usuario 2 o 3 principios de criterio; se editan en el perfil y entran en los prompts del planificador y del resumen semanal. Mismo criterio para todo lo que se le pregunta: intereses, principios y restricciones se piden cuando sirven, nunca el primer día.
  Necesita: paso 100.
  Listo cuando: los principios se guardan, se editan y cambian las preguntas del Crítico.
- [x] **102. Resumen semanal con elección y seguimiento** · MAT-335 · flag `weekly_summary` · ✅ 2026-12-30: prompt `weekly.v1` y Edge Function `/weekly-summary` (free y Pro, una vez por semana, cupo `weekly_summary` con consume_credit, sin puntajes y con los principios propios); `sparks.saved_at`; seguimiento en `idea_followups` a los 7 y 21 días de la primera respuesta del planificador (`pending_followup`, `answer_followup`, evento `idea_followup_answered`); push del resumen (domingo, hora de la chispa) y del seguimiento en `send-pushes`, solo con el flag (`profiles.weekly_summary_since`). En iOS, tarjetas "Tu semana" y "Una pregunta rápida" en Hoy, y el detalle "Comparar". 79 tests de Deno y 164 de LumbreCore; probado en el simulador con `-mockWeekly`. El test pgTAP `19_resumen_semanal.sql` está escrito pero no corrió (sin Docker; CI frenado por H13), y la push real necesita las claves de APNs.
  Decidido el 2026-12-30; es el resumen semanal de la 1.1. Compara las chispas guardadas de la semana con preguntas fijas del oficio (¿hay insight? ¿es idea o ejecución? ¿da para muchas piezas? ¿se distingue de lo que ya existe?) y recomienda cuál seguir, con razones y sin puntajes. Seguimiento: push en las fechas del plan del planificador ("¿hiciste algo con esto?"), que deja de preguntar tras 2 silencios seguidos. Las respuestas alimentan la métrica nueva de §13.
  Necesita: paso 100 (planes con fechas).
  Listo cuando: el resumen llega una vez por semana con una recomendación y el seguimiento registra respuestas en PostHog.
- [x] **103. Prueba del planificador en free** · MAT-332 · flag `free_planner_trial`
  Decidido el 2026-12-30: un hilo de unos 10 mensajes, una sola vez, en `plan_limits`. Antes de usarlo, la app avisa que es la prueba; al querer un segundo, se ofrece Pro.
  Listo cuando: un usuario free puede abrir un hilo, el segundo lleva al paywall y el evento de conversión está en PostHog.
  Hecho el 2026-12-30: `plan_limits` (`free`, `planner`, `total`, 10) y `claim_planner_trial()` atan la prueba a la primera chispa antes de cobrar; otra chispa o el plan profundo devuelven `pro_required`. En la app: aviso con el cuervo, contador «Te quedan N de 10 de la prueba», tarjeta de cierre, estado «Ya usaste tu prueba» y fila en Perfil. Eventos `planner_trial_started`, `planner_trial_notice_shown`, `planner_trial_ended` y paywall con `trigger` `planner_trial` y `planner_trial_end`. Probado: 79 tests de Deno, 169 de LumbreCore y el recorrido completo en el simulador. Falta correr pgTAP 20 (sin Docker, CI frenado por H13).
- [x] **104. Segunda chance en el onboarding** · MAT-333 · flag `onboarding_retry`
  Decidido el 2026-12-30: si la primera chispa del onboarding no sirve, se pueden pedir 2 más sin gastar cupo.
  Listo cuando: marcar "No me sirve" en la primera chispa ofrece otra, hasta 2, sin tocar el cupo diario.
  Hecho el 2026-12-31: /spark acepta `mode: retry` sin cupo ni plan (también invitados) y /today devuelve `first_retries`. Hoy muestra "Probemos con otro" con "Hacé otro gancho" cuando el gancho más nuevo quedó descartado; con el tercero descartado vuelve al estado normal. Los reintentos se guardan como `extra`, sin migración, para que las versiones viejas de la app los lean. Si se piden dos a la vez mientras genera la IA puede salir uno de más: se aceptó. Probado en el simulador con `-mockFirstSpark`; 86 tests de Deno y 173 de LumbreCore.

## Te toca a vos

Tareas que no puedo hacer yo. Se pueden hacer en paralelo a los pasos.

| # | Tarea | Issue | Desbloquea |
|---|---|---|---|
| H1 | Crear las cuentas: Apple Developer (D-U-N-S si es organización), Google Play, Supabase, Anthropic, RevenueCat, PostHog, Sentry y un proveedor de email | MAT-216 | 5, 6, 20, 22, 32, 41, 54, 59 |
| H2 | ~~Crear el repo en GitHub~~ Hecho: github.com/matiasrodriguezc/Lumbre | — | 19 |
| H3 | Búsqueda de marca con abogado y revisión de términos | MAT-213, MAT-295 | Compuerta F0, 64 |
| H4 | Consultar al contador | MAT-217 | 54 (precios y cobro) |
| H5 | Hacer las 12 entrevistas y armar el design system en Figma | MAT-212, MAT-221 | Compuertas F0 y F1 |
| H6 | Testear el prototipo y el ícono con 5 personas; puntuar el set de evaluación | MAT-224, MAT-210, MAT-243 | Compuerta F1, 30 |
| H7 | Usar la app 7 días en TestFlight interno | — | Compuerta F3 |
| H8 | Correr la beta con 50–100 personas, la encuesta y las llamadas | MAT-273, MAT-274 | 61 |
| H9 | Instalar Android Studio y el SDK | — | 69 en adelante |
| H10 | Prueba cerrada de Play con 12+ testers por 14 días | MAT-292 | Compuerta F5 |
| H11 | Pedir el Small Business Program de Apple | MAT-298 | Lanzamiento iOS |
| H13 | Resolver la facturación de GitHub (Actions está bloqueado: "account is locked due to a billing issue") y volver a correr el workflow Backend | — | 19 (que el CI corra en GitHub) |
| H14 | Ajustes de Auth de `lumbre-dev` en el dashboard: invitados, vinculación manual, redirect `lumbre://auth-callback` y rate limit (lista en `backend/README.md`, sección Auth) | — | Que el remoto acepte invitados y el link mágico de la app |
| H12 | Publicar el build in public y ejecutar los lanzamientos | MAT-219, MAT-300, MAT-302, MAT-303, MAT-304 | — |

## Issues creados en el paso 1

- MAT-321 Monorepo, git y CLAUDE.md (F0 Validar)
- MAT-322 LumbreCore iOS: cliente de API, auth, sesión y caché (F3 iOS)
- MAT-323 Core Android: cliente de API, auth, sesión y Room (F5 Android)
- MAT-324 Analytics y crashes Android: PostHog y Sentry (F5 Android)
