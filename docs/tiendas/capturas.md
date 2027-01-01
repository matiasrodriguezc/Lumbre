# Guion de las capturas

Paso 66 (MAT-297). Qué muestra cada captura y qué dice. Las imágenes se hacen aparte (iOS en el paso 66 con el simulador; Android en el paso 86). Regla de plan.md §12: **las capturas muestran el choque, no la lista.** La primera tiene que explicar la app sola, porque en la búsqueda se ven dos o tres.

## Formato

- **iOS:** 6,9" (1320×2868) obligatoria; Apple escala al resto. Hasta 10 por idioma; usamos 8.
- **Android:** 1080×1920 o mayor, mínimo 4; usamos las mismas 8 adaptadas a Material.
- **Composición:** fondo `gray` (tema de marca), arriba el escenario (ver abajo) o nada, título en Fraunces 600 arriba de la pantalla y el teléfono abajo ocupando ~70%. Sin marcos de dispositivo de colores. Un solo rosa por captura: el nudo de la horquilla o el ojo del cuervo, y siempre en la pantalla, nunca en el escenario.
- **Datos:** la cuenta demo con los hallazgos de `chispas-del-dia.md` (son genéricos, se entienden en los dos idiomas y no tienen datos de nadie). Nada de "Lorem ipsum" ni de nombres reales.
- **Idioma:** un set en español (es-MX, copiado a es-ES y es-419) y uno en inglés. La UI de la captura, en el mismo idioma que el título.

## Escenario: dirección de arte

Sale de cómo construyen mundo las marcas de lujo silencioso (Bottega Veneta, Brunello Cucinelli, Loro Piana, The Row): no muestran el producto solo, lo ponen en el mundo de una persona y ese lugar dice "vos sos esta persona". Para Lumbre, esa persona es **alguien curioso que junta hallazgos** y se fija en las cosas donde aparecen (leyendo, caminando, en un museo, en la cocina). El mundo de la marca alrededor es **el monte del cuervo**: la araucaria y el pandano de Nueva Caledonia. The Row muestra casi siempre fondos lisos y un solo escenario que se repite, y esa contención también es parte del mensaje.

- **Siempre un escenario o gris liso.** Cada captura tiene arriba, antes del título, una de tres cosas: un lugar, el monte o nada. Nunca el teléfono flotando sobre un degradé, manchas de color ni fondos de "tecnología".
- **El mundo de una sola persona.** Los lugares son naturalezas muertas sin personas ni caras: un libro abierto, un banco en una esquina, una pared de museo, una mesada. Lo único en tinta es la señal de marca (la ramita del hallazgo o la pluma); todo lo demás, en grises. Sin rosa en el escenario: el rosa es de la pantalla.
- **Un lugar solo en la primera.** La primera captura presenta a la persona (el lugar de lectura); después vuelve el gris. El monte es el único escenario que se repite, como el de The Row.
- **El monte es paisaje.** La araucaria de Nueva Caledonia no es un dato del cuervo (`design/exploraciones/universo-cuervo/investigacion.md`, "Del lugar, no del cuervo"); en el texto de las capturas no se le atribuye nada al cuervo.
- **Las piezas** salen de `web/scripts/escenas.py` (el mismo facetado orgánico de `design/system/identidad/generar.py`) y se guardan en `web/assets/img/`: `escena-monte.svg` y `lugar-lectura.svg`, `lugar-calle.svg`, `lugar-museo.svg`, `lugar-cocina.svg`. La web usa las mismas. `design/tiendas/plantilla.html` elige el escenario de cada captura con `ESCENARIOS`.

| # | Captura | Escenario |
|---|---|---|
| 1 | Reveal del gancho | Lugar: leyendo (un libro abierto, un lápiz y una ramita entre las hojas), alineado con el título |
| 2 | Hoy | El monte: la franja con la araucaria y el pandano, que se desvanece antes del título |
| 3 | Capturar | Gris liso |
| 4 | Conceptualización | Gris liso |
| 5 | Colección con búsqueda | El monte |
| 6 | Planificador | Gris liso |
| 7 | Tarjeta para compartir | Gris liso (la tarjeta ya trae la rama) |
| 8 | Proyecto en la mira | El monte (todavía no está en la plantilla, que arma 7) |

Los otros tres lugares (la calle, el museo y la cocina) quedan para la web y para variantes A/B de la primera captura; no se suman a las demás para no cargar el set.

## Las 8 capturas

| # | Pantalla | Qué se ve | Título es | Título en |
|---|---|---|---|---|
| 1 | **Reveal del gancho** (modal) | El momento del gancho congelado en el final del reveal: los dos hallazgos arriba ("Semáforos en onda verde" · Ingeniería y "Code review" · Tecnología), la horquilla en el medio (el gancho tallado, con el rosa en el nudo) y el título "Revisiones en onda verde" con su texto. Fondo desenfocado | Dos ideas se juntan. Sale un gancho. | Two ideas meet. A hook takes shape. |
| 2 | **Hoy** | El gancho del día ya revelado, con el contador ("Te queda 1 gancho hoy") y las ramitas caídas de fondo | Un gancho nuevo cada mañana | A new hook every morning |
| 3 | **Capturar** (sheet) desde Safari con Compartir | La sheet de Capturar con un link y el fragmento subrayado, y el botón "Guardar hallazgo" | Guardá lo que te inspira, desde cualquier app | Save what inspires you, from any app |
| 4 | **Conceptualización** (revisión del hallazgo) | Un link largo convertido en hallazgo: título, tesis y principio, con el dominio | Cada cosa que guardás, en una idea de una línea | Everything you save, in one line |
| 5 | **Colección** con búsqueda | Búsqueda "cosas que se ordenan solas" y el resultado de hormigas y feromonas arriba (búsqueda por significado, no por palabras) | Encontrá ideas por lo que significan | Find ideas by what they mean |
| 6 | **Planificador** (Pro) | La síntesis final: el sueño en una frase y el plan en cinco pasos con el de esta semana marcado | Del gancho a un plan para esta semana | From hook to a plan for this week |
| 7 | **Tarjeta para compartir** | La tarjeta vertical del gancho, como se ve en una historia | Compartí tus ganchos | Share your hooks |
| 8 | **Proyecto en la mira** (propuesta del 2026-12-31) | Un proyecto con su problema en palabras de la persona, el gancho del día para ese problema y "Estoy trabado" a mano | Un gancho por día para tu problema | A hook a day for your problem |

Las capturas de iOS hechas el 17/10 muestran la neurona y la Red: hay que rehacerlas con el cuervo (paso 94b). Por qué este orden: 1 y 2 venden lo único que hace Lumbre (el choque y el hábito diario); 3 y 4 sacan la objeción "otra app de notas más"; 5 a 8 son profundidad para quien sigue mirando.

**Lo que no va:** la lista de la Colección como primera captura, el paywall, el onboarding, pantallas vacías, la palabra "IA" en los títulos.

## Fotos reales (cuando haya presupuesto)

Lista de tomas para reemplazar los lugares dibujados por foto, con la misma regla: una persona, su mundo, mucho espacio vacío.

- **Una sola persona** en todo el set, siempre la misma, de espaldas, de perfil o desde las manos para abajo; la cara no es el tema. Nada de grupos ni de modelos mirando a cámara.
- **Luz natural**, de ventana o de calle, de mañana temprano (el gancho llega a la mañana). Sin flash ni luz de estudio.
- **Los lugares:** (1) leyendo en un sillón o en una mesa, con un libro abierto y un lápiz; (2) una esquina de la ciudad, en un banco junto a un farol; (3) un museo, frente a una sola obra, con un banco en la sala; (4) la cocina, en una mesada con frascos; (5) un taller o una mesa de trabajo con herramientas de mano.
- **El teléfono, usado con naturalidad:** en la mano mientras guarda algo, apoyado boca arriba al lado del libro, en el bolsillo. Nunca sostenido hacia la cámara ni flotando, y sin pantallas encendidas inventadas: si la pantalla se ve, es una captura real de Lumbre.
- **La señal de marca:** en cada foto, una ramita o una pluma en algún lugar de la escena (entre las hojas, en el banco, en el frasco), sin señalarla.
- **Vestuario apagado:** grises, negro, crudo, lana, lino. Sin estampas, sin rosa (el rosa es del ojo del cuervo) y sin colores fuertes.
- **Sin logos** de ropa, libros, comercios ni dispositivos (tapar la manzana del teléfono o elegir ángulos donde no se vea).
- **Mucho espacio vacío:** la persona y el objeto ocupan menos de un tercio del cuadro; el resto es pared, piso o cielo, para poner el título encima sin tapar nada.
- **Formato:** vertical 1320×2868 para App Store y 1080×1920 para Play, más una horizontal 1200×630 para la web y el `og:image`. Retoque mínimo, sin filtros; en gris y negro si el color distrae.

## Video de vista previa (opcional, después)

15 a 25 segundos, sin audio necesario: capturar una nota desde Safari (3 s) → el hallazgo conceptualizado (3 s) → a la mañana, la push (2 s) → el reveal completo a velocidad real (5 s) → el gancho en Hoy (3 s) → placa "Un gancho nuevo cada mañana" (3 s). Grabado del simulador en 6,9".

## Textos alternativos para pruebas A/B (Product Page Optimization, después del lanzamiento)

- Captura 1, variante B: "Tus notas viejas tienen ideas nuevas" / "Your old notes hold new ideas".
- Captura 2, variante B: "Ni obvio ni disparatado: el gancho justo para vos" / "Not obvious, not random: the right hook for you".
