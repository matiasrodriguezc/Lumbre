# Lumbre: métricas y plan de eventos

Define qué se mide, cómo se calcula cada métrica y qué eventos mandan las apps, el backend y la web. iOS y Android usan **exactamente los mismos nombres** de eventos y propiedades. Los objetivos salen de `plan.md` §13.

Herramienta: PostHog para producto y experimentos, Sentry para errores y crashes, tabla `llm_calls` para costos de IA.

---

## 1. Métrica norte

**Ideas guardadas por usuario activo semanal.** Objetivo: 2 o más.

```
norte (semana) = ganchos guardados en la semana / usuarios activos en la semana
```

- **Idea guardada:** un gancho que pasa a `status = 'saved'` (evento `spark_saved`). Cuentan todos los modos: diaria, extra, elegir y problema. El tablero la muestra también separada por modo.
- **Usuario activo:** en el período agregó algo a la bóveda o vio al menos un gancho. Abrir la app sola no cuenta, y tampoco buscar o usar el planificador sin hacer ninguna de esas dos cosas.

Acciones de valor:

| Evento | Qué significa |
|---|---|
| `concept_saved` | Agregó información a la bóveda |
| `spark_revealed` | Vio una conexión (un gancho) |

Los invitados cuentan como activos igual que los usuarios con cuenta. El tablero los separa con la propiedad `is_guest`.

Esta misma definición de "activo" se usa en la retención, en los activos mensuales y en el porcentaje que inicia la prueba de Pro.

Por qué esta métrica: sube solo si funcionan las tres partes del loop. Hace falta que se capture (sin conceptos no hay pares), que el gancho sea bueno (si no, no se guarda) y que haya hábito (si no, no hay semana activa).

## 2. Métricas de soporte

| Métrica | Cálculo | Objetivo | Fuente |
|---|---|---|---|
| Onboarding | `spark_revealed` con `is_first = true` / `onboarding_started` | ≥ 75% | PostHog, embudo |
| Activación | Usuarios con `spark_saved` dentro de las 24 h de `signed_up` / `signed_up` (incluye invitados) | ≥ 40% | PostHog, embudo con ventana de 24 h |
| Permiso de push | `push_permission_responded` con `granted = true` / los que vieron el pedido del sistema | ≥ 55% | PostHog |
| Retención D1 / D7 / D30 | % de la cohorte de alta con una acción de valor el día 1, 7 y 30 | 35% / 15% / 8% | PostHog, retención |
| Beta: primera semana | % de la cohorte con al menos un `spark_saved` en sus primeros 7 días | ≥ 30% | PostHog |
| Inicio de prueba | Usuarios que empezaron la prueba en el mes / activos del mes | ≥ 8% | RevenueCat → PostHog |
| Prueba a pago | Pruebas que pasan a pago / pruebas que terminaron | ≥ 40% | RevenueCat |
| Conversión a Pro | Pro pagos / usuarios dados de alta hace 90 días o más | ≥ 3% | RevenueCat |
| Calidad del gancho | `spark_feedback_given` / `spark_revealed` | ≤ 25% | PostHog |
| Costo de IA | Suma de `llm_calls.cost_usd` del mes / activos del mes | ≤ US$ 0,15 | Postgres (tablero del paso 38) |

Métricas de diagnóstico, sin objetivo por ahora:
- **Categorías por usuario:** cuántas crea en su primera semana y cuántas reusa. Si casi todos los conceptos crean una categoría nueva, las sugerencias no están funcionando.
- **Feedback por percentil de distancia:** `spark_feedback_given` / `spark_revealed` según `distance_percentile`. Con esto se calibra la banda 40–80 del emparejamiento.
- **Push que se abre:** `notification_opened` / `spark_notification_sent`, según la hora elegida.
- **Captura desde afuera:** porcentaje de `capture_submitted` con `entry` igual a `share_extension` o `share_intent`. Si es bajo, la captura sigue teniendo fricción.

## 3. Convenciones

- **Nombres:** `objeto_accion` en snake_case, verbo en pasado y en inglés (`spark_revealed`, `concept_saved`). Las propiedades también van en snake_case. Los valores de enumeración son slugs en inglés (`obvious`, `share_extension`).
- **Una sola fuente por evento.** Lo que queda escrito en la base lo emite el **backend**, que tiene la verdad. Lo que pasa solo en la pantalla lo emite la **app**. Así nada se cuenta dos veces y los números no dependen de si la app estaba offline.
- **Identidad:** el `distinct_id` es el `user_id` de Supabase. Antes de la primera sesión, el SDK usa un id propio y al crearla se llama a `identify` para unir los dos. Un invitado ya tiene `user_id` (sesión anónima) y lo conserva al crear la cuenta, así que su historia no se corta. En PostHog nunca va el email.
- **Pantallas:** con `screen()` manual y los nombres de la sección 6. En SwiftUI y Compose la captura automática de pantallas no es confiable.
- **Eventos de ciclo de vida:** los del SDK (`Application Installed`, `Application Opened`, `Application Backgrounded`) quedan activados.

### Privacidad (no se negocia)

- **Nunca** va contenido del usuario en un evento: ni texto, ni título, ni tesis, ni URL, ni host de la URL, ni la búsqueda, ni los mensajes del planificador. Solo tipos, cantidades en rangos, slugs e ids.
- Autocapture y session replay **apagados** en las apps: podrían grabar lo que la persona escribe. En la web se permite autocapture, con los inputs enmascarados.
- No se usa el IDFA ni el AAID. PostHog es analítica propia, sin tracking entre apps, así que no hace falta el pedido de ATT. Esto hay que declararlo igual en las etiquetas de privacidad (paso 65).
- Borrar la cuenta borra también la persona en PostHog, por su API (paso 37).
- Hay un proyecto de PostHog para dev/staging y otro para prod. Tu cuenta y las de prueba llevan `is_internal = true` y se excluyen de los tableros.

## 4. Propiedades comunes

**En cada evento** (super properties, las pone el SDK o el cliente de eventos del backend):

| Propiedad | Valores |
|---|---|
| `platform` | `ios`, `android`, `web`, `server` |
| `app_version`, `build` | Versión y build de la app |
| `plan` | `free`, `trial`, `pro` |
| `locale` | `es`, `en` |
| `theme` | `dark`, `light` |

**En la persona** (se actualizan al abrir la app o cuando cambian):

| Propiedad | Valores |
|---|---|
| `plan` | `free`, `trial`, `pro` |
| `creative_profiles` | Lista de slugs: `software`, `content`, `business`, `design`, `curiosity` |
| `spark_hour` | Hora local, `"08:00"` |
| `timezone` | IANA, `America/Argentina/Buenos_Aires` |
| `signup_method` | `anonymous`, `apple`, `google`, `email` |
| `is_guest` | booleano: usa una sesión anónima y todavía no creó la cuenta |
| `concepts_count_bucket` | `0`, `1-9`, `10-49`, `50-199`, `200+` |
| `push_enabled` | booleano |
| `has_widget` | booleano (WidgetKit y Glance permiten saber si hay uno instalado) |
| `larger_text`, `reduce_motion` | booleanos de accesibilidad |
| `is_internal` | booleano |

## 5. Catálogo de eventos

Fuente: **A** = app (iOS y Android), **S** = servidor (Edge Functions o webhook), **W** = web.

### Onboarding y cuenta

| Evento | Fuente | Propiedades | Cuándo |
|---|---|---|---|
| `onboarding_started` | A | — | Se muestra la bienvenida |
| `onboarding_step_completed` | A | `step`: `welcome`, `story`, `profile`, `seeds`, `push`, `spark_hour` (este último solo si quiso el aviso; desde el 2026-10-18); `step_index` (con `story`, los pasos siguientes suben uno) | Se avanza de paso |
| `seed_idea_added` | A | `index` (1–3; desde 1 con la biblioteca), `input`: `text`, `voice`, `library` (biblioteca de ejemplos del onboarding, flag `short_onboarding`), `library_today` ("Elegir hallazgos de ejemplo" desde Hoy vacío) | Se carga una idea semilla |
| `spark_hour_set` | A | `hour`, `is_default`, `context`: `onboarding`, `settings`, `after_reveal` (hoja "¿Mañana te aviso a esta hora?", flag `push_after_reveal`) | Se elige o cambia la hora |
| `push_permission_prompted` | A | `context`: `onboarding`, `settings`, `today`, `after_reveal` (al cerrar el primer gancho, flag `push_after_reveal`) | Se muestra el pedido previo con contexto |
| `push_permission_responded` | A | `granted`, `system_prompt_shown` | Responde al pedido del sistema |
| `guest_entered` | A | — | Toca "Entrar como invitado" |
| `signed_up` | S | `method`: `anonymous`, `apple`, `google`, `email` | Se crea el perfil (también para un invitado) |
| `account_prompt_shown` | A | `trigger` (se define en el paso 14) | Se le pide la cuenta a un invitado |
| `account_linked` | S | `method`: `apple`, `google`, `email`; `guest_age_days` | Un invitado crea su cuenta y conserva sus datos |
| `signed_in` | A | `method` | Vuelve a entrar en un dispositivo |
| `ai_consent_responded` | A | `granted` | Acepta o no que sus datos pasen por una IA de terceros (requisito de App Store) |
| `how_it_works_closed` | A | `context` (`onboarding` o `profile`), `cards_seen`, `skipped` | Se cierran las tarjetas de Cómo funciona (paso 95g) |
| `project_saved` | A | `created`, `has_problem`, `aimed` | Se crea o edita un proyecto con la hoja nueva (paso 99), también desde el paso opcional del onboarding (flag `onboarding_project`) |
| `project_aim_changed` | A | `aimed`, `context` (`list`, `project`, `today` o `free_today`) | Cambia el proyecto en la mira o se pide "Libre por hoy" (paso 99) |
| `stuck_used` | S | `reason` (`start`, `none_fit`, `same`, `other`), `result` (`prompt` o `spark`), `plan` | "Estoy trabado" en un proyecto (paso 99) |
| `onboarding_completed` | A | `duration_s`, `profiles_count`, `seeds_count` | Termina el último paso |

### Captura

| Evento | Fuente | Propiedades | Cuándo |
|---|---|---|---|
| `capture_opened` | A | `entry`: `fab`, `widget`, `share_extension`, `share_intent`, `app_intent`, `earn_extra`, `empty_vault` | Se abre la sheet de Capturar |
| `capture_submitted` | A | `entry`, `source_type` (los del esquema: `text`, `voice`, `selection`, `screenshot`, `scan`, `link`, `image`, `pdf`, `audio`), `distill_requested`, `offline`, `length_bucket`: `<30`, `30-199`, `200-999`, `1000+` palabras | Toca Guardar (o entra a la cola offline) |
| `capture_failed` | A | `reason`: `rate_limited`, `network`, `unsupported_format`, `too_large`, `server_error` | La captura no se pudo guardar |
| `ocr_completed` | A | `kind`: `screenshot`, `scan`, `success`, `length_bucket` | Termina el OCR local |
| `offline_queue_flushed` | A | `count` | Se mandan capturas encoladas al volver la red |
| `concept_saved` | S | `source_type`, `distilled`, `confidence`: `high`, `medium`, `low`, `null`; `domain`, `status`: `draft`, `ready`; `concepts_in_capture` (1–3), `is_seed`, `category_created`, `import_source`: `markdown`, `apple_notes`, `null` | Se escribe un concepto en la base |
| `distill_fallback_shown` | A | `reason`: `low_confidence`, `inaccessible`, `free_quota` | Aparece "¿Qué idea te deja esto?" |
| `concept_draft_resolved` | A | `action`: `confirmed`, `edited`, `discarded` | Resuelve un borrador de confianza media |
| `concept_category_changed` | A | `context`: `review`, `detail` | Mueve un concepto a otra de sus categorías |
| `category_created` | S | `categories_count` | Se crea una categoría nueva al guardar un concepto |
| `extra_spark_earned` | S | `earned_today` (1 o 2) | Guardar 3 conceptos le dio un gancho extra |
| `import_previewed` | A | `source`: `markdown_files`, `obsidian_folder`, `apple_notes`; `notes_bucket`: `1-10`, `11-50`, `51-200`, `201+`; `already_imported` | Se abre la vista previa de importar notas (paso 89) |
| `import_submitted` | A | `source`, `selected`, `discarded` (las que se sacaron de la vista previa), `categories_count` | Toca Importar: las notas entran a la cola offline |

### Gancho

| Evento | Fuente | Propiedades | Cuándo |
|---|---|---|---|
| `spark_generated` | S | `mode`: `daily`, `extra`, `pick`, `problem`; `batch`, `distance_percentile` (0–100 respecto del propio usuario), `uses_library_concept`, `candidates_count`, `aimed`, `pair_strategy` (`near_far` o `band`, paso 99), `stuck_reason` | Se genera un gancho |
| `spark_notification_sent` | S | `scheduled_hour` | Sale la push del gancho diario |
| `notification_opened` | A | `type`: `daily_spark`, `weekly_summary`; `minutes_after_sent` | Abre la app desde una push |
| `spark_revealed` | A | `mode`, `is_first`, `entry`: `push`, `widget`, `app`; `minutes_since_available`, `reduce_motion` | Termina el reveal |
| `spark_saved` | S | `mode`, `entry` (lo manda la app en la llamada), `is_first`, `has_project` | El gancho pasa a guardado. **Evento de la métrica norte** |
| `spark_feedback_given` | S | `mode`, `reason`: `obvious`, `too_far` (flag `too_far_reason`), `irrelevant`, `already_had`; `distance_percentile`, `uses_library_concept` | "No me sirve" con motivo |
| `spark_swiped` | A | `mode`, `direction`: `save`, `dismiss`; `input`: `gesture`, `accessibility_action` | En el modal del reveal, suelta la tarjeta pasado el umbral o usa la acción de VoiceOver, antes de que se abra la acción (flag `reveal_swipe`, design/reveal §12). El resultado sigue en `spark_saved` y `spark_feedback_given` |
| `spark_extra_requested` | A | `mode`, `source`: `earned`, `pro`, `first_retry` (flag `onboarding_retry`) | Pide un gancho más |
| `first_spark_retry` | S | `retries_left`: 0 o 1 | Se hace un gancho de la segunda chance: el primero no sirvió y se pide otro sin cupo (paso 104) |
| `spark_empty_state_shown` | A | `reason`: `used_today`, `no_candidates`, `few_concepts`, `first_retry` | Hoy no tiene gancho para mostrar. `first_retry`: ofrece la segunda chance |
| `catch_up_shown` | A | `count`: 1 a 3 | Hoy muestra el repaso de diarias sin abrir (flag `return_no_guilt`) |
| `catch_up_action` | A | `action`: `saved`, `skipped`, `opened`; `position`: desde 1 | En el repaso, guarda, deja pasar o abre el gancho entero |
| `share_card_created` | A | `mode`, `format`: `story`, `feed` | Se genera la tarjeta para compartir (historias o publicaciones) |
| `spark_shared` | A | `activity_type` (el que devuelve la hoja del sistema, si lo da) | Termina de compartir |
| `ai_content_reported` | A | `object`: `spark`, `planner_message`; `reason` | Reporta contenido generado (requisito de Google Play) |
| `done_card_created` | A | `format`: `story`, `feed` | Después de "¡Picó!", genera la tarjeta para contar lo que hizo (flag `done_share`) |
| `review_requested` | A | `trigger`: `third_saved`, `pico` | Se pide la reseña del sistema después del tercer gancho guardado o de "¡Picó!" (flag `review_prompt`). El sistema decide si la muestra |
| `secondary_card_shown` | A | `kind`: `catch_up`, `followup`, `weekly`, `bridge`, `widget`, `taste` | Hoy muestra la única tarjeta secundaria de la visita debajo del gancho (flag `one_secondary_card`) |
| `secondary_card_action` | A | `kind`; `action`: `aimed` y `planner` ("Sigo con este" en Tu semana), `dismissed`, `opened` | Usa la tarjeta secundaria. El repaso, la pregunta y los temas puente siguen con sus eventos propios |

### Bóveda

| Evento | Fuente | Propiedades | Cuándo |
|---|---|---|---|
| `vault_searched` | A | `query_length_bucket`: `1-2`, `3-5`, `6+` palabras; `results_bucket`: `0`, `1-5`, `6+` | Ejecuta una búsqueda semántica (una vez por búsqueda, no por tecla) |
| `vault_filtered` | A | `domain` | **Ya no se manda** (se sacaron los chips de la Colección). Queda en el catálogo solo por los datos históricos |
| `concept_opened` | A | `entry`: `vault`, `search`, `spark_detail` | Abre el detalle de un concepto |
| `concept_deleted` | S | `source_type`, `age_days_bucket` | Borra un concepto |
| `spark_neuron_created` | S | `mode` (el del gancho), `parent_is_spark_neuron` | Al guardar un gancho nace su hallazgo (`save_spark`, flag `spark_neuron`). No cuenta como `concept_saved`: no es información nueva que agregó la persona |
| `spark_origin_opened` | A | — | Desde un hallazgo que nació de un gancho, abre el gancho original (flag `spark_neuron`) |
| `bridge_topics_shown` | A | `screen`: `vault`, `today`; `topics_count`: 2 o 3; `domain_a`, `domain_b` (slugs de la lista cerrada) | Se ve la tarjeta de temas puente (Pro, flag `bridge_topics`): en la Red, o en Hoy cuando quedan pocos pares buenos. Una vez por sugerencia y pantalla. Nunca los temas |
| `bridge_topic_tapped` | A | `screen`: `vault`, `today`; `index`: 1 a 3; `action`: `search` (buscar en la web), `copy` | Toca un tema puente y elige qué hacer con él |

### Planificador, proyectos y export

| Evento | Fuente | Propiedades | Cuándo |
|---|---|---|---|
| `planner_opened` | A | `entry`: `spark_detail`, `project` | Abre el planificador (con o sin Pro) |
| `planner_message_sent` | S | `mode`: `quick`, `deep`; `suggestion`: `smallest_test`, `who_to_ask`, `hard_question`, `none` (los atajos de la auditoría P3); `method`: `free`, `disney`, `disney_v3`; `room`: `dreamer`, `realist`, `instinct`, `critic`, `plan`, `none`; `lens`: `business_model`, `plot`, `post`, `three_places`, `pitch`, `none` | Se procesa un mensaje |
| `planner_lens_used` | A | `lens`: `business_model`, `plot`, `post`, `three_places`, `pitch`; `mode`: `quick`, `deep`; `method`: `free`, `disney`, `disney_v3` | Toca una lente del planificador y el pedido sale (con el consentimiento para la IA; flag `planner_lenses`) |
| `principles_prompt_shown` | A | `planned_ideas` | El planificador pide los principios propios (una sola vez, flag `own_principles`) |
| `principles_saved` | A | `count`; `source`: `prompt`, `profile` | Guarda sus principios (nunca el texto) |
| `principles_dismissed` | A | `planned_ideas` | Toca "Ahora no" en el pedido de principios |
| `weekly_summary_generated` | S | `sparks` | Se generó el resumen de la semana (una vez por semana como mucho, flag `weekly_summary`) |
| `weekly_summary_notification_sent` | S | — | Se mandó la push del resumen (domingo, a la hora del gancho) |
| `comeback_notification_sent` | S | `copy` (id del texto usado) | Se mandó la push de vuelta a quien dejó de abrir la app |
| `weekly_nudge_notification_sent` | S | `copy` (id del texto usado) | Se mandó el empujón semanal |
| `weekly_summary_shown` | A | `sparks` | La tarjeta del resumen se vio en Hoy |
| `planner_trial_started` | S | `method`, `mode` | Un usuario free manda el primer mensaje de su prueba del planificador (paso 103) |
| `planner_trial_notice_shown` | A | — | Se vio el aviso «Una prueba, un gancho» antes de usar la prueba |
| `planner_trial_ended` | A | `messages` | La prueba llegó a 0 y se muestra la tarjeta de cierre |
| `weekly_summary_opened` | A | `sparks` | Abre "Comparar" (las cuatro preguntas para cada gancho) |
| `weekly_summary_spark_opened` | A | `recommended` | Abre un gancho desde el resumen (si era el recomendado) |
| `idea_followup_notification_sent` | S | `attempt`: `1`, `2` | Se mandó la push de seguimiento (7 y 21 días después de la primera respuesta del planificador) |
| `idea_followup_shown` | A | `attempt` | La pregunta "¿Hiciste algo con esto?" se vio en Hoy |
| `idea_followup_answered` | S | `answer`: `done`, `not_yet`, `dropped`; `attempt`; `days_after_plan` | Responde el seguimiento. `done` sobre ideas con plan es la métrica de §13 de `plan.md` |
| `idea_followup_noted` | S | `answer`: `done`, `dropped`; `has_note`; `reason` (solo con `dropped`) | Contesta "¿Qué pasó?" o "¿Por qué?" después del seguimiento (flag `followup_notes`). Nunca el texto |
| `weekly_spark_chosen` | S | `matches_recommendation`, `choices` (total de semanas con elección) | Elige con cuál seguiría en Tu semana, antes de ver la comparación (flag `weekly_choice_first`). Una vez por resumen |
| `quota_reached` | S | `kind`: `capture`, `distill`, `spark_extra`, `planner`, `planner_deep` | `consume_credit()` devuelve false |
| `markdown_exported` | A | `object`: `spark`, `project` | Exporta a Markdown |
| `project_created` | S | `from`: `spark`, `manual` | Crea un proyecto (tablero en 1.1) |

### Pro

| Evento | Fuente | Propiedades | Cuándo |
|---|---|---|---|
| `paywall_shown` | A | `trigger`: `planner`, `planner_trial` (quiso un segundo hilo con la prueba usada), `planner_trial_end` (tarjeta de cierre de la prueba), `distill`, `extra_sparks`, `combine_with` ("Combinar con…" en el detalle del hallazgo), `projects`, `stuck`, `import_notes`, `problem_mode`, `graph`, `settings`; `variant`: `default`, `by_trigger` (titular y beneficios según el trigger, flag `paywall_by_trigger`) | Se muestra el paywall (solo al tocar algo Pro) |
| `paywall_dismissed` | A | `trigger`, `variant`, `seconds_visible` | Lo cierra sin comprar |
| `purchase_started` | A | `product`: `monthly`, `annual`; `trigger`, `variant` | Toca comprar |
| `purchase_restored` | A | `found` | Toca "Restaurar compras" |
| Eventos de suscripción | S | Los de la integración de RevenueCat con PostHog: prueba iniciada, conversión, renovación, cancelación, vencimiento, problema de cobro | Webhook de RevenueCat |

Para las suscripciones se usa la integración nativa de RevenueCat con PostHog en vez de eventos propios. Los nombres exactos se toman de su documentación al configurarla (paso 36).

### Widget, perfil y privacidad

| Evento | Fuente | Propiedades | Cuándo |
|---|---|---|---|
| `widget_tapped` | A | `action`: `open_spark`, `capture`; `size` | Entra a la app desde el widget |
| `settings_changed` | A | `setting`: `profiles`, `spark_hour`, `theme`, `push`, `language` | Cambia un ajuste |
| `data_exported` | S | — | Pide el export de sus datos |
| `account_deleted` | S | `plan`, `age_days_bucket` | Borra la cuenta (después se borra la persona en PostHog) |
| `error_shown` | A | `screen`, `code` | Se muestra un error al usuario. El detalle técnico va a Sentry |

### Web (landing y demo, pasos 5 y 6)

| Evento | Fuente | Propiedades | Cuándo |
|---|---|---|---|
| `waitlist_joined` | W | `referred`, `utm_source`, `utm_medium`, `utm_campaign` | Se anota en la waitlist |
| `referral_link_copied` | W | `channel`: `copy`, `whatsapp`, `x`, `email` | Comparte su link de referido |
| `demo_spark_generated` | W | `ideas_length_bucket` | Genera un gancho en la demo |
| `demo_daily_subscribed` | W | — | Se anota para recibir un gancho por día por email |

En la web el `distinct_id` es el id de la fila de la waitlist, nunca el email.

La fila de la waitlist acepta `credits: { opt_in, name }` (Primera bandada, flag `web_bandada_credits`). `waitlist_joined` no lleva el nombre. Las páginas por ángulo (`notas`, `contenido`, `negocio`, flag `web_angles`) guardan `utm_campaign = angulo-<página>` si el anuncio llega sin campaña.

### Curaduría, oficio y con alguien (2026-12-31)

| Evento | Fuente | Propiedades | Cuándo |
|---|---|---|---|
| `craft_opened` | A | `context`: `reveal`, `detail` | Se abre "Cómo se talló" (flag `craft_story`) |
| `crow_collection_opened` | A | `entry`: `today`, `vault` | Se abre Lo que juntó el cuervo (flag `crow_collection`) |
| `crow_find_saved` | A | `position` (desde 1) | Guarda un hallazgo de la colección del mes |
| `year_in_hooks_opened` | A | `entry`: `profile`, `today` | Abre Tu año en ganchos (flag `year_in_hooks`) |
| `year_in_hooks_shared` | A | `format`: `story`, `print`; `hooks` | Comparte la historia o la lámina |
| `first_flock_credits_opened` | A | — | Abre los créditos de la primera bandada desde Perfil (flag `first_flock`) |
| `first_flock_mail_opened` | A | — | Toca "Escribile a Matías" (solo miembros, con email de soporte cargado) |
| `craft_path_opened` | A | `entry`: `profile`; `unlocked` | Abre el camino de El oficio (flag `craft_levels`) |
| `craft_lesson_opened` | A | `lesson`, `entry`: `path`, `today` | Abre una lección |
| `craft_exercise_tapped` | A | `lesson`, `place`: `capture`, `collection`, `today`, `planner`, `principles` | Toca el ejercicio de una lección |
| `shared_hook_invite_created` | A | `with_name` | Crea el link de Hacé gancho con alguien (flag `shared_hook`) |
| `shared_hook_invited` | S | `plan`, `with_name` | El servidor guardó el link |
| `shared_hook_link_opened` | A | `state`: `open`, `expired`, `taken`, `own`, `joined` | Abre un link de otra persona |
| `shared_hook_made` | A/S | `with_name` (A); `plan`, `with_name`, `model` (S) | Se hizo el gancho entre los dos |
| `shared_hook_completed` | S | — | A nombre de quien invitó, cuando otra persona completa su link |
| `shared_hook_opened` | A | `role`: `inviter`, `invitee` | Abre un gancho desde Proyectos › Con alguien |

Nunca viajan títulos, principios ni nombres. La primera semana de Pro (flag `pro_close_loop`) usa `secondary_card_action` con `kind: pro_week`; el motivo de compra ya sale en `purchase_started`.

Flags nuevos: `craft_story`, `crow_collection`, `year_in_hooks`, `craft_levels`, `shared_hook`, `pro_close_loop`, `calm_paywall`, `first_flock`, `time_ingredient` (primero para la bandada, `EarlyAccess.flockFirst`), `guest_curators`; en la web `web_setting`, `web_angles`, `web_bandada`, `web_bandada_credits`, `web_feathers` (plumas que caen de fondo) y `web_feather_cursor` (cursor de pluma).

## 6. Nombres de pantalla

`onboarding_welcome`, `onboarding_story`, `how_it_works`, `onboarding_profile`, `onboarding_seeds`, `onboarding_spark_hour`, `onboarding_push`, `today`, `spark_detail`, `earn_extra`, `share_card`, `capture`, `capture_distilling`, `capture_review`, `vault`, `concept_detail`, `projects`, `project_detail`, `planner`, `paywall`, `profile`, `settings`, `subscription`, `privacy`.

## 7. Embudos y tableros

Se arman en PostHog en el paso 44 y se validan con los primeros datos de TestFlight (paso 59).

1. **Norte y salud semanal:** norte, usuarios activos por semana, D1/D7/D30, ganchos guardados por modo.
2. **Onboarding:** `onboarding_started` → cada `onboarding_step_completed` → `push_permission_responded` → `spark_revealed` (`is_first`). Muestra dónde se cae la gente, separado entre cuenta e invitado.
3. **De invitado a cuenta:** `guest_entered` → `account_prompt_shown` → `account_linked`, y cuántos días tarda.
4. **Activación:** `signed_up` → `spark_saved` dentro de las 24 h.
5. **Captura:** `capture_opened` → `capture_submitted` → `concept_saved`, separado por `entry` y `source_type`. Incluye aceptación de categoría y borradores resueltos.
6. **Ganchos y calidad:** feedback por motivo, por modo, por `distance_percentile` y según si usa un concepto de la biblioteca; apertura de push según la hora.
7. **Pro:** `paywall_shown` por `trigger` → `purchase_started` → prueba iniciada → pago.
   Segunda chance: `spark_feedback_given` del primer gancho → `spark_empty_state_shown` con `first_retry` → `first_spark_retry` → `spark_saved`, y D7 de quienes la usaron contra quienes no.
   Prueba del planificador en free: `planner_trial_started` → `planner_trial_ended` → `paywall_shown` con `trigger` `planner_trial_end` o `planner_trial` → `purchase_started`.
8. **Beta (F4):** cohorte de TestFlight externo, D7 y porcentaje con al menos una idea guardada en la primera semana. Es la compuerta que decide si se hace Android.

El costo de IA no va en PostHog: sale de `llm_calls` en el tablero del paso 38.

## 8. Experimentos previstos

Con feature flags de PostHog, recién cuando haya volumen (F9):
- Hora por defecto del gancho (`spark_hour_default`). Mide `notification_opened` y D7.
- Variante de paywall (`paywall_variant`). Mide `purchase_started` / `paywall_shown` y prueba a pago.
- Momento del pedido de push (`push_prompt_timing`). Mide `push_permission_responded` y D7.

## 9. Implementación

- **Catálogo tipado:** en el paso 44 este catálogo pasa a un archivo de definición del que se generan los tipos de Swift y Kotlin, igual que con `tokens.json`. Así ninguna app puede mandar un evento o una propiedad mal escrita.
- **Backend:** un módulo compartido de las Edge Functions manda los eventos de servidor a la API de PostHog en lote. No debe frenar la respuesta al usuario: si PostHog falla, se registra en Sentry y se sigue.
- **Flags del backend (`app_config`):** `spark_prompt_version` (versión del prompt del gancho), `push_rotation_enabled` (rota los textos de las push), `push_quiet_after` (5: tras cuántas push seguidas sin abrir se calla) y `weekly_nudge_enabled` (empujón semanal). Se leen del servidor, no de PostHog.
- **Flags de la auditoría del 31/12/2026:** todos en `true` por defecto; en Debug se pisan con `-flag.<nombre> NO`. Los que no tienen evento propio miden con los de siempre.

| Flag | Qué cambia | Se mide con |
|---|---|---|
| `short_onboarding` | "Cómo funciona" en una tarjeta y semillas de un toque desde la biblioteca de ejemplos (G1) | `seed_idea_added` con `library`, embudo de onboarding |
| `onboarding_project` | Paso opcional "¿Tenés algo entre manos?" que crea un proyecto y lo pone en la mira (G2) | `project_saved`, `spark_saved` con `has_project` |
| `push_after_reveal` | El permiso de avisos y la hora se piden al cerrar el primer gancho, no en el onboarding (G3) | `push_permission_prompted` y `spark_hour_set` con `after_reveal` |
| `share_card_crow` | Tarjeta para compartir con el gancho tallado, el cuervo y el link de la tienda (G7) | `share_card_created`, `spark_shared` |
| `review_prompt` | Pedido de reseña después del tercer gancho guardado o de "¡Picó!" (G8) | `review_requested` |
| `done_share` | Tarjeta para contar lo que hizo después de "¡Picó!" (G9) | `done_card_created` |
| `paywall_by_trigger` | El paywall cambia titular y primer beneficio según el trigger (G10, G11) | `paywall_shown` con `variant` |
| `local_spark_reminder` | Aviso local a la hora del gancho mientras no haya push de APNs | `notification_opened` |
| `editable_principle` | El principio del hallazgo se corrige en el detalle (P5) | — |
| `one_secondary_card` | Una sola tarjeta secundaria por visita debajo del gancho en Hoy (P4) | `secondary_card_shown`, `secondary_card_action` |
| `widget_invite` | Después del tercer gancho guardado, invita a sumar el widget, una vez (G6) | `secondary_card_shown` con `widget` |
| `weekly_choice_first` | Tu semana pregunta primero con cuál seguirías; "Sigo con este" pone el proyecto en la mira o abre el planificador (P7, P9) | `weekly_spark_chosen`, `secondary_card_action` con `weekly` |
| `followup_notes` | "¿Qué pasó?" y "¿Por qué?" después del seguimiento (P8) | `idea_followup_noted` |
| `taste_echo` | Una vez por mes, la palabra que más se repite en lo que te gustó al guardar (P11) | `secondary_card_shown` con `taste` |
| `simpler_profile` | Perfil con la suscripción solo en la raíz, "Crear cuenta" a la vista del invitado y "Cuenta y privacidad" en una pantalla (E3, E5) | `account_prompt_shown` con `profile`, `paywall_shown` con `settings` |
| `quiet_planner_intro` | Planificador vacío con solo el Soñador y el botón; las lentes, en un chip después de la primera respuesta (E17) | `planner_message_sent`, `planner_lens_used` |
| `free_project_hint` | En free, una línea avisa que el plan tiene un proyecto antes de que "+ Nuevo proyecto" abra el paywall (E18) | `paywall_shown` con `projects` |

- **Cambios:** un evento nuevo o cambiado se agrega primero a este documento y después al código.

## 10. Decisiones tomadas

1. **Usuario activo** (27/9/2026): en la semana agregó algo a la bóveda o vio al menos un gancho (sección 1).
2. **Región de PostHog** (27/9/2026): nube de la UE. Simplifica GDPR y es compatible con la Ley 25.326.
3. **Cuenta en el onboarding** (27/9/2026): se puede crear en el onboarding o entrar como invitado con una sesión anónima y crearla después, sin perder datos. Qué puede hacer el invitado y cuándo se le pide la cuenta se define en el prototipo (paso 14); de eso sale el `trigger` de `account_prompt_shown`.
