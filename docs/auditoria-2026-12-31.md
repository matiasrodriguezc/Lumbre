# Auditoría de Lumbre (31/12/2026)

Revisión de punta a punta de la app de iOS, el backend, las piezas públicas y los documentos, contra el material de creatividad, dirección creativa y marketing (`docs/diseno-app.md`, las notas de la playlist y el apunte de Notion). Cuatro revisiones en paralelo (producto, experiencia y marca, crecimiento, calidad técnica) más el recorrido en el simulador. Los puntos más serios se verificaron en el código.

Tamaños: **chico** (una sesión o menos), **medio** (un paso), **grande** (varios pasos).

## Resumen

1. **El mundo del cuervo está muy avanzado; lo que decide si Lumbre funciona, no.** La calidad del gancho (pasos 22, 30 y 98, tareas H5 y H6), la medición (paso 44) y el cobro (paso 54) siguen abiertos. Sin eso no se puede saber si el gancho sorprende, si la gente vuelve ni si alguien paga.
2. **Hay mucho código duplicado por flags.** 53 flags, todos prendidos por defecto; unos 34 ya no se discuten y mantienen ~150 ramas y ~1.000 líneas. Si se conecta PostHog así, un flag apagado devuelve la identidad vieja de la neurona.
3. **El producto contradice al material en dos lugares clave:** el gancho pide una ejecución y no una idea, y el planificador escribe el insight por la persona en vez de preguntárselo.
4. **Hoy puede apilar demasiado**, el hallazgo se dibuja de tres maneras y quedan estados genéricos.
5. **Afuera de la app el cuervo no existe:** la web, la ficha de la tienda, las capturas y el OG siguen con la neurona, y hay cuatro frases de posicionamiento distintas.

## Estado al cierre del 31/12

**Resuelto** (en `main`, con flag cuando cambia comportamiento; decisiones en `plan.md` §4 "Decisiones de la auditoría"):
- Bloqueantes: L1, L2, L7 y L8. Los pgTAP nuevos (`22_`, `23_`) no corrieron porque no hay Docker, y `02_cuotas.sql` está desactualizado desde los pasos 92 a 103.
- Orden: O1 (35 flags retirados), O2 (0 warnings), O3 (archivos de menos de 500 líneas; quedan 5 fuera de la lista original), O4, O5 (menos los SVG de neurona que todavía genera `generar.py`) y O6 (tests de `today`, `spark`, `capture` y workflow de iOS, que no corrió: espera H13).
- Producto: P1, P2, P3, P4, P5, P6, P7, P8, P9 y P11.
- Experiencia y marca: E1 a E25.
- Crecimiento: G1, G2, G3, G4, G5, G6, G7, G8 (solo la reseña), G9 (menos compartir la síntesis del planificador), G10, G11, G12 (web) y G14 (menos el subtítulo final).

**Sigue abierto:**
- Necesita H1: L3 (compra), L4 (PostHog), L5 (calidad del gancho), el ID real de la App Store para los links.
- Decisiones tuyas (§6): posicionamiento (G13), paywall suave del día 3, gancho extra por hallazgos con línea propia, soltar con motivo (P10), referidos y "Hacé gancho con alguien" (G8), email de soporte y dominio (L6: `lumbre.app` está a la venta), galería pública y las esquinas de 3 pt de los botones frente a la regla de formas suaves.
- Sin hacer: P12 (prioridad baja), capturas de tienda con el cuervo (paso 94b).

---

## 1. Antes de lanzar (bloqueantes)

| # | Qué | Dónde | Tamaño |
|---|---|---|---|
| L1 | **Hoy gasta IA sin cupo al cambiar la mira.** Cada POST con `aim` borra el diario pendiente y lo regenera sin `consume_credit()`. Alternando proyecto y "libre por hoy" se llega a 300 generaciones por hora por usuario. | `backend/supabase/functions/today/index.ts:55-75` | chico |
| L2 | **La segunda chance no pasa por `consume_credit()`** y tiene una carrera: dos pedidos a la vez pasan los dos. | `spark/index.ts` `retry()`, `_shared/first-retry.ts` | chico |
| L3 | **La compra no activa Pro** (sin RevenueCat ni `appAccountToken`). | `PurchaseService.swift:101`, paso 54 | grande |
| L4 | **No se mide nada.** PostHog sin conectar; faltan `signed_up`, `account_linked`, `widget_tapped`, `purchase_completed` y tres triggers del paywall en `docs/analytics.md`. | paso 44 | medio |
| L5 | **La calidad del gancho no está validada.** | pasos 22, 30, 98; tareas H5 y H6 | medio |
| L6 | **Dominio, legales, soporte y borrado web.** Los links apuntan a `lumbre.app`, que no es nuestro; no hay email de soporte. | `docs/lanzamiento/revision-app-store.md` | medio |
| L7 | **Release usa datos de prueba y el proyecto dev.** `MockLumbreAPI` y `-mock` viven en Release; la app apunta a `lumbre-dev`. | `AppEnvironment.swift`, paso 41 | chico |
| L8 | **La revisión de seguridad es del 16/10.** No cubre resumen semanal, temas puente, prueba del planificador, mira, "Estoy trabado" ni segunda chance (L1 y L2 salieron de ahí). | `backend/SECURITY-REVIEW.md` | medio |

---

## 2. Orden y limpieza

**O1. Retirar los flags decididos y su rama vieja (grande, el que más simplifica).** Conviene hacerlo antes del paso 44.

- **Identidad vieja, ya reemplazada:** `neural_identity`, `growth_cones`, `reveal_synapse`, `splash_dot`, `reveal_buttons`, `editorial_actions`, `share_card_safe_zones`, `share_card_feed`.
- **Lo básico de la v1, prendido desde octubre:** `distillation`, `planner`, `extra_sparks`, `pick_mode`, `share_card`, `offline_queue`, `ocr`, `voice_capture`, `projects`, `paywall`, `share_extension`, `widgets`, `app_intents`, `account_email`.
- **El universo del cuervo, decidido "sin flag":** `crow_world`, `fork_hook`, `crow_motion`, `quiet_screens`, `crow_craft`, `toast_after_close`, `brand_buttons`, `separate_capture`, `hidden_pair`, `fork_arrival`, `editorial_planner`, `how_it_works`.
- **Se mantienen (experimentos, costo de IA o recientes):** `project_aim`, `stuck_button`, `weekly_summary`, `free_planner_trial`, `onboarding_retry`, `bridge_topics`, `own_principles`, `planner_v3` (fusionar con `disney_planner`), `planner_lenses`, `return_no_guilt`, `too_far_reason`, `import_notes`, `spark_neuron`, `reveal_swipe`, `pro_app_icon`, `pro_splash`, `vault_date_filter`, `welcome_feathers`.
- **Lo que se va con eso:** `Neural.swift` (579 líneas), `GrowthCones.swift` (188), `CollisionIllustration`, `editorialButtons`, `AccountComingSoonSheet`, el Perfil clásico, el `CaptureSheet` segmentado, los filtros chip de Colección y los textos que quedan sin uso.

**O2. Código muerto y warnings (chico).**

- Borrar `PlaceholderSheet.swift` y los assets `tab-red` y `tab-circuitos`.
- 17 warnings: `@discardableResult` en `perform` (12), concurrencia en `SparkReveal.swift:427,437` y `CaptureInputs.swift:156`, `var intent` en `ExtensionsBridge.swift:112`.
- `MockData` como esqueleto en código de producción (`ProjectDetailView.swift:41`, `PlannerView.swift:198,212`).
- Leer los flags una sola vez en `SynapseRevealTimeline` (hoy se leen en cada cuadro).
- La constante `UUID` repetida en 4 Edge Functions: pasarla a `_shared/text.ts`.

**O3. Partir los archivos grandes (medio).** `SparkReveal` (1.179 líneas), `CrowMotion` (963), `PlannerView` (960), `SupabaseLumbreAPI` (944), `TodayView` (847) y `MockLumbreAPI` (1.238).

**O4. Documentos al día (chico).**

- `plan.md` §3 todavía describe la neurona como logo y la navegación vieja (Red, Circuitos, "+ magenta"). Mover lo viejo a un historial.
- `README.md` (estado del 20/10, Red y Circuitos), `ios/README.md` y `backend/README.md` con vocabulario viejo.
- `design/system/README.md` contradice al código: dice "nada de MAYÚSCULAS" y otros íconos de pestañas.
- Cerrar las "Decisiones para vos" de `docs/propuestas-diseno-nuevo.md`.
- Pasar a `copy.json` los ~25 textos de interfaz que faltan y sacar las 4 entradas huérfanas.

**O5. Archivar lo viejo (chico).** Mover a `design/exploraciones/_archivo/`: `opciones-animales/`, `opciones-logo/`, `opciones-razorbill/`, `prueba-logo.html`, `planificador-chat/` y `project/`. Este último tiene un segundo `tokens.json` que rompe la fuente única. También `docs/backlog.csv` (lo reemplazó Linear), `design/propuestas/lumbre-gris.html` y los SVG de neurona de `design/system/identidad/`.

**O6. Tests y CI (medio).**

- Faltan tests de los handlers `today`, `spark` y `capture`, sobre todo la devolución de cupo y el cambio de mira.
- LumbreDesign y el target de la app no tienen tests.
- No hay CI de iOS: sumar `swift test` de LumbreCore y el build.

---

## 3. Producto según el material de creatividad

Ya planeado y no se repite: pasos 30, 98, 100b y 91. Lo de abajo se suma como criterio de esos pasos o como pasos nuevos.

**Cambiar**

- **P1. El gancho pide una ejecución, no una idea (chico, criterio del 30 y el 98).**
  - El material pide que la idea entre en una frase y dé para muchas piezas, y que la idea vaya antes que la ejecución (Murray y Morgan; B1).
  - Hoy `spark.v1.ts` pide "un caso concreto" y "accionable esta semana", y después `weekly.v1.ts` le pregunta a ese mismo gancho si es una idea o una ejecución.
  - Propuesta: la idea en una frase, más un ejemplo. "Probala esta semana" solo con un proyecto en la mira.
- **P2. El planificador escribe el insight por la persona (chico, va con el 100b).**
  - `planner.v3.ts:95` abre con "**El insight**: …", y después el Crítico pregunta "¿Esto tiene un insight?".
  - Propuesta: abrir solo con la idea y qué toma de cada hallazgo, y preguntarle el insight a la persona.
- **P3. Atajos del planificador pensados para software (chico).**
  - "Armá un backlog", "Abogado del diablo" y "¿Qué stack usarías?" se ofrecen a todos los perfiles (`PlannerView.swift:236,640,823`).
  - "Abogado del diablo" da un veredicto, cuando el Crítico tiene que preguntar (D24).
  - Propuesta: atajos según el perfil, o "Probarla en 3 lugares", "Presentarla" y "La prueba más chica".
- **P4. Hoy apila demasiado (chico).**
  - Debajo del gancho pueden aparecer aviso, temas puente, extra, pregunta, Tu semana, repaso, "También hoy" y "Anteriores", con hasta 3 botones negros.
  - Propuesta: una sola tarjeta secundaria por visita (repaso, después pregunta, después semana, después temas puente) y sus acciones como secundarias.
- **P5. El principio del hallazgo no se puede editar (chico-medio).** Es justo lo que el gancho usa para cruzar. Si se interpretó mal, falla todo (Boonyanan; D19). Hay que recalcular el embedding.
- **P6. Textos que prometen datos que no hay (chico, D33).**
  - "La mayoría la elige a la mañana" (`OnboardingSteps.swift:213`).
  - "La séptima suele no ser tan mala" (`ProjectSheets.swift:404`).
  - "Celebrá lo que trae" en el Soñador (D34 pide una voz calma).

**Agregar**

- **P7. "Tu semana": que elija la persona primero (chico-medio).**
  - Hoy la tarjeta muestra primero la elección de la IA (`WeeklySummaryCard.swift:27`) y no hay forma de decir "sigo con este".
  - Propuesta: "¿Con cuál seguirías vos?", después la comparación, y "Sigo con este" lo pone en la mira o abre el planificador. Es el instinto antes de la crítica (D14, D30; Rubin).
- **P8. Cerrar el ciclo de práctica (chico).**
  - El seguimiento solo tiene "Sí, hice algo", "Todavía no" y "La dejo" (`WeeklySummaryCard.swift:232-248`).
  - Propuesta: después de "Sí", "¿Qué pasó?"; después de "La dejo", "¿Por qué?". Las dos respuestas alimentan los principios (D20; A3, A4, B2).
- **P9. Principios propios también en el plan gratis (chico).** Hoy se piden después de 3 ideas con plan, algo que en gratis casi no pasa. Pedirlos desde "Tu semana" después de 3 elecciones (D26/X7).
- **P10. Soltar un gancho guardado, con motivo (medio).** Matar una idea hoy no deja rastro. Si un motivo se repite, preguntar si es un principio (D25/X6; "nada es precioso"). Roza la decisión del paso 97.
- **P11. Devolverle a la persona su propio gusto (medio).** "¿Qué te gustó?" se guarda al capturar y nunca vuelve. Una tarjeta mensual: "Esto apareció 4 veces, ¿qué te llama?" (D19/Y7).
- **P12. Pedirle opinión a una persona real (medio, prioridad baja).** Mandarle el gancho a alguien con una sola pregunta: "¿Lo usarías?" (B1).

---

## 4. Experiencia y marca

**Lo que más se ve**

- **E1. El hallazgo se dibuja de tres maneras (medio).** En Colección es una fila con ramita, en el detalle del gancho una tarjeta con sombra y SF Symbol (`SparkDetailView.swift:79-104`) y después de capturar otra tarjeta (`DraftReviewView.swift:236`). Un solo `DiscoveryRow` en los tres lugares.
- **E2. "Guardar idea" termina en "Gancho guardado" (chico).** Decir "Guardar gancho" en el botón, la hoja y el aviso.
- **E3. El invitado no encuentra "Crear cuenta" (chico).** Quedó dentro de Perfil › Cuenta y privacidad. Va una fila en la raíz de Perfil.
- **E4. El consentimiento manda a "Perfil > Privacidad", que no existe (chico)** (`WelcomeStepView.swift:299`).
- **E5. Pro aparece tres veces en Perfil (medio).** Dejar la suscripción solo en la raíz y aplanar "Privacidad › Privacidad y datos".

**Se ve genérico**

- **E6. Estados vacíos de sistema (chico):** "Nada por acá" en Combinar (`ConceptSheets.swift:142`) y "Todavía no tenés categorías" (`CategoryManagerView.swift:24`). Van con ilustración del cuervo.
- **E7. SF Symbols donde ya hay pieza de marca (medio):**
  - Errores con `exclamationmark.triangle.fill`: `TodayView.swift:237,537`, `CatchUpCard.swift:73` y `WeeklySummaryCard.swift`.
  - `lightbulb`, `sparkles` y `bell.badge` en el onboarding.
  - `eyeglasses` en las lentes del planificador.
  - `lock.shield` en el consentimiento.
  - Propuesta: ramita quebrada para errores, y ramita o pluma para consejos.
- **E8. 24 alerts y diálogos de sistema (medio).** Los más visibles son "Reportar este gancho" y "Reportar esta respuesta": pasarlos a la hoja chica de "¿Por qué no te sirve?".
- **E9. Los cupos usan la barra de progreso del sistema (chico)** (`ProfileView.swift:622`). Tres ramitas que se llenan, como el contador.

**Inconsistencias**

- **E10. Cerrar una hoja se ve de cinco formas (chico):** cruz de marca, `xmark` del sistema, "Cancelar", "Listo" y "Cerrar". Propuesta: cruz de marca para descartar, "Listo" solo para confirmar.
- **E11. Títulos de sección en versalitas grises en el detalle del hallazgo (chico)** (`ConceptDetailView.swift:346-357`). El resto usa Fraunces.
- **E12. Filas de gancho (chico).** En el detalle del hallazgo son tarjetas propias (`ConceptDetailView.swift:313-340`): usar `SparkRow`.
- **E13. Listas como tarjetas en las hojas de Categorías, Combinar e Importar (medio).**
- **E14. Fraunces a 18 pt fijo en la pregunta del planificador (chico)** (`ChatBubble.swift:43`). Rompe el mínimo de 20 pt y no escala con Dynamic Type.
- **E15. Rosa de más (chico).**
  - Punto rosa en "Entrar al cuarto del Soñador" (`PlannerView.swift:609`).
  - Ojos rosas en cada gancho pendiente de las listas de Hoy (`TodayView.swift:771`), además del cuervo grande.
- **E16. "Saltar" y "Saltear por ahora"; "Tesis" en la interfaz (chico).**

**Sobrecarga y claridad**

- **E17. El planificador vacío (medio).**
  - El título dice "Tres cuartos, de a uno" pero lista cinco (`PlannerView.swift:581`), y debajo vienen un párrafo, el botón, una nota, las lentes y cinco chips.
  - Propuesta: mostrar solo el Soñador y el botón; las lentes, después de la primera respuesta.
- **E18. Proyectos en gratis (chico).** "+ Nuevo proyecto" abre el paywall sin aviso, y el encabezado dice "que tiene en la mira".
- **E19. "Combinar con…" abre el paywall con el trigger `extra_sparks` (chico).** La analítica queda mal atribuida.
- **E20. "Cambiar categoría" repetido en el detalle del hallazgo (chico).**

**Accesibilidad**

- **E21. Botones de ícono que pueden quedar mudos (chico).** `BrandIcon` se oculta para VoiceOver y la etiqueta queda sobre la vista oculta: hay que probarlo con VoiceOver.
- **E22. Toques chicos (chico).** Chips del planificador y categorías del onboarding de menos de 44 pt.
- **E23. Captura que se distingue solo por color (chico).**
- **E24. `.uppercased()` en lugar de `.textCase(.uppercase)` (chico).**
- **E25. Filas de Proyectos sin rasgo de botón (chico).**

---

## 5. Crecimiento y marketing

**Activación**

- **G1. Muchas pantallas antes del primer gancho (medio).**
  - El camino: bienvenida, consentimiento, cuatro tarjetas de "Cómo funciona", perfil, tres semillas escritas a mano, avisos y hora.
  - Si se saltean las semillas, Hoy queda vacío.
  - Propuesta: semillas de un toque (elegir de la biblioteca curada, o pegar o importar), y "Cómo funciona" después del primer reveal o en una sola tarjeta.
- **G2. Proyectos en la mira no aparece en el onboarding (chico-medio).** Un paso opcional, "¿Tenés algo entre manos?", haría útil al primer gancho.
- **G3. El permiso de avisos se pide antes de ver el valor (chico).** Pedirlo después del primer reveal: "¿Mañana te aviso a esta hora?".

**Retención**

- **G4. La push diaria es siempre igual (chico)** (`send-pushes/index.ts:27`).
  - Textos rotativos con la voz del cuervo y la categoría como pista.
  - Después de 5 avisos sin abrir, uno semanal de "volver sin culpa".
- **G5. El resumen semanal solo llega a quien ya está enganchado (chico).** Una versión liviana para quien se aflojó.
- **G6. Nada invita a instalar el widget (chico).** Una tarjeta después del tercer gancho guardado.

**Viralidad**

- **G7. La tarjeta para compartir no lleva a ningún lado (chico).**
  - Todavía dibuja la sinapsis vieja (`ShareCard.swift:90`), sin link, sin cuervo y sin llamado a la acción.
  - Propuesta: el gancho tallado con el cuervo, "Hacé tu gancho", el link de la tienda en el texto y "¿Qué harías vos con esto?".
- **G8. No hay pedido de reseña ni referidos, aunque `plan.md` §12 los promete (medio).**
  - Pedir la reseña después del tercer gancho guardado o de "¡Picó!".
  - Referido: una semana de Pro para los dos.
  - Versión de marca: "Hacé gancho con alguien", un hallazgo tuyo cruzado con uno de un amigo.
- **G9. "Lo hice" para compartir (chico).** Una tarjeta para "¡Picó!" o la síntesis del planificador, para mandarla a una persona.

**Conversión a Pro**

- **G10. Un solo paywall para 9 triggers, y vende volumen (medio).**
  - Titular por trigger, por ejemplo "Llevá este gancho a un plan" al cerrar la prueba del planificador.
  - Beneficios en orden de resultado: el planificador y el seguimiento primero, los 10 ganchos por día al final.
  - Un experimento de paywall suave el día 3, con la prueba de 7 días.
- **G11. Pro como "trabajar la idea", sin recortar el plan gratis (chico en copy).** Medir qué trigger convierte.

**Marca y posicionamiento**

- **G12. El cuervo existe solo dentro de la app (medio).**
  - La web (hero `red-dormida.svg`, OG, `fila.html`, `404.html`), las capturas de tienda (17/10), `design/shared/arte.js` y `docs/plan-maestro.html` siguen con la neurona.
  - Propuesta: contar la historia verdadera del cuervo que talla ganchos como pieza ancla en la web, la ficha, el video y el build in public. Es la parte web del paso 94b.
- **G13. Cuatro posicionamientos a la vez (chico).**
  - "El método para tener ideas, en tu bolsillo" (web).
  - "Un gancho nuevo cada mañana" (ficha).
  - "Donde tus ideas hacen gancho" (app).
  - "La app como director creativo" (diseño).
  - Hay que elegir una frase y una metáfora.
- **G14. La ficha de tienda vende menos de lo que hace la app (chico).**
  - Quedó "Red ilimitada" (`fichas.md:49`) y el subtítulo usa "gancho", una palabra que nadie busca.
  - No menciona proyectos en la mira, "Estoy trabado", importar ni el widget.
  - Product Hunt dice "neurona".
  - Propuesta: subtítulo con palabra clave ("Ideas nuevas con lo que guardás") y palabras clave como "generador de ideas", "ideas de negocio" e "ideas para contenido".

---

## 6. Decisiones que te tocan

1. **Congelar el trabajo visual hasta cerrar la calidad del gancho y la medición** (L4, L5).
2. **Qué flags retirar** (O1). La lista de arriba es la recomendación.
3. **Una sola frase de posicionamiento** (G13).
4. **Paywall suave el día 3** (G10). `plan.md` dice que nunca aparece "al abrir la app"; esto no lo contradice, pero cambia el tono.
5. **Gancho extra solo por hallazgos con línea propia** en vez de por cualquier captura. Es una decisión de `plan.md`.
6. **Soltar ganchos con motivo** (P10), que roza el banco de descartes del paso 97.
7. **Referidos y "Hacé gancho con alguien"** (G8).
8. **Email de soporte y dominio** (L6).

## 7. Orden sugerido

1. **Cerrar las fugas de costo (L1, L2) y sacar los mocks de Release (L7).** Chico; se puede hacer ya.
2. **Limpieza de flags, código muerto y documentos (O1, O2, O4, O5).** Deja la base ordenada antes de conectar PostHog.
3. **Hoy con una sola tarjeta secundaria, el hallazgo de una sola manera y los textos (P4, E1, E2, E3, E4, P6).** Lo que más se ve, con poco esfuerzo.
4. **Lo que necesita a H1: medición, cobro, entornos y el prompt del gancho (L3, L4, L5, P1, P2).**
5. **"Tu semana", el ciclo de práctica y los principios (P7, P8, P9).**
6. **Onboarding más corto y con proyecto (G1, G2, G3) y la tarjeta para compartir (G7).**
7. **Paywall por trigger, ficha de tienda, web con el cuervo y posicionamiento (G10, G12, G13, G14).**
8. **El resto de experiencia y marca (E5 a E25), tests y CI (O6) y partir archivos (O3).**
