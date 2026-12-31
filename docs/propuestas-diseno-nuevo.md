# Propuestas del diseño nuevo para Lumbre

Diciembre de 2026. Este documento cruza `docs/diseno-app.md` (el diseño que armamos a partir de Young y de 191 videos sobre creatividad y dirección creativa) con `plan.md` y `plan-ejecucion.md`. **No cambia nada del plan.** Cada fila es una propuesta; lo que choca con una decisión de `plan.md` queda como pregunta, como pide `CLAUDE.md`.

Cómo leer la columna "Qué hacer":

- **Ya está:** Lumbre lo tiene o lo planea. No hace falta nada, salvo un matiz si se indica.
- **Adoptar:** se suma tal cual, sin contradecir nada.
- **Adaptar:** sirve, pero hay que ajustarlo a cómo funciona Lumbre.
- **Choca:** contradice una decisión tomada. Se decide abajo, en "Decisiones para vos".

Todo lo que se adopte o adapte va detrás de un flag de PostHog, como cualquier cosa nueva.

---

## Decisiones para vos

**Cerradas (revisado el 2026-12-31).** Las dos están decididas; abajo, qué se aplicó y qué falta de cada una. Lo único que sigue abierto de este documento es la galería pública (ver "Perfil, voz y planes"): no está en `plan.md` y queda para después de la 1.x.

| # | Decisión | Estado |
|---|---|---|
| 1 | Quién escribe la idea: **híbrido (B)** | **Decidida, aplicada en parte.** El Crítico que pregunta en vez de dictaminar ya está en el planificador v3 (paso 100a, flag `planner_v3`). El gancho con preguntas y la línea propia al guardar están en el paso 98 (flag `spark_hybrid`), que espera al prompt del gancho (paso 30). La auditoría del 31/12 (P1) suma un criterio para ese paso: la idea en una frase, más un ejemplo |
| 2 | Símbolo: **ni neurona ni razorbill, el cuervo de Nueva Caledonia** | **Decidida y aplicada.** Logo, ícono y exportes (paso 94a), vocabulario hallazgo, Colección, Proyectos y gancho (95a y 95d) y el mundo del cuervo en la app (95b a 95q). Falta el test del ícono con 5 personas y el cuervo en las capturas de tienda (paso 94b). La pregunta que quedaba abierta, si cambiaba el vocabulario, se cerró el 2026-12-30: cambió |

### 1. ¿Quién escribe la idea?

**Decidido el 2026-12-30: opción B, híbrido.** Aplicado en parte: ver la tabla de arriba. Lo que sigue es el razonamiento de entonces; "chispa" es el nombre viejo del gancho.

- **Lumbre hoy:** la IA escribe la chispa (título y una o dos oraciones con un caso concreto) y el planificador la desarrolla con el método Disney.
- **Diseño nuevo (decisiones de producto, D2 y D11):** la IA solo provoca. Da el cruce y preguntas que apuntan al puente; la idea la escribe el usuario. La IA critica con preguntas y nunca reescribe.

| Opción | Qué implica |
|---|---|
| **A. Quedarse como está** | La chispa sigue siendo una idea escrita por la IA. Del diseño nuevo se toma solo lo compatible (la mayoría de las filas de abajo). |
| **B. Híbrido** *(recomendada)* | La chispa sigue llegando escrita, pero el reveal suma 1 o 2 preguntas que empujan a apropiarse de la idea, y "guardar" pide una línea propia ("¿qué harías vos con esto?"). La crítica con preguntas va al planificador como un cuarto rol. Cambia poco código y prueba si la gente quiere escribir. |
| **C. Pasar a provocar** | La chispa deja de traer la idea: trae el cruce, el operador y preguntas. Cambia el prompt de chispa, el reveal, la tarjeta para compartir (que hoy muestra la idea) y la propuesta de valor. Es casi otra app. |

**Por qué B.** El paso 30 (iterar el prompt de chispa hasta 3,5 de promedio) todavía no se hizo, así que el formato de la chispa todavía se puede tocar sin tirar trabajo. Pero la tarjeta para compartir es el loop de crecimiento y necesita algo legible para mostrar. Y el diseño nuevo admite que la "pista a pedido" (ver el puente completo) es una suposición sin validar. B deja medir las dos cosas con un flag.

### 2. ¿Neurona o razorbill?

**Decidido el 2026-12-30: ninguno de los dos. El logo es un cuervo de Nueva Caledonia** de perfil, negro, con el ojo en rosa (ver `plan.md` §3). Se probaron también el razorbill, el ave pergolera, el pulpo y combinaciones de cuervo con neurona (hoy en `design/exploraciones/_archivo/`). El vocabulario también cambió el 2026-12-30: hallazgo, Colección, Proyectos y gancho (`plan.md` §3). Aplicado: ver la tabla de arriba. Lo que sigue es el razonamiento de entonces.

- **Lumbre hoy:** todo sale de la neurona: el logo (hecho el 13/10 con los exportes de ícono), la Red, los Circuitos, la sinapsis y la animación del reveal.
- **Diseño nuevo (D35):** el símbolo es un razorbill (alca común).

| Opción | Qué implica |
|---|---|
| **A. Mantener la neurona** *(recomendada)* | No se rehace nada. Las opciones de neurona tipo "mancha" que dibujamos en `design/exploraciones/` pueden servir para refinar el logo actual. |
| **B. Razorbill como logo, neurona como mundo** | El ave es la marca y la neurona queda en la interfaz. Hay que rehacer ícono, wordmark y exportes, y explicar por qué un ave en una app de neuronas. |
| **C. Razorbill en todo** | Hay que rehacer la identidad, el vocabulario (neurona, Red, sinapsis) y el reveal. |

**Por qué recomiendo A.** El vocabulario de la interfaz y el ícono ya están en la app y en las fichas de tienda. Todavía no hay una idea que conecte el razorbill con cruzar conceptos. Si la tenés, B es viable, pero conviene probarlo con las 5 personas del test del ícono (§15).

---

## Mapa de decisiones

### Mecánica de la chispa

| Diseño nuevo | Lumbre hoy | Qué hacer | Dónde caería |
|---|---|---|---|
| Cruce diario de dos conceptos de dominios distintos (D4) | Chispa diaria con push y banda de distancia | **Ya está** | — |
| **Operadores** (D23): cada cruce trae cómo combinar (transportar, chocar, cambiar la escala, imponer un límite…), 12 recetas de 3 pasos | No existe; el prompt pide "usar el mecanismo de un concepto para resolver algo del otro" | **Adoptar** | Paso 30: el prompt elige un operador de una lista cerrada y devuelve su nombre (`operator`). Se evalúa en el mismo set. Flag `spark_operators` |
| **Uno cercano y uno lejano** (D28, P12, Uzzi) | Banda de distancia por percentiles (40–80) | **Adaptar** | Paso 91 (perilla): sumar un modo o probarlo en la banda actual. Queda "a probar", porque se apoya en un solo estudio |
| Guardián del brief y del absurdo | "Guardián del absurdo" en el paso 30 | **Ya está** | — |
| Puntaje a cada cruce para calibrar la distancia (métrica 1) | "No me sirve" con motivo | **Ya está** | Matiz: sumar el motivo "demasiado lejos" ayudaría a calibrar la banda |
| 3 cruces el primer día (D4) | Primera chispa en el onboarding; 1 diaria + 2 ganadas | **Adaptar** | Que el onboarding deje pedir 2 más gratis si la primera no sirve. Es el riesgo de "si el primer cruce falla, se va" |
| Días sin abrir: se acumulan hasta 3 (D16) | No está definido | **Adoptar** | Pantalla Hoy: mostrar las chispas no vistas, hasta 3 |

### Brief y problema

| Diseño nuevo | Lumbre hoy | Qué hacer | Dónde caería |
|---|---|---|---|
| **Brief** con campo y problema concreto (D13); el cruce diario va sobre el brief activo (D15) | Modo problema (Pro, 1.1) y anclar una neurona | **Adaptar** | Adelantar el modo problema y sumarle un brief corto (problema obligatorio; objetivo, público y restricciones opcionales). Choca con el "recorte si falta tiempo", que lo pone tercero: decidir si sube |
| Cruce libre sin brief (D15) | La chispa diaria no tiene problema | **Ya está** | — |
| **Estoy trabado** (D21): pregunta qué te frena y da un cruce o una consigna | El modo problema es lo más parecido | **Adaptar** | Como entrada rápida al modo problema: "estoy trabado con…". En free, 1 por semana (D21) |

### Después de la chispa

| Diseño nuevo | Lumbre hoy | Qué hacer | Dónde caería |
|---|---|---|---|
| **Tres fragmentos** y "qué no consideraste" (D29) | Guardar o descartar | **Adaptar** (híbrido) | Una línea propia al guardar la chispa |
| **Instinto antes de la crítica** (D30) | No existe | **Adoptar** | Planificador: antes del rol Crítico, pedir "¿qué te parece a vos?" en una línea |
| **Crítica con preguntas, una por turno** (D24), con dos fijas: prueba de insight y guardián del brief | Crítico del método Disney | **Adaptar** | `planner.v3`: el Crítico pregunta en lugar de dictaminar, una pregunta por turno, con un banco del oficio |
| **Desarrollar como recorrido** (D10): "¿cómo podríamos…?", dos versiones opuestas, 3 lugares donde aparecería, plan | Disney + lentes (negocio, trama, post) | **Adaptar** | Una lente nueva, "probarla en 3 lugares", y las "dos versiones opuestas" como empujón del Soñador |
| Ensayo de objeciones e historia en 5 líneas (D10, presentar) | No existe | **Adoptar** | Lente "presentarla" |
| **Elegir entre ideas** con 7 preguntas del oficio, sin puntajes (D14) | No existe | **Adoptar** | Nuevo: en el resumen semanal (1.1), comparar las chispas guardadas de la semana y recomendar cuál seguir, con razones |
| **Principios propios** (D26) después de 3 elecciones | El perfil creativo da contexto | **Adoptar** | Campo nuevo del perfil, usado en los prompts del planificador y de la elección. Barato |
| **Banco de descartes** (D25): lo descartado vuelve como material | "No me sirve" ajusta emparejamientos; la chispa guardada se vuelve neurona (88) | **Adaptar** | Que una chispa descartada como "ya la tuve" o "irrelevante" no vuelva, pero una "obvia" pueda volver como neurona con su motivo. Revisar si vale la pena |
| **Plantilla según el campo** (D9): núcleo común + campos por tipo | Lentes | **Ya está en parte** | Las lentes cubren lo esencial; el núcleo común ("la idea en una frase", "el insight") podría ser el primer mensaje del planificador |

### Retención

| Diseño nuevo | Lumbre hoy | Qué hacer | Dónde caería |
|---|---|---|---|
| Sin rachas (D17) | Sin rachas | **Ya está** | — |
| **Volver sin culpa** (D27): sin aviso de días perdidos, versión de 5 minutos | No está definido | **Adoptar** | Copy de la pantalla Hoy y de las push. Es regla de voz, casi gratis |
| Captura desde cualquier app con confirmación de conceptos (D19) | Share Extension y conceptualización | **Ya está** | Matiz: preguntar "¿qué te gustó?" al compartir mejora el concepto y es la línea de free de hoy |
| **Seguimiento de ideas en práctica** (D20) | No existe | **Adoptar** | Push en las fechas del plan que armó el planificador: "¿hiciste algo con esto?". Deja de preguntar tras 2 silencios seguidos. Es la mejor medida de si Lumbre sirve |
| Resumen semanal | Resumen semanal (1.1) | **Ya está** | Sumarle la elección (D14) y el seguimiento (D20) |
| Un rato sin pantalla, fragmento dictado por voz (D31) | Captura por voz | **Ya está** | — |
| Retos con fin, cruce global, perfil visible (v2 del diseño nuevo) | Grafo en 2.0 | **Para después** | — |

### Perfil, voz y planes

| Diseño nuevo | Lumbre hoy | Qué hacer | Dónde caería |
|---|---|---|---|
| Usuario objetivo: cualquier campo (decisiones de producto) | 5 perfiles + "Personalizado" | **Ya está** | Lumbre resuelve lo mismo con mejores herramientas |
| **Conocer al usuario de a poco** (D32), nunca el primer día | Perfil creativo en el onboarding | **Adaptar** | Mantener el onboarding corto y pedir intereses, principios y restricciones más adelante, en el momento que sirven |
| **No prometer ciencia que no hay** (D33) | No está escrito | **Adoptar** | Regla de voz en `design/system/README.md` y revisión del copy de tienda y landing |
| Voz con punto de vista (D34) | Voz de marca definida | **Ya está** | — |
| **Galería pública** (decisiones de producto) | No existe | **Choca** | No la recomiendo para la 1.x: exige moderación, reportes y bloqueo (reglas de Apple). La tarjeta para compartir ya cumple el rol de mostrar |
| **Plan Equipos aparte** (decisiones de producto) | Equipos en 2.0 | **Ya está** | — |
| **Un desarrollo gratis en free** (decisiones de producto) | Planificador solo Pro | **Adaptar** | Dar 1 hilo de planificador gratis (unos 10 mensajes) como prueba. El segundo es el mejor momento para ofrecer Pro. Cuesta centavos; ajustable en `plan_limits` |
| Métricas: retención 1/7/30, ideas llevadas a la práctica | Retención D1/D7/D30, ideas guardadas | **Adaptar** | Sumar a §13: "% de ideas con plan que el usuario dice haber probado" |

---

## Estado (2026-12-30)

Las propuestas "Adoptar" y "Adaptar" pasaron a `plan.md` (§4, §8 y §13) y a `plan-ejecucion.md` como pasos 96 a 104. Correspondencia:

| Paso | Qué toma de este documento |
|---|---|
| 96 | Volver sin culpa (D27), chispas sin ver hasta 3 (D16), no prometer ciencia (D33), "¿qué te gustó?" en la captura (D19) |
| 97 | Motivo "demasiado lejos"; banco de descartes (D25), a evaluar |
| 98 | Chispa híbrida (decisión 1), operadores (D23), línea propia al guardar (D29) |
| 99 | Modo problema con brief (D13, D15), cercano y lejano (D28), "Estoy trabado" (D21) |
| 100 | Instinto antes de la crítica (D30), Crítico con preguntas (D24), lentes nuevas y dos versiones opuestas (D10), núcleo común (D9) |
| 101 | Principios propios (D26), conocer al usuario de a poco (D32) |
| 102 | Elección con preguntas del oficio (D14), seguimiento de ideas en práctica (D20) y su métrica |
| 103 | Un desarrollo gratis en free |
| 104 | Tres cruces el primer día (D4), adaptado como segunda chance |

No pasaron: la galería pública (choca) y lo marcado "para después".

## Orden sugerido

Lo barato y compatible primero; lo que depende de tus decisiones, después.

1. **Ahora, sin decisiones:** reglas de voz D27 y D33 (copy), chispas no vistas hasta 3, motivo "demasiado lejos" en "No me sirve".
2. **Con el paso 30 (prompt de chispa):** operadores. Conviene sumarlos ahí, porque el set de evaluación es el mismo.
3. **Con el paso 91 (perilla):** probar "uno cercano y uno lejano".
4. **Planificador v3:** instinto antes de la crítica, Crítico con preguntas, lentes "probarla en 3 lugares" y "presentarla", principios propios.
5. **Con el resumen semanal (1.1):** elección entre ideas y seguimiento de ideas en práctica.
6. **Después de decidir 1 y 2** (decididas el 2026-12-30): el formato de la chispa (paso 98, pendiente), el modo problema con brief y "Estoy trabado" (hecho como Proyectos en la mira, paso 99) y el símbolo (el cuervo, pasos 94a y 95).

Hecho el 2026-12-30: ver "Estado".

---

## Lo que no se lleva

- **Fuentes y apunte:** las transcripciones de la playlist (`fuentes/`, 246 MB) y el apunte de Notion son material de estudio, no del producto.
- **Stack y plataforma del diseño nuevo:** Lumbre ya los decidió y coinciden (Swift y Kotlin, Supabase, RevenueCat).
- **Cuotas del diseño nuevo:** eran de relleno. Mandan los números de `plan.md` §8.
