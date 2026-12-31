Lumbre es una app de creatividad por recombinación: absorbés ideas, la IA las conceptualiza en hallazgos (ideas atómicas) y todos los días conecta dos de ellos para que salte una chispa. La app se llama Lumbre; lo que genera cada día es una chispa. El sistema existe para que ese choque sea lo único que brilla. Todo lo demás es noche tranquila.

## Principios

- **Una sola chispa por pantalla.** `spark` (#FF3EA5) es el único color de la marca y aparece apoyado en negro: el ojo del cuervo, el punto del botón que enciende, la estrella en el cruce de las ramitas. Si el rosa compite consigo mismo, algo sobra.
- **Gris primero.** El tema gris (`light`) es el default y el de marca. El grafito (`dark`) es la misma interfaz invertida: tinta hueso sobre fondo grafito.
- **Nativo antes que idéntico.** iOS y Android comparten tokens, copy, ilustraciones y la tarjeta de la chispa. La navegación, los controles del sistema, la tipografía de texto, los gestos y los sheets son los de cada plataforma.
- **El hallazgo es el átomo.** La unidad visual es la fila del hallazgo (componente ConceptCard: título, tesis, dominio, fuente). Todo lo que el usuario guarda se muestra así, nunca como texto crudo.

## Voz y contenido

- Rioplatense neutro con voseo: "Elegí tu perfil", "Guardá esta idea", "Te queda 1 chispa hoy". En otros idiomas, tono equivalente: directo y cálido.
- Sentence case siempre. Nada de MAYÚSCULAS en labels ni botones.
- Los botones dicen exactamente qué pasa y mantienen el nombre en todo el flujo: "Guardar hallazgo" → toast "Hallazgo guardado".
- La chispa se escribe como un choque: "Podcast × ruinas", "Ciclones × aspiradoras". Usá el signo × entre los dos hallazgos, con espacios.
- Vacíos y errores dan dirección, no disculpas: "Todavía no hay hallazgos. Guardá una frase, un link o una nota de voz para tener material que conectar."
- Sin emoji decorativos en UI. Los perfiles se identifican con íconos del sistema (SF Symbols / Material Symbols), no con emoji.
- Volver sin culpa (desde el 2026-12-30): ningún texto, push ni widget cuenta días sin abrir, rachas cortadas ni chispas "perdidas". Al volver se ofrece lo que hay ("Chispas sin abrir"), nunca lo que faltó.
- No prometer ciencia que no hay (desde el 2026-12-30): si un texto explica por qué Lumbre propone algo, dice de dónde sale (un estudio, la práctica de alguien o una apuesta nuestra). Nada de "está comprobado", cifras sin fuente, dopamina ni hemisferios del cerebro.
- La palabra "IA" se usa poco: el usuario "conceptualiza" un hallazgo y "enciende" una chispa.
- Vocabulario (desde el 2026-12-30, `plan.md` §3): **hallazgo** (la idea guardada, masculino: "el hallazgo", "Hallazgo guardado"; en inglés *discovery*), **Colección** (todos sus hallazgos; antes Red; "tu colección" en el texto corrido; *Collection*), **Proyectos** (antes Circuitos; *Projects*), **chispa** (lo que salta cuando dos hallazgos se conectan; *spark*). Dos hallazgos "se conectan"; no se usan "neurona", "red", "circuito", "axón", "dendrita" ni vocabulario médico en la interfaz. "Red" queda solo para la conexión a internet.

## Color

Paleta "Gris neurona" (el nombre quedó de la identidad anterior): casi monocroma, con un solo color. Sale del logo: un cuervo negro sobre gris con el ojo rosa.

- **Marca:** `gray` #E3E3DF (fondo), `neuron` #0E0E10 (el cuervo, las ramitas y la tinta), `spark` #FF3EA5 (el único color). Para el modo oscuro, `graphite` #2A2A2C de fondo y `bone` #EDEDE8 de tinta.
- **El rosa va siempre apoyado en negro** (o en el cuervo): el ojo, el punto del botón principal, la estrella del roce. Sobre gris solo llega a 2,5:1 y se pierde; sobre negro, 6:1. La única excepción es el punto del wordmark.
- Fondo: `bg`. Superficies apenas elevadas (sheets, barras): `surface`. Inputs, búsqueda y el fondo de ramitas: `surface-alt`.
- Texto: `ink` para todo lo principal, `ink-muted` para metadatos (≥4.4:1 en todas las superficies).
- Acción principal: relleno `accent` (negro en gris, hueso en grafito) con `on-accent`, y un punto `spark` adentro cuando la acción enciende algo ("Encender la chispa"). Una por pantalla.
- Secundaria: contorno `border-strong`. Terciaria (`ghost`): `ink-muted` subrayado. Nada de texto rosa sobre gris; `accent-text` queda solo para casos puntuales.
- Selección: el elegido va en `accent` (negro) con `on-accent`; `accent-soft` es un gris para fondos de selección suaves.
- Pro: `pro` es negro con la palabra Pro. Información: `info-text` (gris oscuro) y links subrayados. Ya no hay violeta ni azul.
- Estados `success`, `warning`, `danger`: siempre con ícono y palabra; no se distinguen solo por color.
- Bordes: `border` es decorativo (separadores, el eje de las listas, las ramitas que faltan); `border-strong` para cualquier control (≥3:1).
- Foco: anillo de 2px en `focus-ring` (negro / hueso), separado 2px del control.

## Tipografía

- Dos familias con roles fijos. `display` = Fraunces (serif variable, OFL, se empaqueta en ambas apps) para la marca: el wordmark, `spark-hero`, `counter`, `title-1`, `title-2`. `text` = la fuente del sistema (SF Pro en iOS, Roboto Flex/Roboto en Android) para todo lo demás: `headline`, `body`, `callout`, `caption`.
- El contraste es intencional: una serif cálida de fuego de hogar y una sans nativa y precisa conviven y dan algo nuevo, igual que los dos hallazgos que se conectan.
- Fraunces solo a 20pt o más. Nunca en botones, chips, listas, tabs, campos ni texto corrido.
- Usá el archivo variable con `opsz` automático, peso 600 y el eje `SOFT` en 100 (curvas blandas). El eje `WONK` en 1 queda reservado al wordmark y al título de la chispa.
- Números en Fraunces siempre con `lining-nums tabular-nums`.
- La fuente del sistema garantiza Dynamic Type y la escala de fuente de Android sin trabajo extra. Los estilos display también escalan: en iOS con `relativeTo:` y en Android en `sp`.
- Máximo un `spark-hero` por pantalla.

## Espaciado, forma y elevación

- Grilla de 4pt: `space-1` a `space-10`. Margen lateral de pantalla `space-4` (iOS usa los márgenes de layout del sistema cuando existen).
- Radios con jerarquía: `radius-sm` inputs, `radius-md` tarjetas y botones, `radius-lg` sheets, `radius-full` pills y el botón principal.
- **Menos tarjetas.** El mundo del cuervo se dibuja directo sobre el fondo: la chispa del día no va en una tarjeta, el contador es una línea y las listas de hallazgos y chispas cuelgan de un eje (una línea `border` con una ramita por fila; `axonRow` en iOS).
- En grafito la elevación se da con superficies más claras (`surface` → `surface-alt`), no con sombras. En gris, `elev-card` suave.
- `glow-spark` es exclusivo del momento chispa y del CTA principal. Nunca en tarjetas comunes.

## Movimiento y háptica

- Un solo momento coreografiado: el reveal de la chispa, contado como el roce. Pasa en un modal a pantalla completa: el resto de la app (incluida la barra) queda desenfocado detrás de un velo `neuron` al 22%, y la chispa es lo único visible, en un panel `surface` con `radius-lg` y `glow-spark`. Se abre sin deslizar (el panel aparece en su lugar con un fundido) y se cierra con la cruz o tocando afuera, solo una vez revelada; al cerrarlo, la chispa queda en Hoy. Las dos ramitas, una por hallazgo, aparecen a los costados (0–250ms), se deslizan hasta cruzarse en el centro (150–600ms) y a los 650ms salta la estrella en el cruce con `glow-spark` y un háptico `.success` (iOS) / `CONFIRM` (Android). El título sube hasta los 900ms. Detalle en `design/reveal/README.md`.
- El picoteo: indicador de carga propio solo para conceptualizar y encender. El cuervo baja la cabeza en bucle, un ciclo de 1,1s (componente ImpulseLoader). Para cualquier otra carga, el spinner del sistema.
- Resto de transiciones: las del sistema (push, sheet, predictive back). No inventes transiciones propias para navegación. Los fondos de la rama y de ramitas caídas nunca se animan.
- Con Reducir movimiento activado, el reveal es un fundido de 200ms sin escala ni rebote, el cuervo queda quieto y no hace ningún gesto.
- Los gestos del cuervo son cuatro, siempre con el mismo significado y nunca más de uno a la vez en pantalla: **ladeo** (algo nuevo: un aviso, un estado vacío), **picoteo** (cargando), **parpadeo** del ojo rosa (hay una chispa lista, en el contador de Hoy) y **pisar la ramita** (algo quedó guardado: el aviso de guardar un hallazgo). El ladeo es un gesto nuestro, no algo que se diga del cuervo real.

## Iconografía

- iOS: SF Symbols. Android: Material Symbols Rounded (peso 400, relleno 0; relleno 1 en el tab activo).
- Pestañas con íconos propios en el facetado de la marca (generados en `identidad/generar.py`, imagesets de plantilla en la app): Hoy `tab-cuervo` (la cabeza del cuervo), Colección `tab-ramitas` (tres ramitas), Proyectos `tab-gancho` (la herramienta con gancho). Perfil `person.crop.circle` / `account_circle` (una persona, sin cerebro); Capturar `plus` / `add`. En Android, los tres primeros como vector drawables desde los mismos SVG. Con el flag `crow_world` apagado vuelven los íconos de la identidad neuronal anterior (`tab-hoy`, `tab-red`, `tab-circuitos`).
- La estrella de cuatro puntas representa la chispa del día y solo se usa para eso. La ramita es el ícono del hallazgo. El cuervo entero es de marca: dentro de la interfaz aparece en el contador (la cabeza), los estados vacíos, la carga y el aviso de guardado, siempre con uno de sus cuatro gestos.

## Logo

- El símbolo es un **cuervo de Nueva Caledonia** de perfil, mirando a la izquierda, negro y plano, con el ojo en `spark` (decidido el 2026-12-30, `plan.md` §3). Es el ave que talla herramientas con gancho a partir de ramitas (Hunt 1996, ver la tabla con fuentes de `design/exploraciones/universo-cuervo/`): usa un material para algo que no era, como cada chispa. La neurona anterior quedó en `logo/anteriores/lumbre-neurona-*`.
- Dos versiones. **Símbolo** (`lumbre-mark.svg`, 120×106): para wordmark, splash y web; mínimo 24px de alto. **En cuadrado** (`lumbre-mark-compacto.svg`): el mismo cuervo centrado en 100×100; para avatares, favicon y notificaciones.
- Ícono de app: el cuervo en `neuron` (negro) sobre `gray`, al 80% del lado, en cuadrado a sangre (cada sistema aplica su máscara), con el ojo en `spark`. `lumbre-app-icon-mono.svg` (ojo calado) es la base para tinted (iOS) y monochrome (Android).
- Wordmark: "Lumbre" en Fraunces 600 con SOFT 100, en `ink`, seguido de un punto `spark`. El punto es parte de la marca. Junto al wordmark el cuervo va en `ink` con el ojo calado, para que el punto sea el único rosa.
- El símbolo de marca va en ícono, splash y wordmark. Dentro de la app, la chispa (feature) se representa con la estrella de cuatro puntas y, en el momento chispa, con el roce.
- Validar el ícono solo, sin wordmark, con personas sin contexto: que se lea como cuervo (y no como paloma o pingüino) a 29px.

## Mundo del cuervo

La identidad sale de una sola historia, "el cuervo y sus ramitas" (decidida el 2026-12-30, `plan.md` §3): el cuervo de Nueva Caledonia hace herramientas con ramitas; cada hallazgo es una ramita; cuando dos ramitas de mundos distintos se cruzan, salta la chispa; y con chispas se hace la lumbre. La propuesta aprobada, con los datos del cuervo y sus fuentes, está en `design/exploraciones/universo-cuervo/`. En la app va detrás del flag `crow_world` (prendido por defecto); con el flag apagado queda de respaldo la identidad neuronal anterior.

- **La historia se ve; el vocabulario es el de la interfaz.** La interfaz dice hallazgo, Colección, Proyectos y chispa (ver Voz y contenido). Del cuervo real solo se dice lo que está en la tabla con fuente de la propuesta, y nunca lo de su lista "No decimos" (que junta cosas brillantes, que enseña a sus crías, que se reconoce en el espejo, que hace fuego, entre otras). El fuego es nuestro: las ramitas son del cuervo, la chispa es de Lumbre. El cuervo no tiene nombre.
- **Facetado orgánico.** Todo lo gráfico se dibuja como el símbolo: ramas que nacen gruesas y se afinan, uniones blandas y un contorno hecho de tramos rectos cortos. Solo rellenos planos: sin degradés, brillos ni contornos.
- **Color por rol, sin colores nuevos.** El cuervo y las ramitas en `ink`; el suelo y las ramitas que faltan, en `border`; las ramitas partidas, en `border-strong`; los fondos, en `surface-alt`; la cabeza del contador sin chispa, en `border-strong`; el ojo del cuervo y la estrella en `spark` (una por pantalla, siempre sobre negro). Así la ilustración funciona igual en los dos temas.
- **El roce** (`TwigCross`, usado por `Synapse` y `SynapseReveal`): dos ramitas que entran desde los costados y se cruzan, con la estrella en el cruce. Es la ilustración del momento chispa: va entre los dos hallazgos de la SparkCard, en el reveal, en la tarjeta para compartir y en el widget. Sin estrella y con las ramitas separadas, es el estado de espera hasta la próxima chispa.
- **La ramita** (`Twig`, que dibuja `MiniNeuron`): el ícono del hallazgo en las listas, el planificador y el widget. Un nodo encendido (una chispa pendiente, la sala actual del planificador) es la cabeza del cuervo con el ojo rosa.
- **La cabeza del cuervo** (`CrowCounter`): el contador de Hoy y del widget. Ojo rosa que parpadea una vez si hay chispa para encender; gris y con el ojo cerrado si no. A la derecha, tres ramitas que se llenan con los hallazgos guardados hacia la chispa extra.
- **Fondos** (`NeuralNetworkBackground`): la rama en el splash, el onboarding y la tarjeta para compartir (`.tall`); ramitas caídas, muy quietas, en una franja arriba de los encabezados que se desvanece hacia el contenido (`.quiet`; iOS: `.neuralBackground()` en lugar de `.background(Palette.bg)`). Nunca animados y nunca detrás de listas o texto corrido.
- **Estados vacíos** (`NeuralIllustration`): escenas del cuervo. Colección vacía, el cuervo solo en el suelo (ladea la cabeza); antes de la chispa, el cuervo dormido con dos ramitas lejos; sin proyectos, el cuervo con tres ramitas sueltas; sin conexión, ramitas partidas.
- **Carga** (`ImpulseLoader`): el picoteo. **Guardado** (`CrowKeepsTwig`): el cuervo pisa la ramita, como guarda su herramienta bajo la pata entre un uso y otro.
- Todo se genera con `identidad/generar.py` (requiere shapely). Para cambiar una forma, editá el script y regenerá; no edites los SVG a mano. Los nombres en el código siguen siendo los de antes (`Synapse`, `MiniNeuron`, `NeuralIllustration`, `NeuralArt`): cambia lo que dibujan, no cómo se llaman.
- Los SVG de `identidad/` no tienen fondo y pintan cada parte por su clase de rol (`n-dormant`, `n-link`, `n-active`, `n-impulse`, `n-spark`), que toma los tokens del tema. Sueltos usan los valores del tema oscuro, así que sobre blanco la tinta hueso casi no se ve.

## Plataformas

- Navegación: barra flotante con los cuatro destinos y, separado a su derecha, un botón + flotante para Capturar. Ver el componente NavBar.
- iOS (SwiftUI): `TabView` flotante con Liquid Glass y botón + de vidrio tintado en `accent`, `NavigationStack` con large titles, sheets con detents, `.buttonStyle(.borderedProminent)` tintado con `accent`, materiales y controles del sistema (incluido el material de iOS 26). Tokens como Color Assets con variantes Any/Dark.
- Android (Jetpack Compose, Material 3): barra de navegación flotante tipo floating toolbar de M3 Expressive, `FloatingActionButton` separado para Capturar, `TopAppBar`, `ModalBottomSheet`, predictive back. `ColorScheme` propio generado desde estos tokens; dynamic color apagado por defecto (la marca es la noche), opcional en ajustes.
- Los tokens se exportan a Swift y Kotlin desde `tokens.json` (Style Dictionary u otro script) para que ninguna app tenga valores escritos a mano.
