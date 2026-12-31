Lumbre es una app de creatividad por recombinación: absorbés ideas, la IA las conceptualiza en hallazgos (ideas atómicas) y todos los días junta dos de ellos para que hagan gancho. La app se llama Lumbre; lo que genera cada día es un gancho. El sistema existe para que ese nudo sea lo único que brilla. Todo lo demás es noche tranquila.

## Principios

- **Un solo rosa por pantalla.** `spark` (#FF3EA5) es el único color de la marca y aparece apoyado en negro: el ojo del cuervo, el punto del botón que hace gancho, el nudo de la horquilla. Si el rosa compite consigo mismo, algo sobra.
- **Gris primero.** El tema gris (`light`) es el default y el de marca. El grafito (`dark`) es la misma interfaz invertida: tinta hueso sobre fondo grafito.
- **Nativo antes que idéntico.** iOS y Android comparten tokens, copy, ilustraciones y la tarjeta del gancho. La navegación, los controles del sistema, la tipografía de texto, los gestos y los sheets son los de cada plataforma.
- **El hallazgo es el átomo.** La unidad visual es la fila del hallazgo (componente ConceptCard: título, tesis, dominio, fuente). Todo lo que el usuario guarda se muestra así, nunca como texto crudo.

## Por qué se ve bien

Lo visual se entiende antes que el texto: el cerebro lee formas, orden y señales conocidas en un instante, y decide si algo le cae bien antes de leer una palabra. Cuando una pantalla "cierra" es porque usa señales que se decodifican rápido. Cuatro reglas para Lumbre (salen de un video sobre por qué las cosas se ven bien; ver `docs/diseno-app.md`, "Fuentes procesadas"):

- **Curvas que invitan.** Las formas redondeadas se sienten naturales y amables; las angulosas, precisas pero agresivas. El cuervo, las ramitas y la pluma son formas blandas y llenas, y así se quedan: nada de puntas, cortes en diagonal ni íconos filosos en la interfaz. Las esquinas casi rectas de los botones de la marca (paso 95l) van contra esta regla; quedan como están hasta que se decida si se redondean.
- **Espacio vacío.** Lo que se percibe como cuidado no es lo llamativo sino lo que se sacó para que lo esencial se note. Cada pantalla tiene un protagonista (en Hoy, el gancho) y como mucho una tarjeta secundaria por visita (auditoría, P4). Antes de sumar algo, probar si sacar otra cosa resuelve lo mismo.
- **Señales estables.** Cómo nos sentimos con algo cambia cómo lo vemos, y la confianza se arma repitiendo las mismas señales. Las de Lumbre son el cuervo, la ramita, la pluma y el ojo rosa: no cambian de forma ni de significado, y si evolucionan es de a poco. Se frena la rotación de lo visual: nada se redibuja sin un problema visto (un test con personas, una métrica, una queja que se repite).
- **Todo con intención.** El orden y la coherencia se leen como calidad: las mismas distancias, los mismos componentes, el hallazgo dibujado de una sola manera (auditoría, E1). Cada elemento tiene que poder decir para qué está; si no puede, se va. A veces lo mejor que se le puede sumar a una pantalla es nada.

## Voz y contenido

- Rioplatense neutro con voseo: "Elegí tu perfil", "Guardá esta idea", "Te queda 1 gancho hoy". En otros idiomas, tono equivalente: directo y cálido.
- Sentence case siempre en el copy: los textos se escriben en minúscula con mayúscula inicial, nunca en MAYÚSCULAS. Las etiquetas chicas sí se **ven** en versalitas espaciadas: el texto de los botones de la marca (`LumbreButtonStyle`), encabezados chicos como "Planificando" o "Para La revista del barrio", la categoría de un hallazgo (`LumbreChip` plano) y el dato a la derecha de una fila (`QuietRow`). Se aplican con el estilo (en iOS, `.textCase(.uppercase)` más `.tracking`), no escribiendo el texto en mayúsculas, para que la traducción y VoiceOver lean la palabra normal. `LumbreChip` y `QuietRow` todavía usan `.uppercased()` y hay que pasarlos a `.textCase` (auditoría, E24). Títulos, texto corrido, avisos y campos nunca van en versalitas.
- Los botones dicen exactamente qué pasa y mantienen el nombre en todo el flujo: "Guardar hallazgo" → toast "Hallazgo guardado".
- El gancho se escribe como un cruce de mundos: "Podcast × ruinas", "Ciclones × aspiradoras". Usá el signo × entre los dos hallazgos, con espacios.
- Vacíos y errores dan dirección, no disculpas: "Todavía no hay hallazgos. Guardá una frase, un link o una nota de voz para tener material que conectar."
- Sin emoji decorativos en UI. Los perfiles se identifican con íconos del sistema (SF Symbols / Material Symbols), no con emoji.
- Volver sin culpa (desde el 2026-12-30): ningún texto, push ni widget cuenta días sin abrir, rachas cortadas ni ganchos "perdidos". Al volver se ofrece lo que hay ("Ganchos sin abrir"), nunca lo que faltó.
- No prometer ciencia que no hay (desde el 2026-12-30): si un texto explica por qué Lumbre propone algo, dice de dónde sale (un estudio, la práctica de alguien o una apuesta nuestra). Nada de "está comprobado", cifras sin fuente, dopamina ni hemisferios del cerebro.
- La palabra "IA" se usa poco: el usuario "conceptualiza" un hallazgo y "hace gancho".
- Vocabulario (desde el 2026-12-30, `plan.md` §3): **hallazgo** (la idea guardada, masculino: "el hallazgo", "Hallazgo guardado"; en inglés *discovery*), **Colección** (todos sus hallazgos; antes Red; "tu colección" en el texto corrido; *Collection*), **Proyectos** (antes Circuitos; *Projects*), **gancho** (antes chispa; la idea que sale cuando dos hallazgos de mundos distintos se juntan, masculino: "el gancho", "Gancho hecho"; *hook*). El verbo es **hacer gancho** ("Hacé gancho", "Hiciste gancho"; *Make the hook*, nunca *hook up*): la herramienta del cuervo y, en el Río de la Plata, presentar a dos que no se conocían. Dos hallazgos "se conectan" o "hacen gancho"; no se usan "neurona", "red", "circuito", "axón", "dendrita" ni vocabulario médico en la interfaz. "Red" queda solo para la conexión a internet.

## Color

Paleta "Gris neurona" (el nombre quedó de la identidad anterior): casi monocroma, con un solo color. Sale del logo: un cuervo negro sobre gris con el ojo rosa.

- **Marca:** `gray` #E3E3DF (fondo), `neuron` #0E0E10 (el cuervo, las ramitas y la tinta), `spark` #FF3EA5 (el único color). Para el modo oscuro, `graphite` #2A2A2C de fondo y `bone` #EDEDE8 de tinta.
- **El rosa va siempre apoyado en negro** (o en el cuervo): el ojo, el punto del botón principal, el nudo de la horquilla. Sobre gris solo llega a 2,5:1 y se pierde; sobre negro, 6:1. La única excepción es el punto del wordmark.
- Fondo: `bg`. Superficies apenas elevadas (sheets, barras): `surface`. Inputs, búsqueda y el fondo de ramitas: `surface-alt`.
- Texto: `ink` para todo lo principal, `ink-muted` para metadatos (≥4.4:1 en todas las superficies).
- Acción principal: relleno `accent` (negro en gris, hueso en grafito) con `on-accent`. "Hacé gancho" lleva el ganchito tallado del color del texto: el rosa de Hoy es el ojo del cuervo. La única excepción es el botón negro de guardar del reveal, que lleva el gancho en rosa al lado del nudo (paso 95q). Una acción principal por pantalla.
- Secundaria: relleno `surface-alt`, sin contorno. Terciaria (`ghost`): `ink-muted` sin fondo, con un filete corto debajo en lugar del subrayado. Ni botones, ni tarjetas, ni campos llevan contorno: se distinguen por el tono de la superficie (el campo activo muestra el anillo de foco). Nada de texto rosa sobre gris; `accent-text` queda solo para casos puntuales.
- Selección: el elegido va en `accent` (negro) con `on-accent`; `accent-soft` es un gris para fondos de selección suaves.
- Pro: `pro` es negro con la palabra Pro. Información: `info-text` (gris oscuro) y links subrayados. Ya no hay violeta ni azul.
- Estados `success`, `warning`, `danger`: siempre con ícono y palabra; no se distinguen solo por color.
- Bordes: `border` es decorativo (separadores, el eje de las listas, las ramitas que faltan); `border-strong` para cualquier control (≥3:1).
- Foco: anillo de 2px en `focus-ring` (negro / hueso), separado 2px del control.

## Tipografía

- Dos familias con roles fijos. `display` = Fraunces (serif variable, OFL, se empaqueta en ambas apps) para la marca: el wordmark, `spark-hero`, `counter`, `title-1`, `title-2`. `text` = la fuente del sistema (SF Pro en iOS, Roboto Flex/Roboto en Android) para todo lo demás: `headline`, `body`, `callout`, `caption`.
- El contraste es intencional: una serif cálida de fuego de hogar y una sans nativa y precisa conviven y dan algo nuevo, igual que los dos hallazgos que se conectan.
- Fraunces solo a 20pt o más. Va en los títulos: de pantalla (grande y chico, en la barra de navegación), de sección ("Anteriores", "Los dos hallazgos", "Tu gancho") y de tarjeta ("Tu semana", "Temas puente"), a 20pt (`lumbreSectionTitle()` en iOS). Nunca en botones, chips, filas de lista, tabs, campos ni texto corrido.
- Usá el archivo variable con `opsz` automático, peso 600 y el eje `SOFT` en 100 (curvas blandas). El eje `WONK` en 1 queda reservado al wordmark y al título del gancho.
- Números en Fraunces siempre con `lining-nums tabular-nums`.
- La fuente del sistema garantiza Dynamic Type y la escala de fuente de Android sin trabajo extra. Los estilos display también escalan: en iOS con `relativeTo:` y en Android en `sp`.
- Máximo un `spark-hero` por pantalla.

## Espaciado, forma y elevación

- Grilla de 4pt: `space-1` a `space-10`. Margen lateral de pantalla `space-4` (iOS usa los márgenes de layout del sistema cuando existen).
- Radios con jerarquía: `radius-sm` inputs, `radius-md` tarjetas, `radius-lg` sheets y el panel del gancho, `radius-full` pills. Los botones de la marca (paso 95l, flag `brand_buttons`) tienen esquinas casi rectas, de 3 pt (`LumbreButtonStyle.brandRadius`), como una herramienta tallada; ese radio todavía no es un token y `tokens.json` sigue diciendo `radius-md` para botones. Ver "Por qué se ve bien" sobre esta excepción.
- **Menos tarjetas.** El mundo del cuervo se dibuja directo sobre el fondo: el gancho del día no va en una tarjeta, el contador es una línea y las listas de hallazgos y ganchos cuelgan de un eje (una línea `border` con una ramita por fila; `axonRow` en iOS).
- En grafito la elevación se da con superficies más claras (`surface` → `surface-alt`), no con sombras. En gris, `elev-card` suave.
- `glow-spark` es exclusivo del momento del gancho y del CTA principal. Nunca en tarjetas comunes.

## Movimiento y háptica

- Un solo momento coreografiado: el reveal del gancho, contado como la horquilla. Pasa en un modal a pantalla completa: el resto de la app (incluida la barra) queda desenfocado detrás de un velo `neuron` al 22%, y el gancho es lo único visible, en un panel `surface` con `radius-lg` y `glow-spark`. Se abre sin deslizar (el panel aparece en su lugar con un fundido) y se cierra con la cruz o tocando afuera, solo una vez revelada; al cerrarlo, el gancho queda en Hoy. Las dos ramitas, una por hallazgo, aparecen a los costados (0–250ms), se deslizan hasta juntarse en un nudo en el centro (150–600ms) y a los 650ms del nudo sale el gancho, con el rosa en el nudo y `glow-spark` y un háptico `.success` (iOS) / `CONFIRM` (Android). El título sube hasta los 900ms. Detalle en `design/reveal/README.md`.
- El picoteo: el indicador de carga de la app. El cuervo baja la cabeza en bucle, un ciclo de 1,1s (componente ImpulseLoader). Va cuando carga una pantalla entera (el cuervo en el medio) y en las esperas chicas de filas y botones (sobre un botón negro, el cuervo claro). Cuando carga solo un pedazo de texto dentro de una pantalla que ya se ve (un encabezado, una lista debajo de otra cosa, un precio), va el esqueleto gris de ese texto.
- Resto de transiciones: las del sistema (push, sheet, predictive back). No inventes transiciones propias para navegación. Los fondos de la rama y de ramitas caídas nunca se animan.
- Con Reducir movimiento activado, el reveal es un fundido de 200ms sin escala ni rebote, el cuervo queda quieto y no hace ningún gesto.
- Los gestos del cuervo son cuatro, siempre con el mismo significado y nunca más de uno a la vez en pantalla: **ladeo** (algo nuevo: un aviso, un estado vacío), **picoteo** (cargando), **parpadeo** del ojo rosa (hay un gancho listo, en el contador de Hoy) y **pisar la ramita** (algo quedó guardado: el aviso de guardar un hallazgo). El ladeo es un gesto nuestro, no algo que se diga del cuervo real.

## Iconografía

- iOS: SF Symbols. Android: Material Symbols Rounded (peso 400, relleno 0; relleno 1 en el tab activo).
- Pestañas con íconos propios en el facetado de la marca (generados en `identidad/generar.py`, imagesets de plantilla en la app; ver `RootView.swift`): Hoy `tab-gancho` (el gancho tallado), Colección `tab-ramitas` (tres ramitas), Proyectos `tab-escalonada` (la herramienta escalonada de pandano: un proyecto avanza por pasos, como los escalones que el cuervo corta en la hoja; Hunt y Gray 2004), Perfil `tab-cuervo` (la cabeza del cuervo) y Capturar `tab-pluma` (la pluma sola, en su círculo aparte; `tab-pluma-circulo` en la barra del sistema). En Android, como vector drawables desde los mismos SVG. Con los flags `quiet_screens` o `crow_world` apagados vuelven íconos anteriores (`SectionIcon`, `tab-hoy`, `tab-red`, `tab-circuitos` y los símbolos del sistema); se van con la limpieza de flags (auditoría, O1 y O2).
- A la vista no van SF Symbols donde hay pieza de marca: flecha fina, cruz fina, ramita que se pasa (Compartir) y ramita con brotes (Más) reemplazan al chevron, a "Cancelar", al ícono de compartir y a los tres puntos (`BrandIcon`). Los símbolos del sistema quedan dentro de menús y acciones de deslizar.
- El nudo rosa de la horquilla representa el gancho del día y solo se usa para eso. La ramita es el ícono del hallazgo. El cuervo entero es de marca: dentro de la interfaz aparece en el contador (la cabeza), los estados vacíos, la carga y el aviso de guardado, siempre con uno de sus cuatro gestos.

## Logo

- El símbolo es un **cuervo de Nueva Caledonia** de perfil, mirando a la izquierda, negro y plano, con el ojo en `spark` (decidido el 2026-12-30, `plan.md` §3). Es el ave que talla herramientas con gancho a partir de ramitas (Hunt 1996, ver la tabla con fuentes de `design/exploraciones/universo-cuervo/`): usa un material para algo que no era, como cada gancho. El pico es de cincel, como el del cuervo real: casi recto arriba y con la mandíbula de abajo más gruesa y curvada hacia arriba (Matsui et al. 2016), para que no sea un cuervo genérico de pico curvo. La neurona anterior quedó en `logo/anteriores/lumbre-neurona-*`.
- Dos versiones. **Símbolo** (`lumbre-mark.svg`, 120×106): para wordmark, splash y web; mínimo 24px de alto. **En cuadrado** (`lumbre-mark-compacto.svg`): el mismo cuervo centrado en 100×100; para avatares, favicon y notificaciones.
- Ícono de app: el cuervo en `neuron` (negro) sobre `gray`, al 80% del lado, en cuadrado a sangre (cada sistema aplica su máscara), con el ojo en `spark`. `lumbre-app-icon-mono.svg` (ojo calado) es la base para tinted (iOS) y monochrome (Android).
- Wordmark: "Lumbre" en Fraunces 600 con SOFT 100, en `ink`, seguido de un punto `spark`. El punto es parte de la marca. Junto al wordmark el cuervo va en `ink` con el ojo calado, para que el punto sea el único rosa.
- El símbolo de marca va en ícono, splash y wordmark. Dentro de la app, el gancho (feature) se representa con la horquilla: el nudo rosa en las listas y, en el momento del gancho, la horquilla entera.
- Validar el ícono solo, sin wordmark, con personas sin contexto: que se lea como cuervo (y no como paloma o pingüino) a 29px.

## Mundo del cuervo

La identidad sale de una sola historia, "el cuervo y sus ramitas" (decidida el 2026-12-30, `plan.md` §3): el cuervo de Nueva Caledonia hace herramientas con ramitas; cada hallazgo es una ramita; cuando dos ramitas de mundos distintos se juntan en un nudo, del nudo se talla el gancho, como hace el cuervo real (Hunt y Gray 2004; Klump et al. 2015). El nombre Lumbre se mantiene: su lazo con el cuervo es la luz, el ojo rosa sobre el negro. La propuesta aprobada, con los datos del cuervo y sus fuentes, está en `design/exploraciones/universo-cuervo/`; la horquilla, el gancho, la hoja de pandano y el pico de cincel, en `design/exploraciones/universo-cuervo-2/` y en `universo-cuervo/investigacion.md`. En la app va detrás del flag `crow_world` (prendido por defecto); con el flag apagado queda de respaldo la identidad neuronal anterior.

- **La historia se ve; el vocabulario es el de la interfaz.** La interfaz dice hallazgo, Colección, Proyectos y gancho (ver Voz y contenido). Del cuervo real solo se dice lo que está en la tabla con fuente de la propuesta, y nunca lo de su lista "No decimos" (que junta cosas brillantes, que enseña a sus crías, que se reconoce en el espejo, que hace fuego, entre otras). Nada de fuego en la ilustración: las ramitas, el nudo y el gancho son del cuervo; la luz es de Lumbre. El cuervo no tiene nombre.
- **Facetado orgánico.** Todo lo gráfico se dibuja como el símbolo: ramas que nacen gruesas y se afinan, uniones blandas y un contorno hecho de tramos rectos cortos. Solo rellenos planos: sin degradés, brillos ni contornos.
- **Color por rol, sin colores nuevos.** El cuervo y las ramitas en `ink`; el suelo y las ramitas que faltan, en `border`; las ramitas partidas, en `border-strong`; los fondos, en `surface-alt`; la cabeza del contador sin gancho, en `border-strong`; el ojo del cuervo y el nudo de la horquilla en `spark` (una por pantalla, siempre sobre negro). Así la ilustración funciona igual en los dos temas.
- **La horquilla** (`ForkHook`, antes `TwigCross`, usado por `Synapse` y `SynapseReveal`): dos ramitas entran desde los costados y se juntan en un nudo, y del nudo se talla el gancho, como hace el cuervo real (Hunt y Gray 2004; Klump et al. 2015). Un hallazgo es el mango, el otro se vuelve el gancho, y el rosa queda en el nudo, sobre negro. Es la ilustración del momento del gancho: va entre los dos hallazgos de la SparkCard, en el reveal, en la tarjeta para compartir y en el widget. Sin el rosa y con las ramitas separadas, es el estado de espera hasta el próximo gancho.
- **La ramita** (`Twig`, que dibuja `MiniNeuron`): el ícono del hallazgo en las listas, el planificador y el widget. Un nodo activo (un gancho pendiente, la sala actual del planificador) es la cabeza del cuervo con el ojo rosa.
- **La cabeza del cuervo** (`CrowCounter`): el contador de Hoy y del widget. Ojo rosa que parpadea una vez si hay gancho para hacer; gris y con el ojo cerrado si no. A la derecha, tres ramitas que se llenan con los hallazgos guardados hacia el gancho extra.
- **Fondos** (`NeuralNetworkBackground`): la rama en el splash, el onboarding y la tarjeta para compartir (`.tall`); ramitas caídas, muy quietas, en una franja arriba de los encabezados que se desvanece hacia el contenido (`.quiet`; iOS: `.neuralBackground()` en lugar de `.background(Palette.bg)`). Nunca animados y nunca detrás de listas o texto corrido.
- **La hoja de pandano**: el historial (Anteriores) es una hoja de pandano con un hueco por cada gancho hecho, como los negativos que deja el cuervo en la hoja al cortar sus herramientas, que duran años (Hunt 2000).
- **Estados vacíos** (`NeuralIllustration`): escenas del cuervo. Colección vacía, el cuervo solo en el suelo (ladea la cabeza); antes del gancho, el cuervo dormido con dos ramitas lejos; sin proyectos, el cuervo con tres ramitas sueltas; sin conexión, ramitas partidas.
- **Carga** (`ImpulseLoader`): el picoteo. **Guardado** (`CrowKeepsTwig`): el cuervo pisa la ramita, como guarda su herramienta bajo la pata entre un uso y otro.
- Todo se genera con `identidad/generar.py` (requiere shapely). Para cambiar una forma, editá el script y regenerá; no edites los SVG a mano. Los nombres en el código siguen siendo los de antes (`Synapse`, `MiniNeuron`, `NeuralIllustration`, `NeuralArt`): cambia lo que dibujan, no cómo se llaman.
- Los SVG de `identidad/` no tienen fondo y pintan cada parte por su clase de rol (`n-dormant`, `n-link`, `n-active`, `n-impulse`, `n-spark`), que toma los tokens del tema. Sueltos usan los valores del tema oscuro, así que sobre blanco la tinta hueso casi no se ve.

## Plataformas

- Navegación: una barra flotante propia, un bloque de vidrio con los cuatro destinos (Hoy, Colección, Proyectos, Perfil) y, aparte a su derecha, un círculo de vidrio con la pluma para Capturar (paso 95m, flag `separate_capture`). Ver el componente NavBar.
- iOS (SwiftUI): barra propia (`BrandTabBar` en `RootView.swift`) con el vidrio del sistema en iOS 26 o más y material fino antes; no usa la `TabView` del sistema porque no separa una pestaña mientras está expandida y tapaba el final de las listas. `NavigationStack` con títulos en Fraunces, sheets con detents, botones con `LumbreButtonStyle`, materiales y controles del sistema. Tokens como Color Assets con variantes Any/Dark.
- Android (Jetpack Compose, Material 3): barra de navegación flotante tipo floating toolbar de M3 Expressive, Capturar como botón aparte con la pluma (sin rosa), `TopAppBar`, `ModalBottomSheet`, predictive back. `ColorScheme` propio generado desde estos tokens; dynamic color apagado por defecto (la marca es la noche), opcional en ajustes.
- Los tokens se exportan a Swift y Kotlin desde `tokens.json` (Style Dictionary u otro script) para que ninguna app tenga valores escritos a mano.
