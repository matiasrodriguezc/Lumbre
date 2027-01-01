# App de creatividad: documento de diseño

La app toma los intereses del usuario y, con IA, cruza conceptos lejanos entre sí para **provocar** ideas en el campo que le interesa. Funciona como un **ritual diario: un cruce de conceptos por día**. La IA funciona como director creativo: arma el brief, propone cruces, pregunta, critica y ayuda a elegir. **La idea la escribe el usuario.**

Este documento se arma fuente por fuente: cada material leído suma principios y decisiones de diseño.

## Decisiones de producto

| Tema | Decisión | Consecuencia |
|---|---|---|
| Usuario objetivo | **Cualquier campo**, público general | La salida se adapta con plantillas por tipo de campo (ver D9) |
| Co-creación | **La IA solo provoca**; el usuario escribe la idea | La IA no sintetiza ni redacta ideas. Excepción: en el desarrollo la IA sí trabaja, pero sobre cómo llevar la idea a la práctica, sin cambiar su núcleo |
| Rol de la IA ante la idea escrita | **Critica y repregunta**, nunca reescribe | La crítica es socrática: señala puntos débiles y hace preguntas |
| Brief inicial | **El usuario arma un brief corto al empezar**: campo y problema (obligatorios), objetivo, público y restricciones (opcionales) | Los cruces, la crítica y la elección se hacen contra el brief |
| Criterio para elegir | **La IA compara las ideas del usuario y recomienda cuál seguir, con razones.** Decide el usuario | La app no solo pregunta: también tiene criterio |
| Cadencia | **Un cruce por día**, como ritual. Llega con una notificación a la hora que elige el usuario | Es el corazón del producto y el motivo para volver. La incubación queda incorporada: entre un cruce y el siguiente pasa un día |
| Colaboración | **Plan Equipos aparte** | Tres planes: Free, Pro y Equipos |
| Privacidad | **Privado por defecto, con galería pública opcional** | El usuario puede publicar ideas para inspirar a otros. Hace falta moderación |
| Medición | Puntaje a cada provocación, ideas escritas, retención diaria e ideas llevadas a la práctica | Ver "Métricas" |
| Cruces en Free y Pro | **Free: el cruce del día** (3 el primer día, para asegurar el "ajá"). **Pro: el cruce del día más cruces extra a pedido** | El costo de Free es fijo y predecible: un cruce por usuario por día |
| Desarrollo de la idea | **Botón "Desarrollar".** La IA desarrolla la idea según el objetivo del usuario. **En Free se puede desarrollar una sola idea en total**, como prueba; en Pro, todas | Es el principal motivo para pagar. Probarlo una vez muestra el valor de Pro |
| Chat | **Chat con la IA en modo director creativo, en Pro** | Necesita reglas para no romper el "la IA solo provoca" (ver D12) |
| Mercado | **Global desde el inicio**, en español e inglés | Todo el contenido y los cruces en dos idiomas; notificaciones según la zona horaria de cada usuario |
| Construcción | **El fundador, programando con IA** | Cada funcionalidad se construye en dos apps; conviene que casi toda la lógica viva en el backend |
| Tecnología de las apps | **Nativas: Swift para iOS y Kotlin para Android** | Mejor experiencia y acceso directo a la captura y las notificaciones de cada plataforma, a cambio de mantener dos apps (ver "Plataforma y stack") |
| Web en v1 | **Solo links compartidos y galería** | Todo lo demás pasa en el teléfono |

## Posicionamiento: la app como director creativo

| Función de un director creativo | Dónde está en la app |
|---|---|
| Fijar el encargo (brief) | Etapa 1: brief inicial |
| Provocar sin hacer el trabajo del otro | Etapa 2: cruces con preguntas |
| Criticar y empujar a mejorar | Etapa 6: crítica socrática |
| Elegir qué ideas vale la pena seguir | Etapa 4: elección |

"Desarrollar" es más tarea de estratega o productor que de director creativo. No es un problema, pero hay que tenerlo en cuenta al comunicar qué es la app.

## Fuentes procesadas

| # | Fuente | Qué se leyó | Estado |
|---|---|---|---|
| 1 | James Webb Young, *A Technique for Producing Ideas* (1940; ed. McGraw-Hill 1965) | Reseña de 2 páginas de Archan Boonyanan (JARS 8(1), 2011), no el libro | Provisorio: el libro está en HathiTrust, pendiente de leer |
| 2 | Playlist de YouTube: bloque de dirección creativa (62 videos) | Transcripciones automáticas completas. Notas en `fuentes/playlist/notas/` (A1 a B2) y en el apunte de Notion | Procesado |
| 3 | Playlist de YouTube: resto de los temas (127 videos) | Transcripciones automáticas completas. Notas en `fuentes/playlist/notas/` (C1 a C7b) y en el apunte de Notion. Bloques: artistas, ciencia, técnicas, hábitos, motivación, gusto, IA (dos bloques), marca y storytelling, portfolio | Procesado. Los 2 videos sin subtítulos (018 y 120) se transcribieron con Whisper, así que están los 191 |
| 4 | Video sobre por qué las cosas se ven bien (estética y marcas: Porsche, Lamborghini, Starbucks, Tesla, Rolls-Royce, Apple, Rolex) | Transcripción compartida el 2026-12-31 | Procesado. Reglas en `design/system/README.md`, "Por qué se ve bien"; implicancias abajo, en "Desde el video sobre estética" |
| 5 | Video sobre la dirección de arte del lujo silencioso (Loro Piana, The Row, Brunello Cucinelli, Bottega Veneta); canal sin identificar, no está en la playlist | Transcripción compartida el 2026-12-31. Notas en el apunte de Notion («Notas por fuente», grupo «Gusto, estética y cultura») | Procesado. Implicancias abajo, en "Desde el video sobre el lujo silencioso" |
| 6 | Entrevista a Levi Knox, marketing de Ultra, en el podcast Sweat Equity (ángulos, fórmula *core three*, creadores y embudos); no está en la playlist | Transcripción compartida el 2026-12-31. Notas en el apunte de Notion («Notas por fuente», grupo «Marca, contenido y storytelling») | Procesado. Implicancias abajo, en "Desde la entrevista a Levi Knox sobre los ángulos de Ultra". Los segmentos auspiciados no se toman |
| 7 | Video de Omar (agencia Orrow Labs) sobre la fórmula de anuncios premium; no está en la playlist | Transcripción compartida el 2026-12-31. Notas en el apunte de Notion («Notas por fuente», grupo «Marca, contenido y storytelling») | Procesado. Implicancias abajo, en "Desde el video sobre la fórmula de anuncios premium". Cierra con una venta de sus servicios |
| 8 | Video sobre por qué algunas marcas se sienten premium (exclusividad, identificación y storytelling), probablemente de Omar (agencia Orrow Labs); no está en la playlist | Transcripción compartida el 2026-12-31. Notas en el apunte de Notion («Notas por fuente», grupo «Marca, contenido y storytelling») | Procesado. Implicancias abajo, en "Desde el video sobre exclusividad, identidad e historia". El autor no está confirmado; cierra con una venta de sus servicios |
| 9 | Video *The psychology of luxury branding*, probablemente del mismo canal que el del lujo silencioso; no está en la playlist | Transcripción compartida el 2026-12-31. Notas en el apunte de Notion («Notas por fuente», grupo «Gusto, estética y cultura») | Procesado. Implicancias abajo, en "Desde el video sobre la psicología del lujo". El autor no está confirmado; los datos de ventas vienen del auspiciante (Particle) |
| 10 | Video sobre Skylrk, Rhode y el squad (ADN visual de las marcas de Justin y Hailey Bieber y contenido con trama), probablemente del mismo canal que el del lujo silencioso; no está en la playlist | Transcripción compartida el 2026-12-31. Notas en el apunte de Notion («Notas por fuente», grupo «Marca, contenido y storytelling») | Procesado. Implicancias abajo, en "Desde el video sobre el ADN visual y los squads". El autor no está confirmado; el segmento auspiciado (Particle) no se toma |

Las fuentes de la playlist son sobre todo de publicidad, branding, moda y redes, y casi todos los autores venden cursos. Lo que viene de ahí se usa como criterio de oficio, no como evidencia. El bloque de ciencia (C2) separa en sus notas lo que tiene estudios detrás de lo que es opinión.

## Flujo de la app

Basado en las 5 etapas de Young, con dos etapas agregadas (elección y desarrollo).

1. **Recolección.** El usuario carga dos cosas distintas:
   - *Material general*: sus intereses, en sentido amplio. La app repregunta para entender cada uno. *(Young, etapa 1)*
   - *Brief*: campo de destino y problema concreto (obligatorios); objetivo, público y restricciones (opcionales). *(Young, etapa 1: material específico)*
2. **Provocación.** La IA cruza conceptos lejanos y presenta cada cruce con un operador (D23) y preguntas que empujan a conectarlos. El usuario anota un fragmento y marca qué tomó de cada concepto; después la app le pide dos fragmentos más y qué direcciones no consideró (D29). *(Young, etapa 2)*
3. **Incubación.** Está en la cadencia diaria: los fragmentos quedan guardados y, al día siguiente, el cruce nuevo llega junto con los fragmentos anteriores. Opcionalmente, un rato sin pantalla después del cruce, con el fragmento dictado por voz al volver (D31). *(Young, etapa 3)*
4. **Elección.** Si hay dos o más fragmentos o ideas, la IA los compara con las preguntas del oficio (D14) y con los principios propios del usuario (D26), y recomienda cuál seguir, con razones y sin puntajes. Decide el usuario. Lo descartado va al banco de descartes (D25). *(Agregada: criterio de director creativo)*
5. **Escritura de la idea.** El usuario escribe su idea en la plantilla: núcleo común más los campos de su tipo de campo (D9). Si se traba, puede pedir una pista del puente. *(Young, etapa 4)*
6. **Crítica y ajuste.** Antes de la crítica, el usuario marca su instinto sobre la idea (D30). La IA critica la idea contra el brief y las condiciones reales del campo, de a una pregunta por turno: las fijas de insight y de brief, las del banco del oficio (D24) y las propias de la idea. El usuario reescribe. Se repite hasta que el usuario la da por terminada. *(Young, etapa 5)*
7. **Desarrollo.** El usuario toca "Desarrollar" y hace el recorrido de 4 pasos (D10): encuadre, dos versiones opuestas, prueba en 3 puntos de contacto y plan según el objetivo. *(Young, etapa 5: forma práctica)*

### El ritual diario

Las etapas no se recorren de un tirón: se reparten en días.

- **Cada día:** llega el cruce del día. El usuario lo lee, lo puntúa y anota hasta tres fragmentos si le dispara algo (D29). Toma unos minutos; en días sin energía está la versión de 5 minutos, que es una sola frase (D27).
- **Cada semana:** la app junta los fragmentos de la semana y ofrece elegir cuál seguir (etapa 4).
- **Cuando el usuario quiere:** escribe una idea, la somete a crítica y la desarrolla (etapas 5 a 7).

## Primer uso (borrador)

**Objetivo:** que el usuario llegue al "ajá" (un cruce que le dispare algo propio) en **menos de 5 minutos**, sin crear cuenta antes. La carga profunda del perfil se deja para después.

| # | Pantalla | Qué hace el usuario | Qué hace la app | Por qué |
|---|---|---|---|---|
| 0 | Bienvenida | Lee una pantalla y toca "Empezar" | Explica la promesa y el trato: **"la app te provoca, la idea la creás vos"** | La gente espera que la IA le dé la idea; hay que ajustar esa expectativa desde el inicio |
| 1 | Intereses | Carga 3 a 5 intereses (chips sugeridos o texto libre) | Pide hobbies, temas que lo atrapan, cosas que sabe hacer | Material general (P3) |
| 2 | Repregunta | Responde una pregunta corta por interés | Pregunta qué le atrae de cada uno (ej.: de la cocina, ¿la química, el ritual o compartir?) y abre **subconceptos** | Entender bien la entrada (P6) y tener más conceptos para cruzar |
| 3 | Brief | Escribe el campo y el problema. Opcional, con chips de un toque: objetivo (probarla, presentarla, ejecutarla, investigarla, todavía no sé), público y restricciones | Detecta el tipo de campo para elegir la plantilla. Si el usuario no tiene un problema, ofrece 3 candidatos | D1, D9, D13 |
| 4 | Primera provocación | Lee **un** cruce, lo puntúa y abre la pista si se traba. Si no le dispara nada, toca "Otro cruce" (hasta 3 gratis en esta sesión) | La tarjeta muestra concepto A × concepto B → el problema, con 2 preguntas y la pista del puente oculta | D2, D4, D8. Es el momento del "ajá" |
| 5 | Fragmento | Anota lo que se le ocurrió en una nota rápida | Guarda el fragmento junto a su cruce | Etapa 2 de Young |
| 6 | Elección | Si anotó 2 o más fragmentos, elige cuál seguir | Compara los fragmentos contra el brief y recomienda uno, con razones. Avisa que en Free puede desarrollar una sola idea | D14. Elegir importa más porque Free tiene un solo desarrollo |
| 7 | Bifurcación | Elige "Escribir la idea ahora" o "Dejarla reposar" | Si elige reposar: pide crear cuenta y permiso de notificaciones, y le pregunta a qué hora quiere recibir el cruce de cada día | Cadencia diaria (D7). La cuenta se pide cuando hay algo que guardar |
| 8 | Escritura | Escribe la idea en la plantilla de su campo, con sus fragmentos a la vista | Muestra los campos de la plantilla, sin rellenar nada | La IA no escribe la idea |
| 9 | Crítica | Lee 2 o 3 observaciones con preguntas y reescribe | Critica contra el brief y las condiciones reales del campo, sin reescribir | D5 |
| 10 | Cierre | Da la idea por terminada y la puntúa | Pide crear cuenta para guardar y la hora del cruce diario (si no los eligió). Ofrece publicar en la galería (apagado por defecto). Muestra cuánto le queda de la cuota Free | Métricas; privacidad por defecto |
| 11 | Desarrollar | Toca "Desarrollar" y confirma o cambia el objetivo | Arma el desarrollo. En Free avisa antes: "Es tu desarrollo gratis; para desarrollar más ideas, pasá a Pro" | D10. El usuario prueba el valor de Pro con su propia idea |

**Día 2 en adelante.** A la hora elegida llega el cruce del día, junto con los fragmentos pendientes. A fin de semana llega el resumen para elegir qué fragmento seguir.

**Pro en el primer uso.** No se ofrece de entrada. Aparece cuando el usuario toca un límite: un cruce extra en el día, cantidad de intereses, segunda ronda de crítica o **un segundo desarrollo**. Este último es el más fuerte: el usuario ya vio qué hace "Desarrollar" con una idea suya y quiere repetirlo.

## Retención

**Objetivo:** que el usuario vuelva por hábito y, sobre todo, porque invirtió en la app. El cruce diario solo cubre el hábito; la inversión es lo que más retiene.

Marco de referencia (todavía no leído, ver material pendiente): el **modelo Hook** de Nir Eyal (disparador, acción, recompensa variable, inversión) y el **modelo de Fogg** (una conducta ocurre cuando coinciden motivación, facilidad y disparador).

| Mecanismo | Qué aporta | Cómo funciona | Versión |
|---|---|---|---|
| Cruce del día | Disparador + recompensa variable | Ver "El ritual diario" | v1 |
| Captura de material | Inversión + disparador propio | Desde cualquier app del teléfono, el usuario comparte con la app un link, una foto o una frase. La app saca conceptos, los suma al perfil y los usa en cruces futuros | v1 |
| Seguimiento de ideas en práctica | Inversión | Después de "Desarrollar", la app pregunta por los pasos en las fechas del plan ("¿probaste el experimento? ¿qué pasó?") y ajusta el plan con las respuestas | v1 |
| "Estoy trabado" | Utilidad | Pregunta qué frena y ofrece un cruce o una consigna concreta sobre un problema que el usuario escribe ahí mismo (D21) | v1 |
| Volver sin culpa | Facilidad | Sin rachas ni avisos de días perdidos; al volver, retomar un fragmento, la versión de 5 minutos o contar qué se interpuso (D27) | v1 |
| Resumen semanal | Disparador de baja frecuencia | Fragmentos de la semana + recomendación de cuál seguir | v1 (ya está en el flujo) |
| Perfil visible | Inversión | Mapa de conceptos que crece con intereses, capturas, fragmentos e ideas | v2 |
| Retos con fin | Progreso | Programas cortos, por ejemplo "7 días, 7 cruces para tu problema" | v2 |
| Cruce global del día | Social | Un mismo cruce para todos, además del personal; después se ven las ideas publicadas en la galería | v2 |

## Plataforma y stack

**Plataforma:** dos apps **nativas**: **Swift (SwiftUI) para iOS y Kotlin (Jetpack Compose) para Android**. Con lanzamiento global hacen falta las dos: en Latinoamérica y buena parte del mundo domina Android, y en EE.UU. iOS tiene más de la mitad del mercado y la gente paga más por apps.

**Principio de arquitectura: apps livianas, lógica en el backend.** Como hay dos apps, todo lo que se pueda vive en el backend: generación de cruces, preguntas, crítica, elección, desarrollo, plantillas por campo y textos de la IA. Las apps muestran y capturan; casi no deciden nada. Así cada funcionalidad nueva se programa una vez y las dos apps solo cambian pantallas.

| Pieza | Propuesta | Por qué |
|---|---|---|
| App iOS | **Swift + SwiftUI**, en Xcode | El camino nativo de Apple |
| App Android | **Kotlin + Jetpack Compose**, en Android Studio | El camino nativo de Google |
| Captura desde otras apps | iOS: *Share Extension*. Android: *intent* de "compartir" | En nativo es el camino más directo, aunque sigue siendo la pieza más delicada: conviene probarla primero |
| Notificaciones | Push de Apple (APNs) y de Google (Firebase Cloud Messaging), enviadas desde el backend | El cruce del día llega a la hora local de cada usuario |
| Backend | **Supabase**: base de datos, cuentas, archivos, funciones y tareas programadas | Junta casi todo el backend en un solo servicio. Incluye búsqueda por vectores (pgvector), que sirve para medir la distancia semántica entre conceptos |
| Llamadas a la IA | Siempre desde el backend, nunca desde el teléfono | Protege las claves y permite controlar el costo por usuario |
| Cruces del día | Tarea programada que los genera en lote antes de la hora de cada zona horaria | Generar en lote es más barato que en el momento (D18) |
| Suscripciones | Compras dentro de la app de Apple (StoreKit) y Google (Play Billing), con RevenueCat encima | Las tiendas exigen cobrar las suscripciones digitales con su sistema. RevenueCat tiene librerías para Swift y Kotlin y unifica las dos tiendas en un solo lugar |
| Web (links y galería) | Sitio web chico aparte (por ejemplo, Next.js), que lee del mismo backend | Sin código compartido con las apps, conviene que sea lo más simple posible |
| Idiomas | Español e inglés desde el inicio, con textos de la app traducibles y la IA respondiendo en el idioma del usuario | Mercado global |
| Modelo de IA | A definir | Depende de calidad, costo y latencia; ver hueco de costo por generación |

**Herramientas:** Mac con Xcode (obligatoria para iOS) y Android Studio.

**Costos fijos de publicar:** cuenta de desarrollador de Apple (USD 99 por año) y de Google Play (USD 25, una sola vez).

### Requisitos de las tiendas que afectan el diseño

- **Borrar la cuenta desde la app.** Apple lo exige a toda app que permite crear cuentas.
- **Contenido de usuarios (galería).** Apple exige poder reportar contenido, bloquear usuarios y filtrar lo inapropiado. Esto define parte de la moderación de la galería (hueco 4).
- **Privacidad.** Las dos tiendas piden declarar qué datos se recolectan y para qué, incluido lo que se manda a un servicio de IA.

### Riesgos técnicos

1. **Dos apps para una persona.** Cada pantalla se construye dos veces y las dos apps pueden desincronizarse. Se mitiga con apps livianas (lógica en el backend) y con una sola especificación de pantallas para las dos. Además conviene ordenar el trabajo: construir primero una app completa y después la otra, en lugar de avanzar las dos a la vez.
2. **La extensión "compartir con".** Es lo más delicado de construir y probar. Conviene hacer una prueba mínima en cada plataforma antes de construir el resto.
3. **Calidad de los cruces en dos idiomas.** Hay que verificar que los cruces y las preguntas sean igual de buenos en español y en inglés.
4. **Zonas horarias.** Con usuarios en todo el mundo, la generación en lote tiene que repartirse a lo largo del día.

## Principios

**P1. Una idea es una combinación nueva de elementos viejos.** *(Young)*
La app no inventa de cero: combina material que ya existe. Esto valida la mecánica central.

**P2. Crear ideas depende de ver relaciones y sacar un principio general.** *(Young)*
Lo valioso no es juntar A con B, sino extraer un principio de A y aplicarlo en B.

**P3. Hacen falta dos tipos de material: el general y el específico.** *(Young)*
Los intereses sueltos solos no alcanzan. La idea necesita anclarse en un problema concreto del campo de destino.

**P4. El material general es un depósito que crece toda la vida.** *(Young)*
Los intereses del usuario no son una lista que se carga una vez.

**P5. Una buena idea mejora cuando se somete a crítica.** *(Young)*
La crítica no es un filtro final: hace crecer la idea.

**P6. Si el material de entrada se interpreta mal, falla todo el proceso.** *(Boonyanan, sobre Young)*
La calidad de la entrada define la calidad de la idea.

**P7. Un insight no es una observación.** *(Murray, playlist 086, 094, 144, 158)*
Un insight es una verdad humana no dicha, con tensión. Una observación es obvia. Es la diferencia más citada entre un problema bien planteado y uno flojo.

**P8. Una idea no es una ejecución.** *(Murray 094, 144; Morgan 148)*
Una idea entra en una frase y genera muchas ejecuciones ("tiene patas"). Una pieza llamativa sola es una táctica.

**P9. La restricción mejora el resultado.** *(Waight Keller 169, Martens 180, casos 115 y 185)*
Límites de presupuesto, forma o tiempo concentran la idea. Respalda las restricciones del brief y los cruces con límite.

**P10. Se dirige con preguntas, no con órdenes.** *(094, 148, 093, 133)*
El buen director creativo da feedback accionable, ayuda al otro a ver la visión y no le hace el trabajo. Respalda que la IA critique con preguntas y no reescriba.

**P11. Los conceptos salen de mezclar lo propio, la categoría y algo inesperado.** *(casos 087, 110, 115, 185)*
Lo que el cliente piensa y colecciona, lo que hace su categoría (para hacer lo opuesto) y un ingrediente lejano. Es la mecánica de la app vista en la práctica.

**P12. La mejor recombinación es casi toda conocida, con un toque lejano.** *(Epstein 044, citando a Uzzi; 015; 012)*
Los trabajos más influyentes combinan conocimiento convencional con una conexión inusual. Un cruce con los dos conceptos igual de lejanos puede quedar sin ancla.

**P13. El gusto se forma, no se trae.** *(Design Theory 061, 062; 076; 125; Gannon 152)*
Se forma con exposición a cosas variadas, conocimiento del contexto y la costumbre de preguntarse qué sentiste y por qué. Se protege del algoritmo, que repite lo que ya te gusta.

**P14. La gente deja de crear por motivos emocionales, no por falta de ideas.** *(C4a y C4b: 009, 020, 041, 054)*
Juicio, comparación, vergüenza, perfeccionismo y falta de sentido. Lo que hace volver es bajar el costo emocional: acción chica, sin público, sin culpa.

**P15. La dirección es humana; la IA ejecuta.** *(Gannon 142, 152, 168; 172; 103; 113)*
Quienes trabajan con IA ponen ellos las referencias, el criterio y la elección. Ninguna fuente deja que la IA decida el concepto sin revisión. Respalda que la IA provoque y no escriba, aunque las fuentes sí la usan para producir borradores y variantes.

## Decisiones de diseño

| # | Decisión | Viene de |
|---|---|---|
| D1 | El usuario carga **intereses** (material general) y un **brief** con el campo y un problema concreto (material específico). Sin problema, la app ofrece candidatos. | P3 |
| D2 | Cada cruce viene con **preguntas que apuntan al principio general** de A que podría aplicarse en B. El puente completo está disponible como **pista**, a pedido. | P2, decisión de co-creación |
| D3 | El perfil de intereses es **persistente y crece**: el usuario lo amplía con el tiempo y la app lo reutiliza. | P4 |
| D4 | **Un cruce por día** (3 el primer día). El usuario anota un fragmento si el cruce le dispara algo. En Pro puede pedir cruces extra. | Etapa 2 de Young, decisión de cadencia |
| D5 | Después de que el usuario escribe la idea, la IA **critica y repregunta sin reescribir**, contra el brief y las condiciones reales del campo. | P5, decisión de rol de la IA |
| D6 | La carga de intereses no es una lista: la app **repregunta** para entender bien cada interés antes de usarlo. | P6 |
| D7 | El cruce del día llega con una **notificación a la hora que elige el usuario**, junto con los fragmentos pendientes. | Etapa 3 de Young, decisión de cadencia |
| D8 | Cada provocación se puede **puntuar**; los puntajes sirven para calibrar la distancia entre conceptos. | Decisión de medición |
| D9 | La plantilla de idea tiene un **núcleo común** para todos los campos: la idea en una frase, el insight, cómo funciona (2 o 3 ingredientes o mecanismos) y qué tomó de cada concepto del cruce. La app detecta el **tipo de campo** (negocio, obra, investigación, campaña, etc.) y agrega encima los campos propios de ese tipo. | Decisión de usuario objetivo; X2 (086, 094, 123) |
| D10 | "Desarrollar" es un **recorrido en 4 pasos**: (1) el usuario encuadra la idea como "¿cómo podríamos…?"; (2) escribe dos versiones opuestas de la idea y elige o mezcla; (3) la prueba en 3 puntos de contacto donde aparecería y anota qué se rompe; (4) la IA arma el plan a partir de una pieza ancla, según el **objetivo del brief** (si no está, lo pide). Por objetivo: *probarla* → experimento mínimo con métrica de éxito; *presentarla* → one-pager o pitch, más un **ensayo de objeciones** en el que la IA hace de cliente escéptico; *ejecutarla* → pasos, recursos y riesgos; *investigarla* → antecedentes y preguntas abiertas. Las dos versiones opuestas cambian **una sola cosa** entre sí, para que se vea qué aporta. En todos los objetivos la IA pregunta además **a quién le consultarías qué** y **en qué momento la idea puede decepcionar**. Para *presentarla*, el usuario escribe la historia en **cinco líneas** (situación, deseo, conflicto, cambio, resultado) guiado por preguntas. Los pasos 1 a 3 y la historia los escribe el usuario; la IA solo pregunta. | Etapa 5 de Young, decisión de desarrollo; X5 (087, 110, 115, 185, 160, 164); Y9 (191, 184, 104, 114, 113) |
| D11 | El desarrollo **no cambia el núcleo de la idea**. Si la IA detecta un problema de fondo, lo señala como pregunta y el usuario decide. | Decisión de co-creación |
| D12 | El chat funciona en **modo director creativo**: responde dudas sobre el cruce, el campo o el desarrollo y hace preguntas. Si el usuario pide "dame la idea", la IA devuelve preguntas o un cruce nuevo, no una idea armada. | Decisión de co-creación |
| D13 | El brief tiene **solo dos campos obligatorios** (campo y problema). Objetivo, público y restricciones se cargan con un toque o se saltean, y se pueden editar después. Las restricciones se usan para orientar los cruces, no solo para criticar. | Decisión de brief, tiempo al "ajá" |
| D14 | La elección compara fragmentos o ideas con **preguntas fijas y visibles del oficio**: ¿hay insight o es una observación?, ¿es una idea o una ejecución (entra en una frase)?, ¿tiene patas (da para muchas piezas)?, ¿se distingue de lo que hace su categoría?, ¿entra en los recursos del brief?, ¿qué siente quien la recibe?, ¿usa algo que el usuario sabe y otros no? **Sin puntajes**: la IA responde con razones, recomienda una y no descarta ninguna. Decide el usuario. | Runco y Jaeger (originalidad + utilidad); X3 (094, 144, 148, 153, 169, 185) |
| D15 | *Provisoria.* Si hay un brief activo, el cruce del día va sobre su problema. Si no, es un **cruce libre** entre intereses, como ejercicio de curiosidad, que el usuario puede enganchar a un proyecto. | Decisión de cadencia |
| D16 | *Provisoria.* Si el usuario no abre la app, los cruces **se acumulan hasta 3**: puede ponerse al día sin juntar una pila. | Decisión de cadencia |
| D17 | La app cuenta **días y fragmentos en total, sin rachas** ni avisos de días perdidos. Una racha empujaría a anotar cualquier cosa para no cortarla, y la culpa alimenta el abandono. | Decisión de cadencia; Y1 (P14: 009, 020, 041, 117) |
| D18 | Los cruces del día se **generan de antemano** (por ejemplo, de noche y en lote), no en el momento. Baja el costo y la notificación llega con el cruce listo. | Costo |
| D19 | En la captura, la app **muestra qué conceptos sacó** de lo que el usuario compartió y el usuario los confirma o corrige antes de sumarlos al perfil. Todo va a **una sola bandeja** con pocas categorías amplias. Al capturar hay una línea opcional: qué te gustó, qué no, qué sentiste. La app detecta **repeticiones** y las devuelve como pregunta ("esto apareció 4 veces, ¿qué te llama?") y muestra cómo cambió el gusto con los meses. | P4, P6; Y7 (P13: 076, 165, 112, 114, 152) |
| D20 | El seguimiento de ideas pregunta **en las fechas del plan de desarrollo** y deja de insistir si el usuario no responde dos veces seguidas. Las respuestas alimentan la métrica de ideas llevadas a la práctica. | Etapa 5 de Young, métrica |
| D21 | "Estoy trabado" **no necesita brief**: el usuario escribe el problema en el momento. Primero pregunta **qué frena exactamente** y según la respuesta ofrece un cruce o una consigna concreta: bajar la vara a 15 minutos, un límite impuesto (un color, una versión mala primero) o una de las consignas de 027 aplicada al problema. En Free cuenta como cruce extra limitado; en Pro es libre. | Retención por utilidad; Y10 (027, 019, 128, 072) |
| D22 | La v1 incluye cruce del día, captura, seguimiento, "Estoy trabado" y resumen semanal. Perfil visible, retos y cruce global quedan para la v2. | Prioridad |
| D23 | Cada cruce trae, además de A × B, un **operador** que propone cómo combinarlos: transporte (llevar uno al lugar del otro), choque, escala, tensión, desplazamiento o restricción, más seis nuevos: **restar y reemplazar, dar vuelta la pregunta, metáfora, edición mínima** ("cambiá solo un 3 %"), **alteración de componentes** y **choque de motivaciones**. Cada operador es una **receta de 3 pasos**: una acción, "¿qué beneficio trae?" y una pregunta pivote. Al anotar un fragmento, el usuario marca **qué cualidad tomó** de cada concepto. El catálogo con paso a paso está en las notas de técnicas (C3). | X4 (089, 140, 123); P9; Y2 (045, 011, 080, 012, 015, 174, 008) |
| D24 | La crítica tiene dos **preguntas fijas** además de las propias de cada idea: la **prueba de insight** (si la idea se apoya en algo obvio, la IA pregunta qué tensión hay y pide reescribirlo "más salvaje") y el **guardián del brief** (si la idea se alejó mucho del problema original, pregunta si fue a propósito). La crítica hace **una pregunta por turno**, no una lista. Además de las fijas, rota un banco de preguntas del oficio: ¿es solo raro o revela algo?; ¿esto está porque sirve al brief o porque queda lindo?; ¿podría responder a cualquier otro brief?; ¿sigue en pie si sacás uno de los dos conceptos?; ¿qué es tuyo y qué es prestado?; ¿se entiende en cinco segundos?; ¿cuál es el movimiento obvio y qué lo llevaría más lejos? | X1 (P7), X8 (153, 182); Y5 (152, 015, 154, 103, 191, 070, 106, 157) |
| D25 | **Banco de descartes.** Cada idea o fragmento descartado se guarda con el motivo, en una línea. El banco vuelve como material para cruces futuros. | X6 (177, 087, 115); P4 |
| D26 | **Principios propios.** Después de 3 elecciones, la app le pide al usuario escribir 2 o 3 principios de su criterio. La crítica y la elección los usan como pregunta ("dijiste que preferís lo simple: ¿esta lo es?"). Se pueden editar cuando quiera. | X7 (129); hueco 10 |
| D27 | **Volver sin culpa.** Si el usuario falta, al volver elige entre retomar un fragmento, hacer la **versión de 5 minutos** del cruce (solo la idea en una frase) o contar qué se interpuso (tiempo, miedo, cansancio, falta de ganas). Según la causa, cambia el paso siguiente. La versión de 5 minutos está disponible todos los días. | Y1 (P14: 009, 020, 034, 041, 054) |
| D28 | *A probar.* **Distancia del cruce:** un concepto cercano al campo del brief y otro lejano, en lugar de dos igual de lejanos. Se compara con usuarios contra cruces de dos conceptos lejanos. | Y3 (P12: 044; 099, 190) |
| D29 | **No quedarse con la primera idea.** Después del primer fragmento, la app pide dos más sobre el mismo cruce ("¿cuál es la segunda respuesta correcta?") y pregunta qué direcciones no se consideraron. Se puede saltar (por ejemplo, en la versión de 5 minutos), pero es el camino por defecto. | Y4 (037, 048, 019, 012, 010) |
| D30 | **Primero el instinto, después la crítica.** Antes de ver las preguntas, el usuario marca en un toque cómo se siente con su idea (me convence, dudo, no sé) y escribe por qué en una línea. Después de la crítica anota si cambió de opinión. No es puntaje y no se muestra como número. | Y6 (028, 069, 057, 111, 142) |
| D31 | **Incubación activa opcional.** Después del cruce, la app ofrece un rato sin pantalla (caminar, de 10 a 20 minutos, sin notificaciones) y al volver el fragmento se puede dictar por voz. Complementa la incubación de un día. | Y8 (015, 043, 007, 017, 056, 116) |
| D32 | **Conocer al usuario de a poco.** En los días siguientes al primer uso, nunca el primer día, la app pregunta de a una: recuerdos tempranos de gusto, una obra o persona que admira y por qué, cómo trabaja mejor (calma o presión, mañana o noche) y para qué crea. Las respuestas alimentan los cruces y los principios propios, y ajustan la hora y el tono de los avisos. | Y11 (149, 174, 017, 067) |
| D33 | **No prometer ciencia que no hay.** Cuando la app explica por qué propone algo, dice si viene de un estudio o de la práctica de alguien, y no usa cifras dudosas (dopamina, "28 % más feliz", George Land). | Y12 (bloques de ciencia, técnicas y hábitos) |
| D34 | **Identidad con punto de vista.** El fucsia marca lo que es del usuario y lo de la IA va en gris. Hay un gesto artístico estable para no caer en una estética genérica. La voz de la app es calma y hace preguntas: se definen cinco palabras que nunca dice (por ejemplo, "¡genial!" o "puntaje"). No hay vibraciones ni sonidos de festejo: solo confirman hechos reales. Se detalla en la identidad visual, cuando se elija el logo. | Y13 (106, 125, 057, 058, 059) |
| D35 | **El símbolo de la app es un cuervo de Nueva Caledonia** de perfil, con el ojo en rosa (cambiado el 2026-12-30; antes era un razorbill). Las opciones de neurona A a J y las de razorbill quedan descartadas como símbolo. Se mantienen la estética quiet luxury, la placa gris sólida (oscura en modo oscuro, clara en modo claro), el negro sólido y el acento fucsia. Falta diseñar el ave y definir por qué un razorbill (qué cuenta de la app). | Decisión del usuario (2026-12-29) |

## Funcionalidades: Free, Pro y Equipos (borrador)

**Criterio de corte.** Free tiene que dar el "ajá" completo al menos una vez: cargar intereses y brief, recibir cruces que provoquen, elegir, escribir una idea, recibir crítica y desarrollarla una vez. Las preguntas y la pista del puente no se cobran, porque son lo que diferencia a la app. Pro vende **llevar ideas a la práctica** (Desarrollar y chat), además de volumen, control y continuidad. Equipos suma trabajo compartido.

Las cantidades son provisorias: dependen del costo por generación, que todavía no está estimado.

| Etapa | Funcionalidad | Free | Pro | Respaldo |
|---|---|---|---|---|
| 1. Recolección | Perfil de intereses con repreguntas | Hasta 5 intereses | Ilimitado; el perfil crece con el uso | Young (P4, P6) |
| 1. Recolección | Importar intereses de otras fuentes (notas, Notion, marcadores, lecturas) | No | Sí | Young (P4). **Falta cómo extraer intereses** |
| 1. Recolección | Brief (campo, problema, objetivo, público, restricciones) | 1 proyecto activo | Varios proyectos | Young (P3). Material sobre briefs pendiente |
| 2. Provocación | Cruces con distancia calibrada | Distancia automática (un concepto cercano al brief y otro lejano, a probar) | Control "más seguro ↔ más audaz" | D28; Uzzi vía Epstein (044). Olson y Hekkert pendientes |
| 2. Provocación | Cruces | El cruce del día (3 el primer día) | Cruce del día + extras a pedido; fijar o descartar conceptos; operaciones para mutar (SCAMPER) | Young (etapa 2). Técnicas pendientes |
| 2. Provocación | Preguntas y pista del puente | Sí | Sí | Young (P2). Gentner pendiente |
| 2. Provocación | Operador del cruce (12 operadores, como recetas de 3 pasos) y "qué tomaste de cada concepto" | Sí | Sí | D23 (playlist: técnicas) |
| 2. Provocación | Tres fragmentos por cruce y "qué no consideraste" | Sí | Sí | D29 |
| 2. Provocación | Versión de 5 minutos del cruce | Sí | Sí | D27 |
| 2. Provocación | Puntuar cada provocación | Sí | Sí | Métrica |
| 3. Incubación | Notificación diaria con el cruce y los fragmentos pendientes | Sí, a la hora elegida | Sí, a la hora elegida | Decisión de cadencia |
| 3. Incubación | Rato sin pantalla y fragmento dictado por voz | Sí | Sí | D31 |
| 4. Elección | Comparar y recomendar cuál seguir, con preguntas del oficio y sin puntajes | Resumen semanal: elegir entre los fragmentos de la semana | Cuando quiera, entre todas las ideas guardadas | D14. Runco y Jaeger, playlist. Amabile pendiente |
| 4. Elección | Principios propios | Sí | Sí | D26 (playlist 129) |
| 4. Elección | Banco de descartes que vuelve a los cruces | Últimos 20 descartes | Ilimitado | D25 (playlist 177) |
| 5. Escritura | Plantilla: núcleo común más campos según el tipo de campo | Núcleo común y tipos básicos | Todos los tipos de campo | D9 |
| 5. Escritura | Cuota de ideas | Ej.: 5 por mes | Mucho más alta o ilimitada | **Falta el costo por generación** |
| 6. Crítica | Crítica socrática (sin reescribir) | 1 ronda por idea | Rondas ilimitadas; crítica desde roles (usuario final, experto, inversor) | Young (P5) |
| 6. Crítica | Instinto antes de la crítica | Sí | Sí | D30 |
| 6. Crítica | Preguntas fijas (insight, guardián del brief) y banco rotativo del oficio, de a una por turno | Sí | Sí | D24 (playlist) |
| 6. Crítica | Chequeo "¿esto ya existe?" | No | Búsqueda de antecedentes | **Sin respaldo** |
| 7. Desarrollo | "Desarrollar": recorrido de 4 pasos y plan según objetivo | Una sola idea en total, como prueba | Todas las ideas | D10. Young (etapa 5), playlist (casos de marca) |
| 7. Desarrollo | Ensayo de objeciones e historia en cinco líneas (objetivo "presentarla") | Dentro del único desarrollo | Sí | D10 (playlist 160, 164, 191) |
| Retención | Captura de material, con "qué te gustó" y repeticiones devueltas como pregunta | Con límite (ej.: 10 por mes) | Ilimitada, con la evolución del gusto en el tiempo | Young (P4); D19 |
| Retención | Preguntas para conocer al usuario de a poco | Sí | Sí | D32 |
| Retención | Seguimiento de ideas en práctica | Sobre su único desarrollo | Sobre todos los desarrollos | Young (etapa 5) |
| Retención | "Estoy trabado" | 1 por semana | Sin límite (cuenta como cruce extra) | — |
| Retención | Retos con fin (v2) | 1 reto de prueba | Todos | — |
| Retención | Cruce global del día (v2) | Sí | Sí | — |
| Transversal | Chat con la IA | No | Sí, con límite de uso razonable | **Faltan las reglas del chat** (D12) |
| Transversal | Historial de ideas | Últimas 10 | Ilimitado, con mapa de ideas y conceptos | — |
| Transversal | Exportar (PDF, Notion, Docs) | No | Sí | — |
| Transversal | Galería pública opcional | Publicar y explorar | Publicar y explorar | Decisión de privacidad |
| Plan Equipos | Proyectos y briefs compartidos, intereses del equipo, crítica entre miembros | — | — (plan aparte) | **Sin respaldo**: creatividad en grupo |

## Métricas

| Métrica | Qué mide | Cómo se obtiene |
|---|---|---|
| Puntaje a cada provocación | Si los cruces sirven; calibra la distancia | El usuario puntúa cada cruce |
| Ideas escritas | Si las provocaciones terminan en ideas | Provocaciones que llegan a una idea guardada |
| Retención diaria | Si el ritual se sostiene | Porcentaje de usuarios que abren el cruce del día a los 1, 7 y 30 días |
| Ideas llevadas a la práctica | Si la app genera valor real | Respuestas al seguimiento de cada desarrollo; para las ideas sin desarrollo, encuesta semanas después: "¿hiciste algo con esta idea?" |
| Capturas por usuario | Si el usuario invierte en su perfil | Capturas por semana |
| Uso de "Estoy trabado" | Si la app sirve en momentos de necesidad real | Veces por usuario por mes, y cuántas terminan en un fragmento |

## Propuestas desde la playlist (aprobadas)

Salen del bloque de dirección creativa. **Aprobadas todas el 2026-12-28** y pasadas a decisiones: X1 y X8 → D24, X2 → D9, X3 → D14, X4 → D23, X5 → D10, X6 → D25, X7 → D26.

**Lo que confirma.** Cruzar campos lejanos (Morgan 148: "al creativo le faltan puntos para conectar"; inspirarse fuera del propio medio, 166). Que la IA provoque y no escriba (146 usa IA para ordenar y criticar, pero reescribe todo con su voz; en 185 "el concepto lo pone la persona"). Que la crítica sea con preguntas (P10). Las restricciones del brief (P9). El ritual corto y diario (las ideas llegan fuera del escritorio, en bloques cortos: 153, 162, 181).

| # | Propuesta | Qué cambia | De dónde sale |
|---|---|---|---|
| X1 | **Prueba de insight en la crítica.** Si el problema o la idea se apoya en algo obvio, la IA pregunta: ¿qué tensión hay?, ¿qué no se dice? El usuario lo reescribe "más salvaje". | Suma una pregunta fija a la crítica. No agrega campos obligatorios al brief (D13 sigue igual). | P7 |
| X2 | **Núcleo común de la plantilla de salida:** la idea en una frase, el insight, cómo funciona (2 o 3 ingredientes o mecanismos) y qué tomó de cada concepto del cruce. Cada tipo de campo agrega lo suyo encima. | Resuelve en parte el hueco 1: en vez de una plantilla por campo, un núcleo común más extras. | 086, 094, 123 |
| X3 | **Criterios de elección como preguntas del oficio:** ¿insight u observación?, ¿idea o ejecución?, ¿tiene patas?, ¿es distinta de lo que hace su categoría?, ¿entra en los recursos?, ¿qué siente quien la recibe? | Reemplaza los 4 criterios abstractos de D14. Responde la pregunta abierta de los puntajes: las fuentes juzgan con preguntas, no con números, así que se muestran solo razones. | 094, 144, 148, 153, 169, 185 |
| X4 | **El cruce trae un operador.** Además de A × B, cada cruce propone una forma de combinarlos: transporte, choque (*clash*), escala, tensión, desplazamiento o restricción. Y pide al usuario que anote qué cualidad toma de cada concepto. | Da forma al hueco 6 (qué se cruza) y hace las preguntas del cruce más concretas. | 089, 140, 123 |
| X5 | **"Desarrollar" como recorrido:** (1) encuadre "¿cómo podríamos…?"; (2) el usuario escribe dos versiones opuestas de la idea; (3) la prueba en 3 puntos de contacto, para ver qué se rompe; (4) plan desde una pieza ancla. Para el objetivo "presentarla", además, un ensayo de objeciones: la IA hace de cliente escéptico. | Resuelve buena parte del hueco 8 (catálogo de desarrollos). | 087, 110, 115, 185, 160, 164 |
| X6 | **Banco de descartes.** Las ideas descartadas se guardan con el motivo y vuelven como material para cruces futuros. | Nuevo. Encaja con el perfil que crece (P4) y con la captura. | 177 ("nada se desperdicia"), 087 y 115 (lo rechazado informa) |
| X7 | **Principios propios.** Después de varias elecciones, la app le pide al usuario que escriba 2 o 3 principios de su criterio ("prefiero lo simple a lo ingenioso"). La crítica y la elección los usan después. | Nuevo, para Pro o para el modo director creativo. Ayuda con el hueco 10, porque el criterio pasa a ser del usuario y no del modelo. | 129 (el gusto no escala, los principios sí) |
| X8 | **Guardián del brief.** Cuando la idea se aleja mucho del problema original, la IA pregunta si es a propósito. | Suma una pregunta a la crítica. | 153, 182 |

**Lo que no se toma:** los filtros de "demanda primero" (084, 129) vienen de crecer en redes y empujan a lo que ya funciona, lo contrario de lo que busca la app. Las recetas de carrera (cómo llegar a director creativo) no aplican.

## Propuestas desde la playlist, parte 2 (aprobadas)

Salen de los bloques C1 a C7b (127 videos). Junté las propuestas que se repetían entre bloques. **Aprobadas todas el 2026-12-28** y pasadas a decisiones: Y1 → D17 y D27, Y2 → D23, Y3 → D28, Y4 → D29, Y5 → D24, Y6 → D30, Y7 → D19, Y8 → D31, Y9 → D10, Y10 → D21, Y11 → D32, Y12 → D33, Y13 → D34.

**Lo que confirma.** Cruzar campos lejanos y recombinar es lo más repetido de toda la playlist (C1, C2, C3). La regla de no usar rachas (D17) aparece sola en cuatro bloques (C4a, C4b, C5, C7a). La crítica con preguntas y la dirección humana (P10, P15). Los descartes como material (D25) y los principios propios (D26) tienen respaldo en el oficio (C6a, C7b).

| # | Propuesta | Qué cambia | De dónde sale |
|---|---|---|---|
| Y1 | **Volver sin culpa.** Si el usuario falta, no hay aviso de días perdidos. Al volver elige entre retomar un fragmento, hacer una versión de 5 minutos del cruce (solo la idea en una frase) o contar qué se interpuso; según la causa, cambia el paso siguiente. | Amplía D16 y D17. Suma un modo corto del cruce. | C4a, C4b, C7a (P14) |
| Y2 | **Operadores como recetas de 3 pasos** (acción, "¿qué beneficio trae?", pregunta pivote) y **operadores nuevos**: restar y reemplazar, dar vuelta la pregunta, metáfora, edición mínima ("cambiá solo un 3%"), alteración de componentes y choque de motivaciones. | Amplía D23. El catálogo completo, con paso a paso, está en las notas de C3. | C3 (045, 011, 080), C2 (012, 015), C1 (174), C4a (008) |
| Y3 | **Calibrar la distancia del cruce:** un concepto cercano al campo del brief y otro lejano, en lugar de dos igual de lejanos. Se prueba con usuarios. | Avanza el hueco de qué se cruza. | P12; C7a (099, 190) |
| Y4 | **No quedarse con la primera idea.** Después del primer fragmento, la app pide dos más ("¿cuál es la segunda respuesta correcta?") y pregunta qué direcciones no se consideraron. Recién ahí se elige. | Cambia el paso del fragmento en el flujo. | C3 (037, 048), C2 (019, 012), C1 (Greene 010) |
| Y5 | **Una pregunta de crítica por turno** y un banco de preguntas más amplio: ¿es solo raro o revela algo?; ¿esto está porque sirve al brief o porque queda lindo?; ¿podría responder a cualquier otro brief?; ¿sigue en pie si sacás uno de los dos conceptos?; ¿qué es tuyo y qué es prestado?; ¿se entiende en cinco segundos?; ¿cuál es el movimiento obvio y qué lo llevaría más lejos? | Amplía D24. Las dos preguntas fijas siguen; las otras rotan. | C6a, C2, C5, C6b, C7a, C7b, C1 |
| Y6 | **Primero el instinto, después la crítica.** Antes de ver las preguntas, el usuario marca cómo se siente con su idea y por qué ("¿por qué te gusta esta?"). Después de la crítica anota si cambió de opinión. No es puntaje. | Agrega un paso corto antes de la crítica (etapa 5). | C1 (Rubin 028, 069), C5 (057, 111), C6a (142) |
| Y7 | **Captura que entrena el gusto.** Una sola bandeja con pocas categorías amplias. Al capturar, una línea opcional: qué te gustó, qué no, qué sentiste. La app detecta repeticiones y las devuelve como pregunta ("esto apareció 4 veces, ¿qué te llama?"), y muestra cómo cambió el gusto con los meses. | Amplía D19. Alimenta los cruces y los principios propios. | C5 (076), C4b (165), C6a, C6b, C7b (112), C1 (Leonardo 114) |
| Y8 | **Incubación activa opcional:** después del cruce, un rato sin pantalla (caminar, 10 a 20 minutos) y el fragmento dictado por voz al volver. | Complementa la incubación de un día. | C2 (015, 043), C4a (007, 017), C4b (056, 116) |
| Y9 | **Más pasos para "Desarrollar":** presentar la idea con cinco preguntas de historia (situación, deseo, conflicto, cambio, resultado); "¿a quién le preguntarías qué?"; "¿en qué momento puede decepcionar?"; y versiones opuestas que cambien una sola cosa. | Amplía D10. El usuario escribe; la IA pregunta. | C7a (191, 184, 104), C1 (114), C6b (113) |
| Y10 | **"Estoy trabado" con consignas concretas:** preguntar qué frena exactamente, bajar la vara a 15 minutos, imponer un límite (un color, una versión mala primero) o una de las diez consignas de 027 aplicada al brief. | Define qué hace el botón (D21). | C4a (027), C2 (019), C5 (128), C7a (072) |
| Y11 | **Conocer al usuario de a poco, no el primer día:** sus recuerdos tempranos de gusto, una obra o persona que admira y por qué, cómo trabaja mejor (calma o presión, mañana o noche) y para qué crea. Se pregunta en los días siguientes, no en el primer uso. | Suma preguntas a la repregunta de intereses, repartidas en el tiempo. | C1 (Abloh 149, 174), C4a (017), C4b (067) |
| Y12 | **No prometer ciencia que no hay.** Cuando la app explique por qué propone algo, dice si viene de un estudio o de la práctica de alguien, y no usa cifras dudosas. | Regla para los textos de la app. | C2, C3, C4a (varias afirmaciones marcadas como dudosas) |
| Y13 | **Identidad visual con punto de vista:** el fucsia marca lo que es del usuario y lo de la IA queda en gris; un gesto artístico estable para no caer en una estética genérica; una voz definida (cinco palabras que la app nunca diría); sin vibraciones ni sonidos de festejo. | Va a la sección de identidad visual, cuando se elija el logo. | C5 (106, 125, 057, 058) |

**Dos propuestas que chocan con decisiones tuyas** (las dejo como preguntas abiertas, no las sumé a la tabla):
- C6b propone que en Pro la IA pueda mostrar un ejemplo descartable de cómo se vería la idea. Contradice "la IA solo provoca".
- C4b propone que el primer día tenga un solo cruce, con los otros dos opcionales, para no abrumar. Decidiste 3.

**Lo que no se toma:** consejos de crecer en redes, urgencia fabricada para vender y recetas de portfolio (C7a, C7b). Las afirmaciones de neurociencia sin fuente (dopamina, cifras de George Land, "28 % más feliz").

## Desde el video sobre estética (2026-12-31)

Un video sobre por qué algunas cosas se ven bien: las formas y las señales que el cerebro decodifica rápido, la familiaridad y el lujo como resta. Es opinión de oficio con ejemplos de marcas, no evidencia; se usa como criterio visual. Pedido el 2026-12-31 y pasado a `design/system/README.md`.

**Lo que confirma.** La identidad con un gesto artístico estable y sin festejos (D34). El rosa único sobre negro y las pantallas con un solo protagonista (paso 95h de `plan-ejecucion.md`).

| # | Idea del video | Qué implica para la app | Dónde queda |
|---|---|---|---|
| V1 | Lo curvo se siente natural y amable; lo anguloso, preciso y agresivo (un auto redondeado frente a uno de cuñas, un logo circular frente a uno de puntas) | El cuervo y sus piezas siguen siendo formas blandas; nada filoso en la interfaz. Las esquinas casi rectas de los botones (95l) quedan en duda | Regla "Curvas que invitan" |
| V2 | El diseño funciona cuando usa señales que se leen al instante | Pocas piezas, siempre con el mismo significado: la ramita es el hallazgo, la pluma es escribir, el ojo rosa es que hay gancho | Reglas "Señales estables" y "Todo con intención" |
| V3 | Cómo nos sentimos con algo cambia cómo lo vemos; las marcas de lujo cambian despacio y conservan lo conocido | Dejar de rotar lo visual: el cuervo, la ramita, la pluma y el ojo rosa evolucionan de a poco y solo por un problema visto | Regla "Señales estables" |
| V4 | El lujo no grita: espacio vacío, menos distracciones, lo esencial al frente; el orden se percibe premium. A veces lo mejor es no sumar nada | Una sola tarjeta secundaria por visita en Hoy (P4 de la auditoría); cada elemento tiene que justificar su lugar | Reglas "Espacio vacío" y "Todo con intención" |

**Lo que no se toma:** las comparaciones de precio y estatus. Lumbre no se vende como lujo; toma la calma y la resta, no la exclusividad.

## Desde el video sobre el lujo silencioso (2026-12-31)

Un video sobre cómo las marcas de lujo que no usan el logo (Loro Piana, The Row, Brunello Cucinelli, Bottega Veneta) justifican el precio armando un mundo con la imagen. Propone cuatro pilares: escenario, proceso, curaduría y *upsell to downsell* (piezas halo que hacen valer la entrada). Es opinión de oficio, analizando las marcas desde afuera; el autor critica a Loro Piana aunque la toma como el ejemplo central. Trae un segmento auspiciado por HubSpot con un dato de SurveyMonkey: 75 % de los líderes de marketing cree que la IA es más importante que nunca y solo 19 % de los consumidores está entusiasmado con ella. Es un dato del auspiciante, no evidencia. Lo que sigue son propuestas, no decisiones.

**Lo que confirma.** La marca-universo del cuervo (el mundo vale más que el logo) y la voz breve y callada. La IA que provoca y no piensa por vos.

| # | Idea del video | Qué implica para la app (propuesta) | Dónde quedaría |
|---|---|---|---|
| L1 | Escenario: Cucinelli y Bottega muestran a una persona en lugares que ya son escultóricos, y el mensaje es "vos sos esa persona". El escenario que elige una marca ya dice a quién le habla | En marketing y capturas de las tiendas, mostrar a la persona en los lugares donde aparecen los hallazgos (leyendo, caminando, en un museo, en la calle) y el bosque del cuervo como mundo de la marca. Nunca el producto solo | Marketing y capturas de las tiendas |
| L2 | Proceso: las casas con historia muestran el oficio (lana, taller, armado) como prueba de tiempo y cuidado. Quien no puede mostrarlo de forma creíble tiene que revisar su precio | Un pliegue "Cómo se talló" en el gancho: qué principio tomó de cada hallazgo y qué tan lejos estaban. Además, una pieza web o editorial sobre el oficio. También responde a la desconfianza en la IA: el gancho sale de lo que guardaste, la IA no piensa por vos | Pantalla del gancho (detrás de flag) y sitio web |
| L3 | Curaduría y misterio: The Row, sin un gran proceso para mostrar, cura arte y cultura, hace playlists mensuales y deja ver solo una parte de su mundo | Un set mensual "Lo que juntó el cuervo": 6 hallazgos curados de arte, ciencia y cultura, en la app y en redes, con la voz breve del cuervo | App y redes |
| L4 | Del halo a la entrada: las piezas espectaculares de pasarela no son lo que se vende; hacen que valga la pena comprar la entrada | Piezas únicas y ambiciosas de muestra (un gancho impreso en gran formato, un "Tu año en ganchos" anual) que hagan valer la entrada: el gancho diario gratis y Pro | Marketing y una pieza anual |

**Lo que no se toma:** el precio alto como señal y la exclusividad. Tampoco el misterio de fundadores famosos: el aura de Lumbre es la del cuervo, no la de una persona.

## Desde la entrevista a Levi Knox sobre los ángulos de Ultra (2026-12-31)

Una entrevista del podcast Sweat Equity a Levi Knox, a cargo del marketing de Ultra (bolsitas sin nicotina que, según él, llegaron a 100 millones de dólares de facturación anualizada en menos de un año). Antes pasó por la agencia Tube Science, donde escaló Freshly, y por Laundry Sauce. Su tesis: un anuncio no es el mensaje que la marca quiere que se entienda, sino lo que la gente quiere que el producto haga por ella, reconstruido desde las palabras de clientes reales. De ahí salen la fórmula *core three* (lo que usás hoy, una situación concreta y por qué el producto lo reemplaza mejor ahí), los ángulos que se multiplican en avatares y formatos, los creadores como estrategas creativos y un embudo por ángulo. Es práctica de marketing de performance con cifras autodeclaradas; los segmentos auspiciados (Social Snowball, Tribe) no se toman. Lo que sigue son propuestas, no decisiones.

**Lo que confirma.** Que el gancho diario es material nuevo todos los días: Meta castiga las imágenes repetidas, y cada gancho es una imagen distinta.

| # | Idea de la entrevista | Qué implica para la app (propuesta) | Dónde quedaría |
|---|---|---|---|
| K1 | El mensaje sale de los clientes: si uno dice que el producto lo ayudó con algo, se amplifica por él (en Laundry Sauce, "ahora me gusta lavar la ropa" pasó a ser la misión) | Minar las palabras de los propios usuarios ("¿Qué pasó?", "¡Picó!", lo que escriben al guardar y en la encuesta de la beta) para encontrar ángulos, sin leer el contenido de las notas: solo lo que el usuario comparte o responde | Encuesta de la beta, reseñas de las tiendas y marketing |
| K2 | *Core three*: lo que usás hoy + una situación + por qué el producto es mejor ahí, repetido en unas seis situaciones | Una serie de anuncios con Lumbre como reemplazo de cuatro cosas, cada una en una situación concreta: el cementerio de notas del celular, la página en blanco, el scroll buscando inspiración y las ideas genéricas de un chatbot | Marketing (anuncios y capturas) |
| K3 | Meta castiga el material reutilizado; el truco es conseguir más imágenes nuevas por la misma plata o menos | Cada gancho es una imagen nueva: la app produce material creativo fresco sin fin para redes y anuncios, con el permiso del usuario cuando sea su gancho | Marketing y redes |
| K4 | Los ángulos se vuelven embudos: una landing por ángulo que hace leer el caso de uso antes de comprar | Una landing por ángulo en el sitio web, que cuenta la situación antes de los botones de las tiendas | Sitio web |
| K5 | El seguimiento poscompra cierra el círculo con el motivo original ("¿qué tal te fue en el gimnasio?") y suma otros usos para no perder retención | La primera semana de Pro vuelve sobre el motivo que la vendió (el disparador del paywall) y después muestra los otros usos | Primera semana de Pro (detrás de flag) |
| K6 | Empezar por lo orgánico: comentarios, interacción y veces que se comparte dicen qué funcionaría pagado | Probar ángulos en publicaciones orgánicas del cuervo antes de pautar | Redes |

**Lo que no se toma:** los anuncios con formato de falso podcast y los creadores con guardapolvo de laboratorio, que simulan una autoridad que no existe. Tampoco cuentas descartables (*burner accounts*) que se hagan pasar por usuarios reales, ni nada que presente un anuncio como otra cosa.

## Desde el video sobre la fórmula de anuncios premium (2026-12-31)

Un video de Omar, fundador de la agencia de crecimiento Orrow Labs, sobre cómo atraer compradores con plata. Dice que el comprador premium tiene radar para el engaño y la desesperación y, con opciones infinitas, elige la marca que menos lo necesita. Propone tres pilares: geometría espacial (las marcas baratas le tienen miedo al vacío; lo premium luce el espacio en blanco, la tipografía editorial y una paleta contenida), señales de entorno (el mismo producto vale más sobre madera sin tratar con luz de mañana que sobre cuarzo barato con luz de oficina) y restricción de conducta (sin descuentos fuertes ni urgencia agresiva). Analiza anuncios de Momentous y Hills. Es opinión de oficio y cierra con una venta de sus servicios. Lo que sigue son propuestas, no decisiones.

**Lo que confirma.** Las reglas de Lumbre ya coinciden: espacio negativo, paleta contenida con un solo color (el rosa sobre negro) y Fraunces como tipografía editorial.

| # | Idea del video | Qué implica para la app (propuesta) | Dónde quedaría |
|---|---|---|---|
| F1 | Restricción de conducta: los descuentos fuertes y la urgencia dicen que la marca necesita la plata más de lo que el cliente necesita el producto | Nada de descuentos ni cuentas regresivas de urgencia en el paywall | Paywall |
| F2 | Las marcas premium pueden esperar al cliente correcto | La app no persigue a la gente: sin avisos insistentes ni recordatorios de "te lo estás perdiendo". Coincide con "volver sin culpa" | Notificaciones y estados de regreso |
| F3 | Señales de entorno: materiales orgánicos y luz natural, no sintéticos | Fotografía con luz natural y materiales reales en marketing, capturas y web | Dirección de arte (lista de fotos) |

**Lo que no se toma:** los descuentos fuertes y la urgencia, ni siquiera en lanzamientos. Tampoco el precio alto como señal: Lumbre toma la calma, no la exclusividad.

## Desde el video sobre exclusividad, identidad e historia (2026-12-31)

Un video sobre por qué algunas marcas se sienten premium, probablemente de Omar, de Orrow Labs: el autor dice haber escalado más de 50 tiendas de e-commerce en 5 años y cuenta como cliente a Slate Swim, una marca de trajes de baño premium, pero no se presenta por nombre. Sostiene que marcas de industrias muy distintas (Nike, Ralph Lauren, Lululemon, autos alemanes, ropa italiana, café de alta gama) cobran más por tres principios: exclusividad (una narrativa que eleva el producto por encima de su función, no escasez; Packard frente a Ford y Chevrolet, y el "It's toasted" de Lucky Strike, contado con una escena de ficción de Mad Men basada en un eslogan real de 1917), identificación (el producto como espejo de quién cree ser el cliente; Chanel N.° 5) y storytelling (una historia atada a quien el cliente aspira a ser; Nespresso con George Clooney). En redes pone de ejemplo el club Sweatlife de Lululemon y los drops de Represent, y propone un proceso: mapa psicológico por segmento, una pauta que no sale del vector de marketing de la marca y métricas de historia además del ROAS. Es opinión de oficio y cierra con una venta de sus servicios. Lo que sigue son propuestas, no decisiones.

**Lo que confirma.** Que la pieza mensual "Lo que juntó el cuervo" (L3) ya tiene forma de drop, y que el oficio visible de "Cómo se talló" (L2) es la misma jugada que Packard: mostrar cómo está hecho.

| # | Idea del video | Qué implica para la app (propuesta) | Dónde quedaría |
|---|---|---|---|
| E1 | Exclusividad por ángulo: encontrar en qué es mejor el producto desde un lugar que nadie usó (el "toasted") | El "toasted" de Lumbre: las ideas salen de lo que guardaste, no de internet ni de un chatbot. Como ángulo central del marketing | Marketing y sitio web |
| E2 | Identificación: la marca vende un reflejo de quién cree ser el cliente y el producto es el puente | Pintar la identidad aspiracional de alguien que nota cosas y conecta lo lejano, como el cuervo que fabrica sus herramientas, en vez de listar funciones | Marketing, capturas y onboarding |
| E3 | Exclusividad como club, no como descuento (Sweatlife de Lululemon) | Una experiencia o club para los primeros usuarios (acceso temprano, conversación con el equipo), sin cupos falsos | Beta y lanzamiento |
| E4 | Drops: lanzamientos con ritmo propio (Represent) | "Lo que juntó el cuervo" se comunica como un drop mensual, con fecha y voz propia, sin faltante fabricado | App y redes |
| E5 | Minidocumentales de 15 a 30 segundos con gente real, y storytelling del fundador | Minidocumentales de usuarios reales contando un gancho que les sirvió, con su permiso, y construcción en público contada por el fundador | Redes |
| E6 | La pauta no sale del vector de la marca: un espectro de variación definido, con no a lo que no es de la marca | Escribir el vector y el espectro de variación de los anuncios antes de pautar, junto a los ángulos de K2 | Marketing (anuncios) |
| E7 | Optimizar por métricas de historia y valor de marca, no solo por ROAS | Medir tasa de gancho, retención del video y cohortes de retención de la app, además de instalaciones y conversiones a Pro | Analítica (PostHog) y anuncios |

**Lo que no se toma:** la escasez fingida (cupos, stock o "últimos lugares" inventados), aunque el video ponga los drops como ejemplo: se toma el ritmo, no el faltante. Tampoco depender de una celebridad como Clooney: la encarnación de la historia es el cuervo y la gente que usa la app. Ni los descuentos en ráfaga, que el propio video muestra cómo manchan una marca.

## Desde el video sobre la psicología del lujo (2026-12-31)

Un video sobre por qué se compra lujo, probablemente del mismo canal que el del lujo silencioso (abre igual y pone a las marcas de precio medio-alto frente al lujo). Distingue dos motivos (los que quieren que su capital valga la pena y los que quieren sentir algo con un extra) y cuatro factores: pertenencia, lo hecho a medida ("me lo merezco"), el disfrute de un oficio y la señal de ser mejor. Con el caviar explica el consumo conspicuo de Veblen (1899) y cómo hoy la muestra es conocer los códigos: el lujo nuevo es exclusividad accesible con niveles de entendido, como el champán que Moët volvió estilo de vida. Suma el tiempo como ingrediente (esturiones de 20 años, listas de espera de Hermès), la estética vivida frente al control del sillón blanco (Merci, Toast, Flamingo Estate), la fantasía de abundancia y la curaduría como negocio. Los datos de ventas de Moncler y Cucinelli vienen del auspiciante (Particle). Es opinión de oficio. Lo que sigue son propuestas, no decisiones.

**Lo que confirma.** Que lo vistoso vende el núcleo (L4): según el auspiciante, lo más vendido de Cucinelli es una zapatilla de entrada. Y que el gancho es a medida por construcción: sale de la Colección de cada uno.

| # | Idea del video | Qué implica para la app (propuesta) | Dónde quedaría |
|---|---|---|---|
| U1 | Lo hecho a medida: "me lo merezco", algo hecho para mí y frente a mí | Decir que el gancho se hace con tu Colección, para vos, y mostrarlo en el reveal (los dos hallazgos son tuyos) | Reveal y marketing |
| U2 | Niveles de entendido: el conocimiento es lo que te hace pertenecer, y la marca te educa por niveles | El oficio de las ideas se aprende de a poco, como los cuervos juveniles, que pasan el primer año junto a los padres y tardan más de un año en hacer herramientas como un adulto (Holzhaider, Hunt y Gray 2010; sin decir que los padres "enseñan", que no está demostrado) | Contenido editorial y primera semana |
| U3 | El tiempo como ingrediente: se vende paciencia en un mundo impaciente | Hallazgos que maduran en la Colección e ideas que incuban; el valor de lo guardado crece con el tiempo | Copy de la Colección y marketing |
| U4 | Estética vivida frente al control estéril | En las piezas de escenario, una mesa de trabajo con libros y hallazgos en uso, no un set impecable | Dirección de arte (lista de fotos) |
| U5 | La curaduría pasa por creadores | Curadores invitados para "Lo que juntó el cuervo", con la voz del cuervo presentándolos | App y redes |

**Lo que no se toma:** el arbitraje entre apariencia y procedencia (macetas de aspecto europeo hechas en Indonesia), que puede engañar sobre el origen. Tampoco la señal de "soy mejor" ni el consumo conspicuo: el lujo de Lumbre es el entendimiento, no el derroche. Los datos del auspiciante no se citan como evidencia.

## Desde el video sobre el ADN visual y los squads (2026-12-31)

Un video sobre las marcas de Justin y Hailey Bieber, probablemente del mismo canal que el del lujo silencioso. Su lectura: una carrera en las artes da marcas personales, y de ahí salen marcas de consumo (Skylrk, ropa y accesorios; Rhode, belleza) cuya dirección de arte extiende la identidad del fundador, con colaboraciones cruzadas entre todas. Skylrk arma un ADN visual (color y tratamiento de foto con grano, ruido y desenfoque) planeado como hilo conductor entre drops; Rhode repite un manual masivo: minimalismo sensorial, comida como gancho, musas en el momento justo, escala y proporción. Sin fama, la atención arriba del embudo sale del styling con creadores, el UGC pautado o el contenido explicativo sobre el oficio. Y el contenido de hoy suma valor, entretenimiento y trama: el squad, la marca pensada como una serie con personajes, sets recurrentes y eventos. Es opinión de oficio, analizando las marcas desde afuera; el segmento auspiciado (Particle) no se toma. Lo que sigue son propuestas, no decisiones.

**Lo que confirma.** El universo del cuervo ya es un ADN visual (gris, negro y un solo rosa; ramita y pluma), y "Lo que juntó el cuervo" ya es un drop con ritmo mensual. El análisis de Rhode coincide con 147 de la playlist.

| # | Idea del video | Qué implica para la app (propuesta) | Dónde quedaría |
|---|---|---|---|
| G1 | ADN visual como hilo conductor entre drops, planeado a un año | Un tratamiento fijo (el cuervo tallando, ramita y pluma, gris y un solo rosa, grano y luz constantes) para todos los drops mensuales y los anuncios del año | Dirección de arte y redes |
| G2 | El producto es el héroe; la gente aparece poco | El gancho como protagonista de los anuncios y de las capturas | Marketing y capturas |
| G3 | Atención arriba del embudo sin fama: contenido explicativo sobre el oficio | Piezas explicativas sacadas del apunte de creatividad (de dónde salen las ideas, idea stacking, el cuervo real con sus fuentes) y construcción en público del fundador | Redes y sitio web |
| G4 | El ABC de la dirección de arte: sensorialidad, proporción y escala, surrealismo y casting | En los anuncios, texturas que se sienten (plumas, madera), ramitas o ganchos sobredimensionados y un toque de surrealismo | Anuncios (dirección de arte) |
| G5 | La marca como serie: elenco, sets recurrentes y eventos | Personajes (el fundador, creadores amigos, el cuervo), sets que vuelven y eventos propios: el drop mensual, Primera bandada y Tu año en ganchos | Plan de contenido |
| G6 | El squad: hacer contenido con amigos; los productos en colaboración unen universos | "Hacé gancho con alguien" como mecánica de squad. Pendiente de decisión del usuario | A decidir |

**Lo que no se toma:** depender de la fama de una persona para la atención, ni el contenido de reality con la vida privada (quién sale con quién): la trama de Lumbre la ponen el cuervo, el oficio y la gente que la usa, con su permiso. Tampoco las musas del momento elegidas por moda.

## Huecos pendientes

**De producto:**

1. **Catálogo de tipos de campo y plantillas.** *Resuelto en parte:* el núcleo común de la plantilla está definido (D9). Falta qué tipos de campo detecta la app y qué campos agrega cada uno.
2. **Costo por generación.** Depende del modelo de IA elegido. Sin esto no se pueden fijar las cuotas ni los precios.
3. **Precios** de Pro y Equipos.
4. **Moderación de la galería.** Qué se puede publicar, cómo se reportan ideas y de quién es una idea publicada.
5. **Riesgo de "cualquier campo".** Sin un nicho de entrada, es más difícil comunicar la app y conseguir los primeros usuarios. Puede convenir lanzar para todos pero comunicar a un grupo.
6. **Qué se cruza exactamente.** *Avance:* D23 define cómo se combinan (operadores) y D28 propone la distancia (uno cercano al brief y uno lejano, a probar); sigue abierto qué conceptos entran. No está definido si se cruzan los intereses entre sí, un interés con un concepto externo, o subconceptos. El ejemplo del primer uso sugiere que los subconceptos de la repregunta son los que funcionan.
7. **Primera provocación débil.** *Mitigado:* la primera sesión da 3 cruces gratis. Si ninguno de los 3 dispara nada, falta definir qué hace la app (por ejemplo, repreguntar los intereses o acercar los cruces).
8. **Catálogo de desarrollos.** *Resuelto en buena parte:* el recorrido y los objetivos están en D10. Falta ajustar qué entrega cada objetivo según el tipo de campo.
9. **Reglas del chat.** Qué responde, qué no, y qué hace si el usuario insiste en que la IA le dé la idea. También el límite de uso en Pro, porque el chat es lo más caro de mantener.
10. **Confiabilidad del criterio.** Los LLM tienden a calificar con sesgos (por ejemplo, premiar lo que suena sofisticado). Hay que probar que la recomendación de la elección coincide con lo que valoran personas reales. *Mitigado:* sin puntajes (D14) y con los principios del propio usuario (D26), pero sigue haciendo falta probarlo.

11. **Plataforma.** *Resuelto en parte:* apps nativas en Swift (iOS) y Kotlin (Android), web solo para links y galería (ver "Plataforma y stack"). Falta definir con qué app se arranca y elegir el modelo de IA.
12. **De dónde sale el cruce global.** Un cruce igual para todos no puede usar intereses personales. Hay que definir qué conceptos usa y cómo se vuelve relevante para cada usuario.

**De material (sumar a la lista de lecturas):**

13. **Cómo relevar intereses.** Es la entrada de todo el sistema. Candidato: Paul Silvia, *Exploring the Psychology of Interest* (2006), más material sobre técnicas de entrevista.
14. **Preguntas socráticas y coaching creativo.** Con la IA como directora creativa, la calidad de sus preguntas es el producto. *Avance:* la playlist dio las preguntas con que juzga un director creativo (X1, X3, X8) y el banco del oficio de D24. Falta cómo formularlas para que provoquen sin dar la respuesta.
15. **Cómo se escribe un creative brief.** *Cubierto en buena parte por la playlist* (B1: brief operativo, conceptual y treatment deck). Falta el brief de cliente a agencia, que ninguna fuente mostró.
16. **Chequeo de novedad.** Cómo decidir si una idea ya existe.
17. **Creatividad en grupo**, para el plan Equipos.
18. **Hábitos y retención.** Nir Eyal, *Hooked* (2014), y B. J. Fogg, *Tiny Habits* (2019).

## Preguntas abiertas

- **¿En Pro, la IA puede mostrar un ejemplo descartable?** C6b propone que muestre cómo se vería la idea, marcado como ejemplo. Choca con que la IA nunca produce contenido de la idea.
- **¿El primer día van 3 cruces o 1?** C4b sugiere uno, con los otros dos opcionales, para no abrumar. Se puede probar con dos grupos de usuarios.
- **¿Qué tan visible es el puente?** D2 propone mostrar preguntas y dejar el puente completo como pista. Confirmar con pruebas de usuario.
- **¿Se confirman D15 y D16?** Sobre qué va el cruce del día y qué pasa con los días sin abrir quedaron con valores provisorios. D17 (sin rachas) quedó confirmada con Y1.
- **¿Cómo es un cruce libre?** Sin problema concreto, el cruce no tiene contra qué aplicarse. Hay que definir qué le pregunta la app al usuario en ese caso.
- **Pendiente:** leer el libro original de Young para confirmar P1–P5 y sumar lo que la reseña omite.
