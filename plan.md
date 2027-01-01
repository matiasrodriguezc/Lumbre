# Lumbre: plan de producto

Documento de referencia del proyecto. Consolida todas las decisiones tomadas hasta el 27 de septiembre de 2026. Si algo acá contradice al plan maestro en HTML, manda este archivo.

- Plan maestro visual: `docs/plan-maestro.html` (también publicado en https://claude.ai/artifact/5iV97U3ZbfsQG7YLNhQRrv)
- Design system: carpeta `design/system/` (también publicado en https://claude.ai/artifact/9WfjY7YYfFwNrd92prTw3D)
- Esquema de base de datos: migraciones en `backend/supabase/migrations/`

---

## 1. Qué es Lumbre

Una app de creatividad por recombinación, basada en el método de *idea stacking*: las buenas ideas salen de combinar ideas existentes de formas nuevas.

El loop tiene cuatro pasos:

1. **Absorber.** El usuario guarda lo que lee, escucha o piensa, desde cualquier app.
2. **Conceptualizar.** La IA convierte lo guardado en un concepto atómico: título, tesis, principio y dominio.
3. **Chocar.** Cada mañana, dos conceptos de dominios distintos chocan y aparece una chispa (la idea del día).
4. **Crear.** La idea baja a un proyecto, un plan y un export a las herramientas del usuario.

La app se llama **Lumbre**. Lo que genera cada día se llama **chispa**. De la chispa sale la lumbre.

## 2. Nombre

- **Chispa** se descartó: es una app de citas de Match Group (dueños de Tinder), activa desde 2017, con más de 7 millones de descargas, "Super Chispas" y mecánica de swipe.
- **Lumbre** es el nombre de trabajo. Es español, corto y cálido. Su relación con las ideas es indirecta ("encender una idea", "ser una lumbrera"); el tagline lo cierra: *Lumbre. Donde se encienden las ideas.*
- En inglés puede leerse como *lumber*; es aceptable si el foco inicial es hispano.
- **Pendiente:** búsqueda de marca con abogado en INPI, USPTO y EUIPO (clases 9 y 42), más tiendas, dominio y handles.
- Alternativas si Lumbre no pasa: **Espurna** (chispa en catalán), **Hirameki** (閃き, destello de inspiración en japonés), **Chiribita** (sinónimo de chispa en la RAE).

## 3. Identidad visual

Estado al 2026-12-31. La identidad es el **cuervo de Nueva Caledonia** (*Corvus moneduloides*). La neurona de octubre quedó en "Historial", al final de esta sección. Las reglas de detalle están en `design/system/README.md` y la guía visual en `design/system/identidad.html`.

### Logo
- Un cuervo de Nueva Caledonia de perfil, mirando a la izquierda, negro sólido (`neuron`) con el ojo en `spark`. El pico es de cincel, como el del cuervo real: casi recto arriba y con la mandíbula de abajo curvada (Matsui et al. 2016). Es el ave que talla ganchos con ramitas: usa algo para lo que no era, como cada gancho.
- Archivos en `design/system/logo/`, generados con `design/system/identidad/generar.py`: el símbolo (`lumbre-mark.svg`), el símbolo en cuadrado (`lumbre-mark-compacto.svg`), el ícono (`lumbre-app-icon.svg`, el cuervo al 80% sobre `gray`, en cuadrado a sangre) con su base monocroma, el wordmark y los lockups claro y oscuro. Exportes de iOS (claro, dark, tinted) y Android en `logo/exportes/`.
- Wordmark: "Lumbre" en Fraunces 600 con SOFT 100, seguido de un punto `spark`. Junto al wordmark el ojo del cuervo va calado, para que el punto sea el único rosa.
- Pro: el cuervo con el ala abierta, en el Perfil, en el bloque "ya sos Pro", en el ícono Pro de la app (flag `pro_app_icon`) y en el splash Pro (flag `pro_splash`).
- Falta (paso 94b): el test del ícono solo con 5 personas (que se lea como cuervo a 29 px), ver el ícono dark y tinted en un iPhone y el cuervo en las capturas de tienda. La web ya lo tiene, sin publicar.

### El universo del cuervo
- **La historia.** El cuervo de Nueva Caledonia elige una horquilla en una rama, corta debajo del nudo y talla la madera de la unión hasta dejar un gancho (Hunt y Gray 2004; Klump et al. 2015). También corta herramientas escalonadas del borde de las hojas de pandano (Hunt 1996). Con ellas pesca larvas escondidas en la madera: la larva muerde la punta y el cuervo tira (Hunt 2000; Bluff et al. 2010). En Lumbre cada hallazgo es una ramita; cada mañana dos ramitas de mundos distintos se juntan en la horquilla y del nudo se talla el gancho. El nombre Lumbre se mantiene: su lazo con el cuervo es la luz, el ojo rosa sobre el negro.
- **Vocabulario de la interfaz:** **hallazgo** (lo que se guarda; masculino), **Colección** (donde viven), **Proyectos** y **gancho** (la idea que sale de cruzar dos hallazgos). El verbo es **hacer gancho** ("Hacé gancho", "Hiciste gancho"). En inglés: *discovery*, *Collection*, *Projects*, *hook* y *Make the hook* (nunca *hook up*). La interfaz no usa "neurona", "red", "circuito", "chispa" ni vocabulario médico; "red" queda solo para la conexión a internet. En el código, las APIs y la base siguen los nombres técnicos (`concepts`, `vault`, `projects`, `sparks`).
- **Piezas:** la horquilla y el gancho tallado (dos maderas: el mango con corteza y el gancho pelado, con el rosa en el nudo, sobre negro), la ramita (cada hallazgo), la pluma (escribir y Capturar; nunca rosa), la cabeza del cuervo (el contador de Hoy y el proyecto en la mira), la hoja de pandano con un negativo por gancho (Anteriores; Hunt 2000), la herramienta escalonada (Proyectos), la rama de araucaria del splash y las escenas del cuervo en los estados vacíos.
- **Gestos**, uno a la vez y apagados con Reducir movimiento: mirar con un ojo (algo nuevo; Martinho et al. 2014), picoteo (cargando), parpadeo del ojo rosa (hay un gancho listo), pisar la ramita (algo quedó guardado) y "¡Picó!" (el gancho sale del tronco cuando contás que hiciste algo con una idea; Bluff et al. 2010). El splash es el cuervo que llega en vuelo; en Hoy, antes de hacer gancho, llega a la horquilla; en el reveal trae una ramita de cada lado, las junta y talla el gancho.
- **Reglas:** del cuervo real solo se dice lo que tiene fuente (`design/exploraciones/universo-cuervo/investigacion.md` y su lista "No decimos"). El cuervo no tiene nombre. Nada de fuego en la ilustración.

### Decisiones (registro)
Las decisiones de diciembre que armaron el estado de arriba, en el orden en que se tomaron. Si dos se contradicen, manda la más nueva.

- **Cambio de símbolo (decidido el 2026-12-30):** el logo pasa a ser un **cuervo de Nueva Caledonia** de perfil, en negro sólido, con el ojo en `spark`. Es el ave que dobla una ramita para hacerse un gancho: usar algo para lo que no era, que es el puente de una chispa. Borrador en `design/exploraciones/opciones-cuervo/` (`cuervo-final-*.svg`, vista en `final.html`). Pasado al sistema, a la app y a los exportes en el paso 94a; el test con 5 personas sigue pendiente (94b).
- **Vocabulario nuevo (decidido el 2026-12-30), por el cambio al cuervo:** lo que se guarda es un **hallazgo** (antes neurona), donde viven es tu **Colección** (antes Red) y los proyectos son **Proyectos** (antes Circuitos). La **chispa** se quedaba; desde el paso 95d pasa a ser el **gancho** (ver "La horquilla y el gancho"). El cuervo junta lo que encuentra: la metáfora pasa de la neurona a la curaduría. En el código no se renombra nada. Ojo con el género: "hallazgo" es masculino ("guardado", "el hallazgo"). En inglés: **discovery**, **Collection** y **Projects**; la chispa era *spark* y el gancho es *hook* (decidido el 2026-12-30). Sin flag, como el cambio de octubre. Aplicado en el paso 95a.
- **Universo del cuervo (decidido el 2026-12-30, paso 95b):** la historia es "el cuervo y sus ramitas". El cuervo de Nueva Caledonia hace herramientas con ramitas; cada hallazgo es una ramita; cuando dos se cruzan salta la chispa, y con chispas se hace la lumbre. El reveal es **el roce**: dos ramitas entran desde los costados, se cruzan y en el cruce salta la chispa (mismos 900 ms y el mismo háptico que la sinapsis). Cuatro gestos del cuervo, uno a la vez y apagados con Reducir movimiento: **ladeo** (algo nuevo), **picoteo** (cargando), **parpadeo** del ojo rosa (hay chispa lista) y **pisar la ramita** (algo quedó guardado). La ramita es el ícono del hallazgo; el contador de Hoy es la cabeza del cuervo (ojo rosa si hay chispa, gris y con el ojo cerrado si no) con tres ramitas hacia la extra. Pestañas: Hoy, la cabeza del cuervo; Colección, tres ramitas; Proyectos, la herramienta con gancho; Perfil, una persona. Fondos: el cuervo posado en una rama en splash y onboarding; ramitas caídas muy quietas en los encabezados. Estados vacíos con escenas del cuervo. El cuervo no tiene nombre por ahora. Todo lo que se dice del cuervo sale de fuentes y no se dice lo que no está comprobado (ver la tabla y la lista "No decimos" en `design/exploraciones/universo-cuervo/`).
- **La horquilla y el gancho (decidido el 2026-12-30, después de investigar al cuervo; reemplaza al roce y a la palabra "chispa"):** el momento en que dos hallazgos se combinan es **la horquilla**: dos ramitas se juntan en un nudo y del nudo se talla el gancho, como hace el cuervo real (Hunt y Gray 2004; Klump et al. 2015). Un hallazgo es el mango, el otro se vuelve el gancho y el rosa queda en el nudo, sobre negro. Lo que hoy se llama "chispa" pasa a llamarse **gancho** (en inglés, *hook*): la herramienta del cuervo y, en el Río de la Plata, "hacer gancho" es presentar a dos que no se conocían. Se suman la **hoja de pandano** (el historial como una hoja con los huecos de cada gancho tallado, como los negativos que deja el cuervo; Hunt 2000) y el **pico de cincel** (afinar la silueta del logo con el pico real: casi recto arriba y la mandíbula de abajo curvada; Matsui et al. 2016). Investigación con fuentes en `design/exploraciones/universo-cuervo/investigacion.md`; maquetas en `design/exploraciones/universo-cuervo-2/`. Decidido también el 2026-12-30: el verbo es **hacer gancho** ("Hacé gancho", "Hiciste gancho"; en inglés, *Make the hook*, sin "hook up" por su doble sentido), el ícono de Proyectos pasa a ser **la herramienta escalonada de pandano** (un proyecto avanza por pasos) y el nombre **Lumbre se mantiene**: el lazo con la marca pasa a ser la luz, el ojo rosa sobre el negro del cuervo. Se implementa en el paso 95d.
- **El cuervo talla el gancho (decidido el 2026-12-31, paso 95i):** el gancho se ve hecho de dos maderas, una por hallazgo: el mango es rama con corteza y el gancho, madera pelada (el cuervo saca la corteza y talla la unión). Al tocar "Hacé gancho" el cuervo talla el nudo con el pico y se va; el rosa pasa de su ojo al nudo. "¿Por qué no te sirve?" va en una hoja propia con el cuervo, y las listas de Hoy usan plumas.
- **El gancho como el de verdad (decidido el 2026-12-31, paso 95j):** el gancho tallado copia la herramienta real (Klump et al. 2015, fig. 1h): una vara larga con corteza y una curva suave, la punta pelada y un ganchito corto que sale del muñón de la otra ramita y apunta hacia la vara. En el reveal el cuervo se para sobre la vara, mirando al nudo, y lo talla a picotazos mientras la otra ramita se corta y cae. Al tocar la cruz el cuervo baja la cabeza y entrecierra el ojo. Los motivos de "No me sirve" pasan a decir "Es demasiado obvio", "No tienen nada que ver entre sí", "No es lo que busco" y "Ya se me había ocurrido" (en inglés, "It's too obvious", "They have nothing to do with each other", "It's not what I'm looking for", "I'd already thought of it"); los códigos de analytics no cambian. Los avisos de confirmación ("Hallazgo guardado", "Idea guardada", el gracias de "No me sirve" y de Reportar, "Proyecto creado") salen recién cuando el panel o el reveal terminó de cerrarse, arriba de las pestañas y con el dibujo de su momento (flag `toast_after_close`). Los errores quedan al lado de lo que falló.
- **Botones del gancho en clave editorial (decidido el 2026-12-31, paso 95k):** la acción principal ("Guardar idea", o "Planificar" si ya está guardada) va como un titular en Fraunces entre dos filetes en tinta, con una flecha y sin caja; es la única excepción a "Fraunces nunca en botones". Lo demás (Planificar, Compartir, Más) va en versalitas chicas separadas por puntos. Compartir usa la ramita que se pasa y Más la ramita con brotes, en vez de los símbolos del sistema. Capturar queda fuera del bloque de pestañas (corregido en el paso 95m): la barra es un bloque de vidrio con Hoy, Colección, Proyectos y Perfil, y a la derecha, aparte, un círculo de vidrio con la pluma sola. Como la barra del sistema no separa una pestaña mientras está expandida, la barra es propia. Antes de hacer gancho, Hoy y el widget no dicen qué dos hallazgos se van a unir: se ven recién en el reveal (paso 95n). El aviso de "No me sirve" lleva al cuervo triste con la ramita en el suelo, como su hoja. Antes de hacer gancho, Hoy muestra al cuervo que llega volando a una rama viva, mira la horquilla con un ojo y se inclina con el pico en el nudo, a punto de cortarla (Hunt y Gray 2004; Klump et al. 2015); vuelve a llegar cada vez que se entra a Hoy, y debajo dice "Tenés un gancho disponible" (paso 95o). Al hacer gancho, el cuervo trae una ramita desde la izquierda, vuelve con otra desde la derecha, las junta en la horquilla y talla el gancho: traer algo de un extremo y algo del otro, y construir (paso 95p). Los avisos de agradecimiento son breves como el resto: "Anotado" y "Reporte enviado". Flag `editorial_actions`; maquetas en `design/exploraciones/botones-gancho/`.
- **Botones de la marca (decidido el 2026-12-31, paso 95l):** las acciones del gancho vuelven a ser botones, porque se entienden mejor que el titular editorial del 95k, y todos los botones de la app toman la misma estética: esquinas casi rectas, como una herramienta tallada; texto en versalitas espaciadas; el secundario con un filete en tinta; nunca rosa. Fraunces vuelve a no ir en botones. En barras y filas, la flecha fina, la cruz fina y la ramita con brotes reemplazan al chevron, a "Cancelar" y a los tres puntos del sistema. Flag `brand_buttons`.
- **Logo Pro y movimiento (decidido el 2026-12-30):** para quien es Pro, el logo es **el cuervo estirando el ala** (exploración en `design/exploraciones/logo-pro/opciones-2.html`, opción E). Es un gesto nuestro, no un dato del cuervo; el ojo sigue siendo el único rosa. Aparece al comprar Pro (el ala se abre una vez, con el háptico de éxito) y queda fija en el Perfil y en el bloque "ya sos Pro". Además, cada momento de la app tiene su animación del mundo del cuervo, para que la identidad se vea en todo y no solo en el reveal: el catálogo, aprobado el mismo día, está en `design/exploraciones/movimiento/` (27 momentos). Suma **la pluma** como segundo elemento, junto a la ramita (escribir, tirar para actualizar, la pluma que se suelta del ala en Pro; nunca rosa), y el splash pasa a ser el cuervo **llegando en vuelo**: aletea, pliega el ala al posarse y ladea la cabeza. El 2026-12-31 se sumaron, con fuente: el ladeo como **mirar con un ojo** (Martinho et al. 2014), la **rama de araucaria** del splash (paisaje, no dato del cuervo), **"¡Picó!"** cuando contestás "Sí, hice algo" (el gancho sale del tronco con un tirón, sin dibujar la larva; Bluff et al. 2010) y el **lado preferido** (el gancho siempre del mismo lado del pico). Con el ala abierta, el cuervo pierde la diagonal larga del lomo, que es el ala plegada, y queda la cola corta. Se implementa en el paso 95e. El 2026-12-31 se sumó el **ícono Pro** de la app (AppIcon-Pro, el mismo cuervo con el ala abierta): se pone solo al pasar a Pro, sin preguntar, y vuelve al de siempre si el plan se termina (flag `pro_app_icon`). iOS muestra siempre su cartel "Cambiaste el ícono", que no se puede evitar; la app lo hace cuando ya cerró el paywall. En Android queda para el paso 83 (activity-alias). Ese mismo día, el **splash Pro**: el cuervo llega volando y se posa con el ala abierta en vez de plegarla (flag `pro_splash`); como el splash sale antes de cargar el perfil, usa el último plan conocido.
- **Proyectos en la mira (decidido el 2026-12-31; reemplaza al modo problema del paso 99):** un proyecto es **un problema tuyo**: nombre y "¿Qué querés resolver?" (obligatorio), con "Más detalle" opcional (para quién, qué no se puede). Un solo proyecto **en la mira** a la vez, marcado con la cabeza del cuervo de ojo rosa; con uno en la mira, **el gancho de todos los días** va a ese proyecto, con "Libre por hoy" a mano, y Hoy lo dice en una línea ("Para La revista del barrio") sin adelantar el par. El par es **una ramita cercana al problema y una lejana** de la banda de siempre; la IA recibe el problema como dato y aplica la idea a él, y guardar la manda directo al proyecto. Adentro del proyecto: el problema en tus palabras, **"Estoy trabado"** (pregunta qué te frena y da un gancho extra con la ramita más lejana o una consigna para hoy) y los ganchos guardados; el planificador recibe el problema completo. **Plan gratis:** su único proyecto también se pone en la mira (cuesta lo mismo: un gancho por día) y tiene 1 "Estoy trabado" por semana; **Pro** suma proyectos ilimitados, ganchos extra para el proyecto y "Estoy trabado" sin tope. **Medición:** experimento de PostHog, mitad con el par cercano-lejano y mitad con dos ramitas de la banda, comparando el puntaje de cada gancho. En el universo del cuervo, cada proyecto es un tronco con un hueco y el cuervo talla el gancho a su medida (Hunt 1996; Bluff et al. 2010). Sin proyecto en la mira, el gancho es libre, como hasta ahora. El tablero sigue en la 1.1. Maquetas en `design/exploraciones/proyectos-con-rumbo/`.

### Paleta (Gris neurona)
El nombre quedó de la identidad anterior, igual que el token `neuron`.

| Token | Hex | Uso |
|---|---|---|
| gray | #E3E3DF | Fondo del tema de marca (default) y del ícono |
| neuron | #0E0E10 | El cuervo, las ramitas, la tinta y el botón principal |
| spark | #FF3EA5 | El único color: el ojo del cuervo y el nudo del gancho |
| graphite | #2A2A2C | Fondo del modo oscuro |
| bone | #EDEDE8 | El cuervo y la tinta del modo oscuro |

Reglas clave (decidido el 2026-10-13, reemplaza a Sunset Nebula; ajustado con el cuervo):
- El rosa va siempre apoyado en negro (6:1); sobre gris no llega (2,5:1). Nunca texto rosa ni rellenos rosas sobre gris. Un solo rosa por pantalla: el ojo del cuervo o el nudo del gancho. La excepción es el punto del wordmark.
- El botón principal es negro. El único rosa en un botón es el gancho del botón de guardar del reveal, al lado del nudo (pedido explícito, paso 95q). Las tarjetas y los campos no llevan contorno: se distinguen por el tono de la superficie.
- Violeta y azul salen de la marca: Pro se distingue con negro y la palabra Pro.
- El tema gris es el default; el grafito es el modo oscuro opcional.
- Todo el texto cumple 4,5:1 en ambos temas.

### Tipografía
- **Fraunces** (serif variable, OFL) para la marca: wordmark, títulos de pantalla y de sección, título del gancho y contador. Peso 600, eje SOFT en 100. El eje WONK en 1 solo para wordmark y título del gancho. Mínimo 20pt, nunca en botones, chips, listas ni texto corrido. Números con `lining-nums tabular-nums`.
- **Fuente del sistema** (SF Pro en iOS, Roboto Flex/Roboto en Android) para todo lo demás. Garantiza Dynamic Type y la escala de fuente de Android. Las etiquetas chicas de los botones de la marca y de algunos encabezados ("Planificando") van en versalitas espaciadas, aplicadas con el estilo y no escritas en mayúsculas.
- El contraste serif cálida + sans nativa es intencional: dos mundos que conviven y dan algo nuevo.

### Navegación
- Una barra flotante propia: un bloque de vidrio con cuatro pestañas (Hoy, Colección, Proyectos y Perfil) y, aparte a la derecha, un círculo de vidrio con la pluma para Capturar (paso 95m). Íconos propios: Hoy, el gancho tallado; Colección, tres ramitas; Proyectos, la herramienta escalonada de pandano; Perfil, la cabeza del cuervo; Capturar, la pluma.
- **iOS:** `BrandTabBar` en `RootView.swift`, con el vidrio del sistema en iOS 26 o más y material fino antes. No usa la `TabView` del sistema: no separa una pestaña mientras está expandida y tapaba el final de las listas. Se pierde el minimizar al bajar.
- **Android:** floating toolbar de Material 3 Expressive con los mismos cuatro destinos e íconos, y Capturar como botón aparte con la pluma, sin rosa. La API está en evolución: verificar la versión de material3.

### Historial
- **La neurona (octubre a diciembre de 2026).** El logo era una neurona plana en facetado orgánico (soma, cinco dendritas y un axón que terminaba en tres botones), con el wordmark y un punto magenta; el ícono, una neurona compacta sobre fondo oscuro. La historia: cada idea guardada era una neurona, todas juntas eran tu red y la chispa era la sinapsis que se encendía entre dos. Vocabulario del 2026-10-13: neurona, Red, Circuitos y chispa ("conceptualizar" desde el 2026-10-17). Piezas: la sinapsis, la red de neuronas dormidas de fondo, el pulso de carga y el reveal contado como sinapsis. Navegación: Hoy, Red, Circuitos y Perfil con íconos de neurona, y un + magenta aparte para Capturar. Archivos en `design/system/logo/anteriores/lumbre-neurona-*`; las piezas siguen en `design/system/identidad/` y en LumbreDesign mientras exista el flag `crow_world` (ver la auditoría, O1).
- **Antes de la neurona:** estrella de cuatro puntas (época Chispa), dos llamas cruzadas, filamento con red de nodos y filamento con espiral, en `design/system/logo/anteriores/`. La paleta Sunset Nebula se reemplazó por Gris neurona el 2026-10-13.
- **Del cuervo, ya reemplazado:** el roce (95b) pasó a la horquilla (95d); el titular editorial del 95k volvió a ser botón en el 95l; Capturar dentro de la barra pasó a la pluma aparte (95m). Las exploraciones descartadas están en `design/exploraciones/_archivo/`.

## 4. Funcionalidades

### Versión 1.0
- **Onboarding con perfil creativo:** hasta dos perfiles (Software y apps, Contenido y escritura, Negocios, Diseño, Curiosidad libre) o el rol con palabras propias (la opción "Personalizado", que lleva a su propia pantalla y cuenta como una de las dos; hasta 200 caracteres; solo se usa como contexto en los prompts de la chispa y del planificador, decidido el 2026-10-18), 3 ideas semilla (opcionales desde el 2026-10-18), permiso de push con contexto y, solo si lo quiere, la hora del aviso (en ese orden desde el 2026-10-18). La cuenta se puede crear en el onboarding o se puede **entrar como invitado** para conocer la interfaz y crearla después; el invitado usa una sesión anónima de Supabase, así que al crear la cuenta no se pierde nada. Qué puede hacer el invitado y en qué momento se le pide la cuenta se define en el prototipo.
- **Captura de texto y voz ilimitada:** sheet global, Share Extension (iOS), intent de compartir (Android), cola offline. La voz dictada se transcribe en el teléfono y cuenta como texto. Rate limit anti-abuso de 30 capturas por día.
- **Texto seleccionado desde otra app:** llega el fragmento más la URL de origen.
- **Capturas de pantalla y escaneo de páginas de libro:** OCR en el teléfono (VisionKit / ML Kit Document Scanner), entran como texto, gratis.
- **Adjuntos en free:** link, imagen, PDF o audio quedan como fuente y el usuario escribe "¿Qué idea te deja esto?" en una línea.
- **Conceptualización automática (Pro, con 3 a 5 pruebas por mes en free):** la IA lee links, imágenes, PDFs y audios largos y saca de 1 a 3 conceptos.
- **Categorías propias** (decisión del 27/9/2026): cada usuario arranca sin categorías y las crea al guardar conceptos. La app le sugiere las que ya tiene, y "Economía", "economia" y "ECONOMÍA" cuentan como la misma. Hasta 50 por usuario. Por debajo, cada categoría se asocia a un dominio de la lista cerrada (ver §5), que es lo que usa el emparejamiento.
- **Chispa diaria:** 1 gratis por día, generada de noche, notificada a la hora elegida. Guardar 3 conceptos nuevos da 1 chispa extra, hasta 2 extra por día.
- **Chispa híbrida** (decidido el 2026-12-30, ver `docs/propuestas-diseno-nuevo.md`): la chispa sigue llegando escrita por la IA, pero el reveal suma 1 o 2 preguntas que empujan a apropiarse de la idea, y guardarla pide una línea propia ("¿qué harías vos con esto?"). Va con el prompt de chispa (paso 30) y detrás de un flag.
- **Feedback "No me sirve":** con motivo (obvia, irrelevante, ya la tuve), ajusta los próximos emparejamientos.
- **Tarjeta para compartir:** imagen vertical con la chispa y la marca, para historias. Es el loop de crecimiento.
- **Widget:** chispa del día y captura rápida (WidgetKit y Glance).
- **Red ilimitada con búsqueda semántica** (antes Bóveda).
- **Más chispas a pedido (Pro):** hasta 10 por día.
- **Planificador (Pro):** chat anclado a cada idea con el contexto del perfil, las dos neuronas y el circuito. Desde el 2026-10-13 guía con el **método de los tres cuartos de Walt Disney** (prompt `planner.v2`, flag `planner_disney`): Soñador (cómo se ve si funciona por completo, y dos empujones para pensarlo más grande), Realista (pasos, gente, plata y lo primero que tiene que pasar) y Crítico (qué falta, qué puede salir mal y quién lo odiaría), de a un cuarto por vez. Cierra con una síntesis: el sueño en una frase, el plan en cinco pasos con uno para esta semana, los tres agujeros con su arreglo y el cuarto en el que pasó menos tiempo. Reglas: no se critica en el Soñador, no se sueña en el Crítico, y si la persona discute una objeción se anota y se sigue. Después de la síntesis siguen los atajos de backlog, abogado del diablo y stack.
- **Export a Markdown.**
- **Exportar datos y borrar cuenta desde la app** (obligatorio en ambas tiendas).

### Decisiones de la auditoría (2026-12-31)
Salen de `docs/auditoria-2026-12-31.md`; el estado de cada punto está ahí.
- **El gancho es una idea, no una tarea:** la idea en una oración y un ejemplo ("Por ejemplo, …"); "Probala esta semana" solo con un proyecto en la mira (`spark.v2`, elegible con `app_config.spark_prompt_version`; `spark.v1` queda como base del eval). La demo web sigue la misma regla.
- **El planificador no escribe el insight:** abre con la idea y qué toma de cada hallazgo, y le pide el insight a la persona (`planner.v3.2`). Los atajos sirven a cualquier campo: "La prueba más chica", "¿A quién se la mostrarías?" y "Una pregunta difícil"; el abogado del diablo devuelve preguntas, no un veredicto.
- **Hoy muestra una sola tarjeta secundaria por visita**, por prioridad: repaso, pregunta, Tu semana, temas puente, widget y tu gusto. Visita = entrar a la pestaña Hoy. El único botón negro es el del gancho.
- **Tu semana pregunta primero "¿Con cuál seguirías vos?"** y después muestra la elección de Lumbre. "Sigo con este" pone en la mira el proyecto del gancho si tiene problema; si no, abre el planificador.
- **Seguimiento con nota:** "¿Qué pasó?" después de "Sí, hice algo" y "¿Por qué?" después de "La dejo". Las notas aparecen en Tus principios como "De lo que anotaste"; los principios los escribe la persona. Los principios también se piden desde Tu semana después de 3 elecciones.
- **Tu gusto vuelve una vez por mes:** un conteo sin IA de las palabras de "¿Qué te gustó?" que aparecen en 3 hallazgos o más.
- **Avisos que rotan** con la voz del cuervo y la categoría como pista; después de 5 sin abrir, uno semanal de "volver sin culpa". A quien se aflojó le llega un empujón semanal sin IA. Entre los dos, como mucho uno cada 7 días. El aviso local de la app cubre solo los próximos 5 días.
- **Onboarding corto:** bienvenida, una tarjeta de "Cómo funciona" (las cuatro quedan en Perfil), perfil, semillas de un toque desde una biblioteca de ejemplos y un paso opcional "¿Tenés algo entre manos?" que crea el proyecto en la mira (usa el único proyecto del plan gratis). El permiso de avisos se pide después del primer gancho, una sola vez.
- **Compartir:** la tarjeta lleva el gancho tallado con el cuervo, "¿Qué harías vos con esto?" y el link de la tienda (con `ct=` para medir); "¡Picó!" tiene su propia tarjeta. La reseña se pide una vez por versión, después del tercer gancho guardado o de "¡Picó!".
- **Paywall por trigger:** titular y primer beneficio según desde dónde se abre; el planificador y el seguimiento primero, los 10 ganchos por día al final; "Lo gratis no cambia".
- **Por qué se ve bien:** formas suaves que invitan, espacio vacío, rasgos de marca estables que cambian despacio y nada sin intención (`design/system/README.md`).
- **Pendientes de decisión:** frase de posicionamiento, paywall suave el día 3, gancho extra solo por hallazgos con línea propia, soltar ganchos con motivo, referidos con premio (Hacé gancho con alguien ya está decidido, ver abajo), email de soporte y dominio, galería pública, y las esquinas de 3 pt de los botones de marca frente a la regla de formas suaves.

### Versión 1.1
- ~~**Modo problema (Pro):**~~ reemplazado el 2026-12-31 por **Proyectos en la mira** (ver §3), que se adelanta y entra también en free.
- **Circuitos con tablero** (antes Proyectos): 1 en free, ilimitados en Pro.
- **Export a Notion, Linear y GitHub (Pro).**
- **Videos y podcasts por link (Pro):** transcripción cuando está disponible por vías permitidas.
- **Importar subrayados y notas:** Kindle, Apple Books, Readwise, Markdown, Notion, Apple Notes, Keep. Hasta 50 en free, ilimitado en Pro. **Se adelanta** (decidido el 2026-10-17): arrancar en frío es el mayor riesgo. Primero Markdown (archivos sueltos o una carpeta de Obsidian) y Apple Notes (vía Atajos, que es la única forma de leerlas en bloque). Las notas largas se conceptualizan con IA (con el cupo y el consentimiento; si no, la primera línea, editable) y la importación cuenta para el tope de 30 capturas por día: lo que sobra sigue al día siguiente.
- **Resumen semanal.**

Agregado el 2026-10-17 (ver `plan-ejecucion.md`, bloque J):
- **La chispa guardada se vuelve neurona:** al guardarla entra a la Red y puede volver a cruzarse. Nunca se empareja con sus dos neuronas de origen, no gasta cupo de captura ni suma para la chispa extra, y guarda de qué neuronas nació (la base del grafo de la 2.0).
- **Lentes en el planificador (Pro):** atajos para convertir la chispa en un modelo de negocio, una trama o un post.
- **Perilla de distancia:** Lineal, Serendipia (por defecto) y Caos, que corren la banda de §5. Solo en las chispas pedidas a mano (extra y Pro), nunca en la diaria, y recién con el prompt de chispa evaluado.
- **Temas puente:** cuando la Red tiene mucho de dos mundos que casi no se cruzan, Lumbre sugiere temas para leer que los unan. Solo temas, nunca artículos ni links (la IA los inventaría). Solo Pro (decidido el 2026-10-17).
- **Swipe en el reveal:** en el modal, a la derecha guarda y a la izquierda abre "No me sirve" con su motivo. Los botones siguen y es lo que usa VoiceOver.

Agregado el 2026-12-30, del diseño hecho a partir de Young y de 191 videos sobre creatividad (ver `docs/propuestas-diseno-nuevo.md` y `plan-ejecucion.md`, pasos 96 a 104):
- **Volver sin culpa:** sin avisos de días perdidos ni rachas; al volver, Hoy muestra las chispas que no viste (hasta 3) y ofrece una versión de 5 minutos: un repaso rápido con el título y los dos hallazgos de cada una, para guardarla o dejarla pasar sin abrirla (decidido el 2026-12-30). Regla de voz: no prometer ciencia que no hay (decir si algo viene de un estudio, de la práctica o es una apuesta).
- **"No me sirve" más fino:** suma el motivo "demasiado lejos" para calibrar la banda de distancia (acerca el centro 0,03, como "irrelevante" hasta ahora; cuando el flag esté al 100 %, "irrelevante" deja de mover la banda). El banco de descartes (que una chispa "obvia" vuelva como hallazgo) se evaluó el 2026-12-30 y queda afuera por ahora: una chispa obvia no aporta material nuevo y llenaría la colección de ruido; quien la quiera puede guardarla, y desde el paso 88 la chispa guardada ya se vuelve hallazgo.
- **Operadores en la chispa:** cada chispa trae la forma de combinar los dos conceptos (transportar, chocar, cambiar la escala, imponer un límite y otras de una lista cerrada), junto con la chispa híbrida.
- **Modo problema con brief:** problema obligatorio y objetivo, público y restricciones opcionales; un concepto cercano al problema y otro lejano (a probar). **"Estoy trabado"** es la entrada rápida: pregunta qué frena y ofrece un cruce o una consigna. Sale de la lista de recorte. (2026-12-31: el brief vive en el proyecto; ver "Proyectos en la mira" en §3.)
- **Planificador v3:** el usuario dice qué le parece su idea antes de la crítica; el Crítico pregunta en vez de dictaminar, una pregunta por turno, con dos fijas (¿hay un insight o es una observación? ¿responde al problema?); lentes nuevas "probarla en 3 lugares" y "presentarla" (objeciones e historia en 5 líneas); el Soñador suma "dos versiones opuestas".
- **Principios propios:** el usuario escribe 2 o 3 principios de criterio y el planificador y la elección los usan. Lumbre conoce al usuario de a poco: intereses, principios y restricciones se piden cuando sirven, nunca el primer día. (2026-12-30, paso 101: cuenta como "idea con plan" una chispa guardada cuyo hilo del planificador tiene al menos una respuesta; el pedido sale una sola vez, en el planificador, y "Ahora no" no lo repite. Los principios entran al contexto del planificador y una de las preguntas del Crítico pasa a ser "¿Esto va con tu principio…?"; el resumen semanal del paso 102 también los usa.)
- **Resumen semanal con elección y seguimiento:** compara las chispas guardadas de la semana con preguntas del oficio y recomienda cuál seguir, con razones y sin puntajes; y pregunta en las fechas del plan si llevaste alguna idea a la práctica (deja de preguntar tras 2 silencios). (Decidido el 2026-12-30, paso 102: free y Pro. Llega el domingo a la hora de la chispa, con push y tarjeta en Hoy hasta el sábado, y solo si en la semana se guardaron al menos 2 chispas. El seguimiento no usa IA: pregunta a los 7 y a los 21 días de la primera respuesta del planificador; si ninguna de las dos tiene respuesta, no vuelve a preguntar por esa idea.)
- **Prueba del planificador en free:** un hilo de unos 10 mensajes, una sola vez. El segundo es el momento de ofrecer Pro.
- **Segunda chance en el onboarding:** si la primera chispa no sirve, se pueden pedir 2 más sin costo.

### Versión 2.0
- Grafo de conceptos (Pro).
- Reenvío de email y extensión de navegador.
- Modo de notas manuscritas.
- iPad, Mac y web de lectura.
- Lumbre para equipos.

### Curaduría, oficio y marketing (decidido 2026-12-31)
Salen de los videos de lujo silencioso, marcas premium, psicología del lujo, Ultra y los Bieber (fuentes en `docs/diseno-app.md` y en el apunte de Notion).
- **Cómo se talló** (`craft_story`): en el detalle del gancho y en un pliegue del reveal, lo que tomó de cada hallazgo, qué tan lejos estaban y la línea del cuervo. Muestra el oficio y que la idea sale de lo que guardó la persona.
- **Lo que juntó el cuervo** (`crow_collection`): seis hallazgos curados por mes (arte, ciencia, cultura), en la voz del cuervo. Es un drop: se guardan solo durante su mes (el servidor rechaza los pasados con `crow_collection_closed`) y después quedan para leer. Sin cuenta regresiva: la hoja dice hasta cuándo queda.
- **Curadores invitados** (`guest_curators`): algunos meses la colección la elige una persona invitada, con su nombre y una nota. Se carga en `crow_collections.curator_name`/`curator_note`.
- **Tu año en ganchos** (`year_in_hooks`): la pieza halo del año, en historia y lámina A4. En Perfil y, del 15/12 al 31/1, en Hoy.
- **El tiempo como ingrediente** (`time_ingredient`): "Guardado hace N meses" pasados los 90 días y, en Cómo se talló, la ramita que esperó. Se dice en meses hasta los 24. Empujar al matcher hacia cruces viejo-nuevo queda pendiente.
- **El oficio, por niveles** (`craft_levels`): diez lecciones cortas del material de creatividad en tres niveles (Juntar, Probar, Elegir), que se abren haciendo. El desbloqueo se calcula en el cliente con `craft_progress()`. Del cuervo solo se dice que tarda más de un año en hacer herramientas como un adulto, probando cerca de los suyos: no que los padres enseñen.
- **Hacé gancho con alguien** (`shared_hook`, antes "Referidos" pendiente): desde un hallazgo se pasa un link (7 días); quien lo abre elige uno de los suyos y sale un gancho entre los dos. Paga quien lo completa, con `consume_credit()`. Solo viajan títulos y principios. Cuotas: free 5 links por día y 3 completados por semana; Pro 10 y 10 por día; invitados no. Vive en Proyectos › Con alguien, no en Hoy.
- **Pro cierra el ciclo** (`pro_close_loop`): la primera semana de Pro, Hoy vuelve al motivo de la compra (días 2-3 y 6-7) y muestra otro uso (días 4-5). El motivo vive en el teléfono.
- **Paywall sin urgencias** (`calm_paywall`): nunca descuentos, porcentajes de ahorro, "solo hoy", cuentas regresivas ni escasez. Un test revisa el copy de Pro contra esas palabras.
- **Primera bandada** (`first_flock`, web `web_bandada`): quien se anota antes del lanzamiento tiene su nombre en los créditos (opcional, hasta 40 caracteres, moderable), acceso temprano a lo nuevo (`EarlyAccess.flockFirst`) y un canal directo con el fundador. Es una experiencia, no un descuento. `founding_member` lo marca el servidor con email confirmado en Auth y en la fila. La fila del mail queda oculta hasta que haya email de soporte.
- **Marketing**: orgánico primero y pago después; ángulos por situación (`docs/marketing/angulos.md`), anuncios hechos con ganchos y un solo rosa en el nudo (`design/anuncios/`), páginas por ángulo (`web_angles`), escenario de quien junta hallazgos en la web y la tienda (`web_setting`) y contenido explicativo (`docs/marketing/contenido-explicativo.md`). Nada de podcasts falsos, expertos inventados, escasez ni descuentos fuertes. "Lumbre como serie" no se hace.

### Recorte si falta tiempo (en este orden)
Grafo, proyectos con tablero, exports a terceros. El modo problema salió de esta lista el 2026-12-30. No se tocan: onboarding, captura, chispa diaria con push, bóveda, paywall + planificador y la tarjeta para compartir.

### Formatos que no se soportan
Archivos de video subidos (caros, y el valor está en el audio) y formatos de oficina (Word, PowerPoint).

## 5. Motor de IA

### Captura y conceptualización
- La conceptualización usa **Claude Haiku 4.5** con salida JSON estructurada:

```json
{
  "domain": "Ingeniería",
  "title": "Separación ciclónica",
  "thesis": "Un flujo en espiral separa partículas por fuerza centrífuga, sin filtro.",
  "principle": "Un movimiento rotatorio ordena elementos por su masa.",
  "confidence": "high",
  "reason": null
}
```

- El dominio sale de una **lista cerrada de 25 dominios**, que el usuario no ve: Tecnología, Ingeniería, Física y astronomía, Química y materiales, Biología y naturaleza, Salud y medicina, Psicología y comportamiento, Economía y finanzas, Negocios y emprendimiento, Marketing y comunicación, Diseño, Arquitectura y urbanismo, Arte, Música y sonido, Cine y narrativa audiovisual, Literatura y escritura, Historia y arqueología, Filosofía y ética, Sociedad y política, Educación y aprendizaje, Deporte y movimiento, Juegos y videojuegos, Cocina y gastronomía, Clima y medio ambiente, Matemáticas y lógica. Cada uno tiene una descripción con los mecanismos y el vocabulario típico, que es lo que se embebe para clasificar. Está en la migración `20260927230000_dominios.sql`. Si fuera libre, "Ingeniería" e "Ingeniería mecánica" quedarían separadas y se rompería el cruce.
- **Confianza:** alta, se guarda directo; media, queda como borrador para confirmar; baja o contenido inaccesible, se cae al flujo de "¿Qué idea te deja esto?".
- **Textos de menos de 30 palabras** se embeben directo, sin conceptualizar.
- **Qué aporta la conceptualización:** matches entre mundos distintos (se embebe el mecanismo, no las palabras), conceptos atómicos (un link puede dar 2 o 3), chispas más baratas y mejores (60 tokens en vez de 800 por concepto), categoría más precisa, una bóveda legible, idioma unificado y una diferencia visible para vender Pro.

### Qué se puede extraer de cada fuente
| Fuente | Resultado |
|---|---|
| Blogs, noticias sin muro, Wikipedia, docs, Substack gratis, GitHub | Contenido completo, buen concepto |
| Noticias con muro de pago | Solo título y descripción |
| YouTube | Título, descripción y transcripción si está disponible por vías permitidas |
| X, Reddit | Texto del post por APIs o embeds oficiales, si es público |
| Instagram, TikTok, Facebook, LinkedIn | Casi nada (login y bloqueo de bots) |
| Documentos privados | Nada |
| Imágenes | Casi siempre sí. El problema es cuando no hay idea adentro (un paisaje, una foto personal) |

- Siempre usar primero lo que llegó en la captura (texto compartido, fragmento).
- En iOS, la extensión de Safari puede leer la página tal como la ve el usuario.
- Imágenes: reducirlas antes de enviarlas; unos 1.000–1.500 tokens, menos de US$ 0,003 con Haiku.
- El contenido externo se trata siempre como datos, nunca como instrucciones (defensa contra prompt injection).
- Descargar transcripciones de YouTube o redes tiene restricciones en sus términos: usar APIs oficiales y revisar qué permiten.

### Embeddings
- Siempre en el servidor, con **un único modelo para todo** (usuarios, conceptualizados y crudos). Los vectores de modelos distintos no se pueden comparar.
- No usar los embeddings nativos del teléfono: iOS y Android darían vectores incompatibles.
- Con conceptualización se embebe "principio + tesis"; sin conceptualización, el texto limpio (sin emojis, URLs sueltas ni espacios de más, cortado a unas 500 palabras).
- Sin conceptualización, el dominio se asigna por cercanía a los vectores de cada dominio.
- **Dominios y categorías:** el usuario ve y elige sus categorías; la lista cerrada de dominios queda por debajo y no se muestra. Cada categoría se clasifica en un dominio por el embedding de su nombre (y de sus conceptos), y el concepto hereda ese dominio. Si todavía no tiene dominio, el emparejamiento cruza categorías distintas del usuario.
- Se guarda el nombre del modelo junto al vector. Si se cambia de modelo, se re-embebe toda la base en un job nocturno.
- Van en **pgvector**, como columna de `concepts` en el mismo Postgres. No hace falta una base vectorial aparte.

### Emparejamiento
- Es SQL, sin LLM y sin costo de tokens.
- Pares de **dominios distintos** con distancia en una **banda media relativa a cada usuario** (por ejemplo, percentiles 40–80 de sus propias distancias). No la menor conexión: los pares más lejanos dan disparates y los más cercanos, obviedades. La banda se calibra con el feedback.
- El par nunca se repite: se guarda ordenado (id menor, id mayor) con restricción única.
- **Descanso por concepto:** 3 días sin aparecer en una chispa.
- De los 20 mejores candidatos se elige uno ponderando perfil, feedback y novedad.
- Con n conceptos hay n×(n−1)/2 pares; se agotan antes los pares buenos que los pares.
- Si quedan menos de 7 días de candidatos buenos, se pide al usuario capturar más (con el incentivo de la chispa extra).
- Respaldo para que Hoy nunca quede vacía: combinar un concepto del usuario con un **concepto invitado** de una biblioteca curada por perfil.

### Generación y planificador
- La chispa diaria se genera en un **batch nocturno por zona horaria** con la Batches API (50% menos) y se notifica a la hora elegida.
- Chispas extra y de Pro en tiempo real con Haiku 4.5.
- Planificador: Haiku 4.5 para respuestas rápidas, **Sonnet 5** para "plan profundo". Prompt caching del contexto fijo y resumen incremental del hilo.

### Cuotas y abuso
- Toda llamada de IA pasa por `consume_credit()`: chequea plan y límites y descuenta de forma atómica.
- Límites en la tabla `plan_limits`, ajustables sin publicar versión. Las chispas extra de free se ganan (3 conceptos guardados dan 1, hasta 2 por día) y la regla vive en la misma tabla.
- Invitados: plan `guest`, deducido de la sesión anónima, con límites propios y bajos (provisorios: 10 capturas por día y nada de IA) hasta que el prototipo defina qué pueden hacer.
- Si una operación de IA falla después de descontar, se devuelve el crédito.
- Tope de gasto diario por usuario en dólares.
- App Attest (iOS) y Play Integrity (Android) en los endpoints de IA.
- Moderación de entrada y salida; reporte de contenido generado por IA desde la app (requisito de Play).
- Gateway con reintentos, backoff y modelo de respaldo.
- Cupos nuevos (decidido 2026-12-31, auditoría): `aim_change` 3 por día en todos los planes (cambiar la mira siempre se guarda; rehacer el gancho del día cuesta un cupo y sin cupo el gancho nuevo llega mañana); `first_retry` 2 de por vida, atómico con `claim_first_retry()`; `concept_edit` 30 por día para editar el principio de un hallazgo (recalcula el embedding en el servidor).

### Calidad
Set de evaluación de 100 pares de conceptos por perfil, puntuados a mano en "sorprende" y "sirve" (1 a 5). Cada cambio de prompt o de modelo corre contra ese set. Objetivo: promedio de 3,5 o más.

## 6. Datos: qué se guarda

**Se guarda:** dominio, título, tesis, principio, embedding (con su modelo), tipo de fuente, URL y título de la fuente, fragmento subrayado (≤ 500 caracteres), texto crudo por 30 días y referencia a la foto en el teléfono del usuario.

**No se guarda:** audios, PDFs, videos ni páginas completas. Se procesan en un almacenamiento temporal y se borran apenas se extrae el concepto. Las imágenes quedan en el teléfono; sincronizarlas con miniaturas podría ser una función Pro futura.

Ventajas: almacenamiento casi nulo, privacidad ("no guardamos tus archivos") y menos riesgo de derechos de autor.

El esquema completo está en las migraciones de `backend/supabase/migrations/`.

## 7. Arquitectura

| Capa | Elección |
|---|---|
| iOS | Swift 6, SwiftUI, Observation, SwiftData como caché, paquetes SPM (LumbreDesign, LumbreCore, uno por feature), Share Extension, Widget, App Intents. Mínimo: iOS actual y las dos anteriores |
| Android | Kotlin, Compose, Material 3, MVVM + flujo unidireccional, Coroutines/Flow, Hilt, Room + WorkManager, módulos Gradle por capa y feature, Baseline Profiles. minSdk 28 |
| Backend | Supabase: Postgres + pgvector + RLS, Auth (Apple, Google, email e invitado anónimo), Edge Functions, pg_cron + pgmq, Storage temporal. Tres entornos (dev, staging, prod) |
| IA | Claude Haiku 4.5, Sonnet 5 y Batches API; un modelo de embeddings multilingüe único |
| Pagos | RevenueCat sobre StoreKit 2 y Play Billing, entitlement "pro" |
| Observabilidad | Sentry, PostHog en la nube de la UE (analytics, feature flags, experimentos), tabla `llm_calls` con tablero de costos y alertas |
| Contrato | OpenAPI, del que se generan los clientes Swift y Kotlin |
| Tokens de diseño | `tokens.json` como fuente única, exportado a Swift y Kotlin en cada build |

Las apps son clientes finos: ninguna clave de IA vive en el binario. Kotlin Multiplatform queda como opción solo si la lógica de cliente crece.

## 8. Precios

| | Free | Pro |
|---|---|---|
| Precio | US$ 0 | US$ 6,99/mes o US$ 49,99/año (7 días de prueba en el anual) |
| Captura | Texto y voz ilimitados; adjuntos con tu frase | Todo, con conceptualización automática |
| Conceptualización automática | 3–5 pruebas por mes | Uso justo: 300/mes |
| Chispas | 1 por día + hasta 2 ganadas | Hasta 10 por día, con modos elegir y problema |
| Red (neuronas guardadas) | Ilimitada | Ilimitada |
| Planificador | 1 prueba de unos 10 mensajes (desde el 2026-12-30) | 300 mensajes/mes (60 de plan profundo) |
| Circuitos | 1 | Ilimitados |
| Export | Markdown | Markdown, Notion, Linear, GitHub |

- Precios regionales por país en App Store Connect y Google Play: en Argentina y LATAM, un nivel bastante más bajo que en EE. UU.
- Precios de API de referencia (septiembre de 2026): Haiku 4.5 US$ 1/5 y Sonnet 5 US$ 2/10 por millón de tokens de entrada/salida; Batches API 50% menos; lecturas de caché al 10%. Verificar antes de cerrar números.

### Costos por operación
| Operación | Costo aprox. |
|---|---|
| Chispa diaria (batch) | US$ 0,002 |
| Chispa extra (tiempo real) | US$ 0,004 |
| Conceptualizar texto largo | US$ 0,002 |
| Conceptualizar link | US$ 0,006 |
| Conceptualizar imagen | < US$ 0,003 |
| Embedding | menos de una milésima de centavo |
| Buscar pares | US$ 0 (SQL) |
| Mensaje rápido del planificador | US$ 0,005 |
| Plan profundo | US$ 0,013 |

### Economía por usuario
- Free típico: ≈ US$ 0,06–0,08 por mes (casi todo es la chispa diaria).
- Pro típico: ≈ US$ 1,20 por mes. Pro al tope de uso justo: ≈ US$ 3,50.
- Ingreso neto por Pro, con la comisión del 15%: US$ 5,94 por mes (mensual) o US$ 3,54 (anual).
- Con 1.000 usuarios free (≈ US$ 70/mes de IA), unos 20 Pro cubren su costo.
- Costos fijos: Apple Developer US$ 99/año, Google Play US$ 25 una vez, Supabase Pro, dominio, email.
- Esto es orientativo: la forma de cobrar desde Argentina, la entidad que publica y los impuestos hay que confirmarlos con un contador.

## 9. Plan de trabajo

Supuesto: 1 dev, unas 20 horas por semana. Cada fase tiene un criterio de salida; si no se cumple, no se avanza.

| Fase | Semanas | Qué | Salida |
|---|---|---|---|
| 0. Validar | 1–2 | 12 entrevistas, búsqueda de marca de Lumbre, landing con waitlist y demo web, cuentas (Apple con D-U-N-S si es organización, Google, Supabase, Anthropic, RevenueCat, PostHog, Sentry), métrica norte | Lumbre confirmado, 150+ en waitlist, 3 dolores repetidos |
| 1. Diseño | 2–4 | Design system en Figma, logo final y exportes, prototipo navegable del loop en ambas plataformas, test con 5 personas, reveal de 900 ms, copy en español e inglés | 4 de 5 completan onboarding y guardan una idea |
| 2. Backend e IA | 3–6 | Esquema, RLS, auth, Edge Functions, `consume_credit()`, `plan_limits`, `llm_calls`, lista de dominios, prompts versionados, set de evaluación, batch nocturno, OpenAPI | Evaluación ≥ 3,5; chispa < US$ 0,005 |
| 3. iOS | 5–11 | Todas las pantallas, Share Extension, widget, App Intents, push, RevenueCat, analytics, accesibilidad, borrado de cuenta | Loop completo en TestFlight interno, sin crashes en 7 días |
| 4. Beta iOS | 10–12 | TestFlight con 50–100 de la waitlist, encuesta y llamadas, iterar prompts y onboarding | D7 ≥ 15%; si D7 < 10%, se frena Android |
| 5. Android | 11–17 | Paridad con Material 3, share intent, Glance, cola offline, pruebas en gama media, prueba cerrada de 12+ testers por 14 días | Paridad y arranque < 1,5 s en gama media |
| 6. Endurecer | 13–15 | Revisión de seguridad, prueba de carga del batch (10x), términos y privacidad, consentimiento para IA de terceros, fichas de tienda | Checklist de deploy completo |
| 7. Lanzamiento iOS | 15–16 | Revisión de App Store, lanzamiento por fases de 7 días, Product Hunt, email a la waitlist | Crash-free > 99,5% |
| 8. Lanzamiento Android | 18–19 | Rollout 10% → 50% → 100% | ANR y crashes bajo los umbrales de Play Vitals |
| 9. Operar | Continuo | Versión cada 2 semanas, 1.1 a los 45 días, experimentos, revisión mensual de costos | Conversión a Pro ≥ 3% a los 90 días |

## 10. Checklists de deploy

**App Store**
- Sign in with Apple si se ofrece Google.
- Suscripciones con descripción, precio, período y cómo cancelar en el paywall; restaurar compras visible.
- Consentimiento explícito antes de enviar datos personales a una IA de terceros, y la IA nombrada en la política de privacidad.
- Borrado de cuenta en la app; privacy manifest y etiquetas de privacidad.
- Cuenta de prueba con Pro para el revisor y notas de revisión.
- Small Business Program pedido antes de facturar; postular la app para featuring.

**Google Play**
- Prueba cerrada de 12+ testers por 14 días (cuentas personales nuevas).
- Target SDK exigido en la fecha de subida.
- Data safety coherente con la política de privacidad.
- Reporte de contenido generado por IA desde la app.
- Permisos justificados (micrófono, cámara, notificaciones).
- Borrado de cuenta en la app y por web.
- App Bundle con Play App Signing; rollout escalonado con Android Vitals.

## 11. Buenas prácticas
- Monorepo con `/ios`, `/android`, `/backend`, `/design`, `/web` y `/docs`.
- CI con GitHub Actions (lint, tests, build en cada PR) y fastlane para TestFlight y Play.
- Feature flags en PostHog para todo lo nuevo.
- RLS con tests automáticos de "usuario A no ve datos de B".
- Tokens de sesión en Keychain y almacenamiento cifrado de Android.
- Logs sin contenido de notas.
- String Catalogs (iOS) y strings.xml (Android) desde el día uno.
- VoiceOver, TalkBack, Dynamic Type hasta el máximo y Reducir movimiento respetado.
- Ley 25.326 en Argentina y GDPR si se vende en la UE: revisar con abogado.

## 12. Marketing
- **Posicionamiento:** "El método para tener ideas, en tu bolsillo." Primero devs indie y creadores hispanohablantes, después inglés. Competir en generar ideas, no en guardar notas.
- **Pre-lanzamiento:** build in public en X, LinkedIn, TikTok y Reels; serie diaria "chispa del día"; demo web como imán de emails; waitlist con referidos. Meta: 1.000 personas.
- **Lanzamiento iOS:** Product Hunt, Indie Hackers, r/SideProject, comunidades dev de LATAM, newsletters de creadores, códigos de oferta para 20 creadores. Meta: 2.000 descargas la primera semana.
- **Lanzamiento Android:** foco LATAM con creadores regionales y prensa tech.
- **Crecimiento:** tarjeta para compartir en cada chispa, referidos con una semana de Pro para ambos, pedido de reseña después de la tercera idea guardada, alianzas con cursos y bootcamps.
- **ASO:** ideas, creatividad, lluvia de ideas, brainstorming, segundo cerebro, notas con IA, inspiración. Capturas que muestren el choque.
- **Pago:** Apple Search Ads y Meta solo con conversión ≥ 3% y LTV conocido.

## 13. Métricas
| Métrica | Objetivo inicial |
|---|---|
| Norte: ideas guardadas por usuario activo semanal (activo: en la semana agregó algo a la bóveda o vio al menos una chispa; ver `docs/analytics.md`) | ≥ 2 |
| Activación: guarda su primera chispa en 24 h | ≥ 40% |
| Llega a la primera chispa en el onboarding | ≥ 75% |
| Acepta notificaciones | ≥ 55% |
| Retención D1 / D7 / D30 | 35% / 15% / 8% |
| Inicia la prueba de Pro | ≥ 8% de activos |
| Prueba a pago | ≥ 40% |
| Chispas con "No me sirve" | ≤ 25% |
| Ideas con plan que el usuario dice haber llevado a la práctica (desde el 2026-12-30, ver paso 102) | A definir con la beta |
| Costo de IA por usuario activo mensual | ≤ US$ 0,15 |

## 14. Riesgos
| Riesgo | Qué hacer |
|---|---|
| Marca de Lumbre sin verificar | Búsqueda con abogado en la fase 0; Espurna o Hirameki como alternativas |
| Chispas genéricas | Set de evaluación, principio subyacente, banda de distancia, ideas semilla, concepto invitado |
| Costos de IA | `plan_limits`, batch, caché, Haiku por defecto, tope diario en dólares |
| App de notas que muere | Push diaria, widget, resumen semanal, tarjeta para compartir |
| Contenido inaccesible (muros, logins) | Usar lo que llega en la captura, nivel de confianza, caída a "¿Qué idea te deja esto?" |
| Rechazo en tienda | Checklists de deploy, cuenta demo, notas de revisión |
| Tiempo personal | Lista de recorte, un foco por semana, Claude Code para el trabajo espejo entre apps |
| Dependencia de un proveedor | Gateway con modelo de respaldo y prompts desacoplados |

## 15. Pendientes
- [ ] Búsqueda de marca de Lumbre con abogado.
- [x] Wordmark pasado a curvas con Fraunces; exportes de ícono (iOS claro/dark/tinted, Android adaptive/monochrome, Google Play). Hecho el 2026-10-13 con la neurona.
- [ ] Test del ícono solo (sin wordmark) con 5 personas: qué ven.
- [x] Lista cerrada de dominios con descripción de cada uno para los embeddings (25, el 28/9/2026).
- [ ] Elegir el modelo de embeddings multilingüe.
- [ ] Prompt de conceptualización y set de evaluación de 100 pares.
- [ ] Biblioteca de conceptos invitados por perfil.
- [ ] Confirmar con contador cómo cobrar y quién publica en las tiendas.
