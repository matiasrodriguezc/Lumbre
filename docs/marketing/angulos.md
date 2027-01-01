# Manual de ángulos y anuncios

Qué decir de Lumbre, a quién, con qué imagen y cómo saber si funcionó. Sale de cuatro fuentes procesadas en `docs/diseno-app.md`: la entrevista a Levi Knox sobre los ángulos de Ultra (K1 a K6), el video de la fórmula de anuncios premium (F1 a F3), el de exclusividad, identidad e historia (E1 a E7) y el del ADN visual y los squads (G1 a G6). Todo es propuesta de marketing: lo que toca la app o el posicionamiento lo decide el usuario.

Reglas que mandan sobre todo lo de abajo:
- **No prometer ciencia que no hay** (D33, `design/system/README.md`). Ni cifras sin fuente, ni "está comprobado", ni dopamina. Si un anuncio explica por qué algo funciona, dice de dónde sale: un estudio, la práctica de alguien o una apuesta nuestra.
- **Voz de la marca.** Rioplatense con voseo, directo y cálido; en inglés, el mismo tono. Vocabulario de la interfaz: hallazgo, Colección, Proyectos, gancho y "hacer gancho" (en inglés *discovery*, *Collection*, *Projects*, *hook*, *Make the hook*; nunca *hook up*). Sin emoji y con la palabra "IA" poco.
- **Del cuervo, solo lo que tiene fuente** (`design/exploraciones/universo-cuervo/investigacion.md`). Nada de "junta cosas brillantes", "hace fuego", "planifica como un humano" ni "los padres le enseñan".
- **Honestidad sobre la IA.** Lumbre usa Claude para conceptualizar y hacer los ganchos. Ningún anuncio dice o sugiere que no hay IA: lo que la distingue es la materia prima (lo que guardaste vos) y el cruce, no la ausencia de un modelo.

---

## 1. Nuestro "tostado"

En 1917 Lucky Strike dijo "It's toasted": todos los tabacos se tostaban, pero nadie lo había dicho. El ángulo exclusivo no es escasez: es una verdad del producto que nadie reclamó (E1). La de Lumbre:

> **Las ideas salen de lo que guardaste vos.** No de internet, no de una lista de tendencias, no de una pregunta en blanco a un chatbot: de dos cosas que vos elegiste guardar, de mundos que no se tocan.

Es cierto por construcción (los dos hallazgos del gancho son siempre de tu Colección) y ninguna app de notas ni generador de ideas lo dice así. Líneas para usarlo, honestas:

| es | en |
|---|---|
| Las ideas nuevas ya están en lo que guardaste. | Your next idea is already in what you saved. |
| Un generador de ideas que arranca por lo tuyo. | An idea generator that starts from yours. |
| Cada gancho sale de dos cosas que elegiste vos. | Every hook comes from two things you chose. |
| Lo que guardás no se archiva: se cruza. | What you save doesn't get filed away. It gets connected. |

**Candidata a frase de posicionamiento.** Hoy conviven cuatro (auditoría, G13; opciones en `docs/tiendas/fichas.md`). Esta se suma como quinta candidata, cercana a la opción A de la ficha ("Ideas nuevas con lo que guardás"). La decisión sigue siendo del usuario; mientras tanto, la web y los anuncios usan "Donde tus ideas hacen gancho" al pie.

---

## 2. Qué reemplaza Lumbre y dónde (*core three*)

La fórmula de Knox (K2): **lo que la persona usa hoy** + **una situación concreta** + **por qué Lumbre es mejor ahí**. Un ángulo es una fila. Primero se encuentra el ángulo que funciona; después se multiplica en personas, formatos y ubicaciones. El `id` de cada fila es el que usan `design/anuncios/ganchos.json` y las páginas de `web/`.

| id | Lo que usa hoy | La situación | Por qué Lumbre es mejor ahí |
|---|---|---|---|
| `notas` | La app de notas del teléfono | Guardó cientos de frases, links e ideas sueltas y no volvió a abrir ninguna | No pide que las relea: cada mañana trae dos y las cruza. Importa las que ya tiene (Markdown, Obsidian, Apple Notes) |
| `pagina-en-blanco` | Una hoja en blanco o una lluvia de ideas | Tiene que proponer algo el lunes y arranca de cero | Arranca con dos hallazgos propios y una idea en una oración con un ejemplo; la hoja ya no está vacía |
| `scroll` | El feed de Instagram, TikTok o Pinterest | Busca inspiración scrolleando y termina viendo lo mismo que todos | La inspiración sale de lo que ya le llamó la atención; el algoritmo repite lo que te gusta, el cruce trae lo que no buscabas (P13) |
| `chatbot` | Pedirle ideas a un chatbot | Escribe "dame ideas para…" y recibe una lista que le serviría a cualquiera | La idea parte de dos cosas suyas y un principio que viaja de una a otra; la pregunta no empieza en blanco |
| `links` | Guardar links, marcadores y "leer más tarde" | Tiene carpetas de artículos y videos guardados que nunca abre | Cada link se vuelve un hallazgo de una línea, y lo guardado vuelve a aparecer en un gancho |
| `trabado` | Insistir solo, o preguntarle a la misma gente | Está trabado con un proyecto y todas las ideas le suenan a las de siempre | Con el proyecto en la mira, cada mañana cruza un hallazgo cercano al problema con uno lejano; "Estoy trabado" da otro gancho o una consigna para hoy |

### Líneas de anuncio por ángulo

La primera de cada fila es la que usa el generador (`angulos` en `design/anuncios/ganchos.json`).

**notas**
- Esa nota del teléfono que no volviste a abrir tiene una idea adentro. / *That note you never reopened has an idea in it.*
- Guardaste cientos de notas. Lumbre las junta de a dos. / *You've saved hundreds of notes. Lumbre puts them together, two at a time.*
- Tus notas viejas tienen ideas nuevas. / *Your old notes hold new ideas.* (también variante B de la captura 1)

**pagina-en-blanco**
- La próxima lluvia de ideas no arranca de cero. / *Your next brainstorm doesn't start from zero.*
- El lunes, en vez de una hoja en blanco, dos cosas que ya te interesaban. / *On Monday, instead of a blank page: two things you already cared about.*
- Empezá por una idea, no por un cursor que titila. / *Start with an idea, not a blinking cursor.*

**scroll**
- La inspiración que buscás scrolleando ya la guardaste. / *The inspiration you're scrolling for, you already saved.*
- El feed te muestra lo que ya te gusta. El cruce, lo que no buscabas. / *The feed shows you what you already like. A hook shows you what you weren't looking for.*
- Menos scroll, más gancho. / *Less scrolling, more hooks.*

**chatbot**
- La idea no sale de una pregunta en blanco: sale de dos cosas que guardaste vos. / *The idea doesn't come from a blank prompt: it comes from two things you saved.*
- Una lista de ideas le sirve a cualquiera. Un gancho con tus hallazgos, solo a vos. / *A list of ideas fits anyone. A hook made from your discoveries fits you.*

**links**
- Guardás links que nunca volvés a abrir. Acá se juntan. / *You save links you never reopen. Here they meet.*
- Tus marcadores, de a dos, cada mañana. / *Your bookmarks, two at a time, every morning.*

**trabado**
- ¿Trabado con tu proyecto? Juntá dos cosas que no tienen nada que ver. / *Stuck on your project? Put two unrelated things together.*
- Cuando todas las ideas suenan a las de siempre, traé una de otro mundo. / *When every idea sounds like the usual ones, bring one from another world.*
- Un gancho por día para tu problema. / *A hook a day for your problem.*

### Cómo se multiplica un ángulo

Cuando una fila funciona (ver §8), se multiplica sin cambiar el mensaje:
- **Personas:** los cuatro segmentos de §3 con la misma situación en sus palabras ("el guion del lunes", "la reunión de producto", "la tesis").
- **Formatos:** estático del generador (base y variantes de §5), video "5 razones" (§6), minidocumental (§7), carrusel de un gancho en tres pasos (hallazgo, hallazgo, gancho).
- **Ubicaciones:** feed 4:5, historias y Reels 9:16, y la página del ángulo en la web (§10).

---

## 3. Quién es la persona Lumbre

La identificación (E2): no se venden funciones, se muestra a alguien en quien la persona quiere reconocerse, y el producto es el puente.

**La persona Lumbre nota cosas y junta las que están lejos.** Subraya libros, guarda la frase de un podcast, se queda mirando cómo resolvieron algo en otro rubro. No espera la inspiración: la junta, como el cuervo de Nueva Caledonia, que no encuentra el gancho hecho sino que elige una horquilla y lo talla él (Hunt y Gray 2004; Klump et al. 2015). Sus ideas son suyas porque su material es suyo.

En las piezas se muestra así: una persona sola, de espaldas o desde las manos, en su lugar (leyendo, caminando, en un museo, en la cocina), con luz natural. Nunca alguien que "triunfa" ni cifras de productividad.

### Mapa por segmento

Nivel de conciencia: **1** no sabe que tiene el problema, **2** sabe del problema y no de soluciones, **3** conoce soluciones (notas, chatbots) y no a Lumbre, **4** conoce Lumbre.

| Segmento | Qué valora | Qué es "exclusivo" para ellos | Conciencia típica | Ángulo de entrada |
|---|---|---|---|---|
| **Creadores** (contenido, escritura, newsletters) | Voz propia, no repetirse, publicar seguido sin quemarse | Una idea que nadie más tiene porque sale de su archivo, no de la tendencia | 2: sufre el "¿qué subo?" y copia formatos | `scroll`, `pagina-en-blanco` |
| **Founders y producto** (emprendedores, devs indie, PM) | Resolver un problema concreto, velocidad, ideas que se puedan probar esta semana | Un atajo de pensamiento que la competencia no usa: traer soluciones de otros rubros | 3: usa chatbots y brainstorms, le suenan genéricos | `trabado`, `chatbot` |
| **Investigación y estudio** (tesistas, docentes, estudiantes) | Rigor, conexiones entre lecturas, no perder lo leído | Ver relaciones entre fuentes que nadie cruzó; su propio "segundo cerebro" que además propone | 2: tiene fichas y PDFs que no relee | `links`, `notas` |
| **Curiosos generalistas** (leen de todo, sin un proyecto fijo) | Aprender, el placer de una buena idea, la sorpresa | Entender los códigos: el oficio de las ideas, el cuervo real, de dónde sale una idea (ver `contenido-explicativo.md`) | 1: no sabe que sus notas pueden producir algo | `notas`, contenido explicativo antes que anuncios |

---

## 4. Vector y espectro

Un solo **vector de marketing**, el mismo en cada anuncio, y un **espectro** de lo que puede variar alrededor (E6). Si una pieza sale del espectro, no se publica aunque rinda.

**El vector:** *tus ideas nuevas salen de juntar lo que ya guardaste; Lumbre lo hace cada mañana, con calma.* Tres señales lo sostienen siempre: el gancho escrito como cruce de mundos ("A × B"), el cuervo y su horquilla con el rosa en el nudo, y la voz tranquila con voseo.

**Lo que puede variar (el espectro):**
- El ángulo (§2) y el segmento (§3).
- El gancho de ejemplo, que es la imagen nueva de cada anuncio.
- El formato: estático, "5 razones", minidocumental, carrusel, pieza explicativa.
- La variante de dirección de arte (§5): base, textura, escala o surreal.
- El escenario: gris liso, un lugar o el monte del cuervo.
- El tono dentro de la calma: más curioso, más práctico o más poético.

**Los no, explícitos:**
- Descuentos, "gratis por tiempo limitado", cupones en ráfaga (F1).
- Urgencia: cuentas regresivas, "últimos lugares", "solo hoy", cupos o stock inventados.
- Formatos falsos: podcast armado que simula una charla, expertos con guardapolvo, reseñas inventadas, cuentas que se hacen pasar por usuarios, capturas de notificaciones falsas.
- Visuales ruidosos: degradés, más de un rosa, rosa sobre gris o como texto, fondos de "tecnología", flechas y círculos rojos, caras de sorpresa.
- Promesas sin fuente (D33) y comparaciones con nombre de la competencia.
- Fuego en la ilustración, y todo lo del cuervo que no está en la investigación.

---

## 5. ADN visual y dirección de arte

### La fórmula premium aplicada a Lumbre

Tres pilares del video de anuncios premium (F1 a F3), traducidos a las reglas de la marca:
- **Espacio vacío.** Un solo protagonista por pieza: el gancho. Márgenes de 88 px en 1080 de ancho; el texto no pasa de un tercio del lienzo. Antes de sumar algo, probar si sacar otra cosa resuelve lo mismo ("Por qué se ve bien", `design/system/README.md`).
- **Tipografía editorial.** Fraunces 600 con SOFT 100 solo en el título del gancho (y WONK 1 ahí); la fuente del sistema para todo lo demás. Nada de tipografías de "anuncio".
- **Paleta de la contención.** Gris `#E3E3DF`, tinta `#0E0E10` y un solo rosa `#FF3EA5`, siempre apoyado en negro: el nudo de la horquilla o el ojo del cuervo. En los anuncios el punto del wordmark va en tinta, para que el nudo sea el único rosa (es la misma regla que las capturas de tienda).
- **Señales de entorno.** En fotos: materiales naturales (madera sin tratar, papel, lino, lana) y luz de mañana, de ventana o de calle. Nada sintético, nada de luz de estudio. La lista de tomas está en `docs/tiendas/capturas.md`, "Fotos reales".
- **Restricción de conducta.** Sin descuentos ni urgencia (§4). La marca no persigue: coincide con "volver sin culpa".

### El hilo conductor (G1)

Lo que **nunca cambia**, en ningún anuncio ni drop del año:
- El cuervo que talla, la ramita (el hallazgo) y la pluma (escribir). Dibujados en el facetado orgánico de `design/system/identidad/`, sin rediseñarlos.
- Gris, tinta y un solo rosa, en el nudo o en el ojo, sobre negro.
- El encuadre: la línea del ángulo arriba a la izquierda, el protagonista en el medio con aire alrededor, el gancho en Fraunces abajo y el cuervo con el wordmark en el pie, a la izquierda.
- La luz: pareja y de mañana en las fotos; plana, sin sombras ni brillos, en la ilustración.

### Los drops mensuales

"Lo que juntó el cuervo" (L3) sale una vez por mes y funciona como drop (E4): fecha fija, voz propia y un set de piezas. Cada mes **varía dentro del sistema**:
- **Un material**, el de la temporada: la pluma, la corteza, la hoja de pandano, la madera pelada. Define la variante de textura del mes.
- **Un lugar** de los cuatro (lectura, calle, museo, cocina) o el monte, para el escenario.
- **Un tema** para los ganchos del mes (por ejemplo, "oficios", "ciudades", "cocina").

Lo que no varía es lo de arriba. El rosa no se vuelve "el color del mes" ni se suma un segundo color: la temporada se nota en el material y en el lugar, no en la paleta. Sin faltante fabricado: el drop tiene ritmo, no cupo.

### El ABC de la dirección de arte (G4), en el generador

`design/anuncios/generar.py --variante` arma tres variantes donde la ilustración manda y el gancho va abajo, más chico:

| Variante | Qué muestra | Para qué |
|---|---|---|
| `textura` | El gancho tallado de muy cerca: el mango y la otra ramita con corteza, el gancho en madera pelada con su veta, el rosa en el nudo | Lo sensorial: una textura que casi se toca. La única textura permitida es de líneas finas en grises; nunca degradé ni brillo |
| `escala` | El gancho enorme, parado sobre la mesa al lado de una taza y un teléfono chiquitos | Proporción y escala: la herramienta del cuervo como objeto de la vida diaria |
| `surreal` | De la costura de un cuaderno abierto crece una ramita, se abre en horquilla y una punta se curva en gancho | Un toque de surrealismo: lo que guardaste, brotando. Va bien con `notas` y `links` |

Las tres siguen el hilo conductor: grises, tinta y el rosa solo en el nudo. Muestras en `design/anuncios/salida/` (las que terminan en `-textura`, `-escala` y `-surreal`).

### Checklist para auditar un anuncio

Se revisa antes de publicar, orgánico o pago. Un "no" en las primeras seis frena la pieza.

1. ¿Tiene un solo protagonista y el resto es aire?
2. ¿Hay como mucho un rosa, y está sobre negro (nudo u ojo)? ¿Ningún texto es rosa?
3. ¿Fraunces solo en el título, y a 20 px o más en el tamaño final?
4. ¿Cada afirmación es cierta hoy en la app y, si explica por qué, dice de dónde sale (D33)?
5. ¿Sin descuento, urgencia, cupo, cuenta regresiva ni formato falso?
6. ¿Lo que dice del cuervo está en la investigación con fuente?
7. ¿El gancho está escrito como en la app: la idea en una oración y un ejemplo ("Por ejemplo, …")?
8. ¿Usa el vocabulario de la interfaz (hallazgo, gancho, Colección, Proyectos) y no "neurona", "chispa" ni "hook up"?
9. ¿Se entiende sin sonido y en cinco segundos?
10. ¿El texto queda fuera de las zonas que tapa la red (arriba 260 px y abajo 380 px en 9:16)?
11. ¿Lleva al lugar correcto: la página del ángulo con su `utm_campaign` (§10)?
12. Si aparece una persona o su gancho, ¿tenemos su permiso por escrito?

`generar.py --revisar` cubre una parte (largos, ejemplo, emoji y palabras prohibidas); el resto es a ojo.

---

## 6. Guiones "5 razones"

Formato de Knox: cinco razones cortas, cada una una imagen. De 20 a 45 segundos, como cabeza parlante (el fundador o un creador) o solo texto en pantalla sobre las piezas del generador. Sin música que tape la voz; subtítulos siempre.

### Guion 1 · "5 razones para no borrar tus notas viejas" (`notas`, ~35 s)

| Tiempo | En pantalla | Voz |
|---|---|---|
| 0–3 s | La pantalla de notas del teléfono, larga, scrolleando | "Tengo más de cuatrocientas notas en el teléfono. Cinco razones para no borrarlas." (el número, el de quien habla) |
| 3–9 s | **1.** Una frase subrayada en un libro | "Una: cada nota es algo que te llamó la atención. Eso ya es criterio." |
| 9–15 s | **2.** Dos notas que no tienen nada que ver, lado a lado | "Dos: las ideas nuevas casi nunca son nuevas del todo. Son dos viejas que se cruzan. Lo dijo James Webb Young en 1940." |
| 15–21 s | **3.** Una nota de hace un año | "Tres: lo que anotaste hace un año se lee distinto hoy." |
| 21–27 s | **4.** El reveal del gancho | "Cuatro: Lumbre junta dos de tus notas de mundos distintos y te da una idea, cada mañana." |
| 27–35 s | **5.** La Colección | "Y cinco: no tenés que releerlas. Vuelven solas, de a dos. Lumbre. Anotate en la fila." |

### Guion 2 · "5 razones para dejar de buscar ideas scrolleando" (`scroll`, creadores, ~40 s)

| Tiempo | En pantalla | Voz |
|---|---|---|
| 0–3 s | Un dedo scrolleando un feed, rápido | "Si buscás ideas para publicar scrolleando, cinco razones para probar otra cosa." |
| 3–10 s | **1.** Tres posts casi iguales | "Una: el feed te muestra lo que ya te gusta. Por eso todo se parece." |
| 10–17 s | **2.** La carpeta de "guardados" | "Dos: lo que te sirve ya lo guardaste. Está ahí, sin usar." |
| 17–24 s | **3.** Un hallazgo de música y uno de contenido, con la horquilla | "Tres: la idea que nadie tiene sale de juntar dos cosas que nadie junta. Jazz y posts, por ejemplo." |
| 24–32 s | **4.** El gancho "Posts con silencio" | "Cuatro: así sale 'Posts con silencio': dejar un hueco a propósito para que los comentarios lo completen." |
| 32–40 s | **5.** El cuervo tallando el gancho | "Y cinco: Lumbre lo hace cada mañana con lo tuyo. Sin tendencias. El link está en la bio." |

### Guion 3 · "5 razones por las que tu próxima idea viene de otro rubro" (`trabado`, founders, ~40 s)

| Tiempo | En pantalla | Voz |
|---|---|---|
| 0–3 s | Una pizarra con las mismas tres ideas tachadas | "Si en cada reunión salen las mismas tres ideas, cinco razones para buscar afuera." |
| 3–10 s | **1.** Un liquen en una roca | "Una: otros mundos ya resolvieron tu problema con otras palabras." |
| 10–17 s | **2.** Dos comercios de la misma cuadra | "Dos: mirar tu rubro te da lo que ya hace tu rubro." |
| 17–25 s | **3.** El gancho "Comercios liquen" | "Tres: un liquen es un hongo y un alga que solos no viven en la roca. Dos negocios de la cuadra, tampoco: una tarjeta de sellos compartida." |
| 25–32 s | **4.** Un proyecto en la mira | "Cuatro: en Lumbre escribís tu problema y cada mañana te llega un gancho para ese problema." |
| 32–40 s | **5.** "Estoy trabado" | "Y cinco: cuando te trabás, tocás 'Estoy trabado' y te da otro. Lumbre. Anotate en la fila." |

### Variante · los beneficios antes que el producto (~35 s)

Se vende la práctica durante casi todo el video y el producto aparece recién al final, cuando la persona ya quiere hacerlo.

| Tiempo | En pantalla | Voz |
|---|---|---|
| 0–4 s | Un cuaderno y una taza, luz de mañana | "Hay un método para tener ideas que usa gente que escribe, diseña y arma negocios." |
| 4–12 s | Dos notas escritas a mano | "Agarrás dos cosas que te llamaron la atención, de mundos que no se tocan: una de cocina y una de tu trabajo." |
| 12–20 s | Una flecha a lápiz de una a la otra | "Buscás el principio de una, la idea de fondo, y lo llevás a la otra." |
| 20–27 s | La idea escrita en una línea | "Lo escribís en una oración, con un ejemplo. Y lo dejás descansar hasta mañana." |
| 27–35 s | Recién acá, el reveal del gancho en el teléfono | "Lumbre hace ese cruce por vos, cada mañana, con lo que guardaste. Anotate en la fila." |

Sobre "James Webb Young, 1940": es *A Technique for Producing Ideas*; la tesis "una idea es una combinación nueva de elementos viejos" es suya (`docs/diseno-app.md`, P1). No sumarle cifras ni atribuirle otras frases.

---

## 7. Historias reales

Storytelling con gente real y con el fundador (E5). Nada de actores haciendo de usuarios.

### Minidocumentales de usuarios (15 a 30 s)

- **Qué son:** una persona real en su rutina (la docente que prepara la clase, el corredor que graba notas de voz, la diseñadora en el taller) cuenta un gancho que le sirvió y qué hizo con él. Cámara en mano o fija, luz natural, su lugar. El gancho aparece en pantalla tal cual salió.
- **Estructura:** dónde está y qué hace (5 s) → qué había guardado (5 s) → el gancho que le llegó (5 s) → qué hizo con él (5 a 10 s) → cierre con el cuervo y el wordmark (3 s).
- **A quién se le pide:** a quien contó un "¡Picó!" o respondió "¿Qué pasó?" y después aceptó que lo contactemos (ver §9). Nunca se busca a alguien por lo que escribió en sus notas.
- **Permiso:** por escrito, antes de grabar, con lo que se va a mostrar (qué hallazgos, qué gancho, su cara o no, su nombre o no) y dónde se va a publicar. Puede retirarlo cuando quiera y se baja el video. Si el gancho muestra hallazgos con datos de otros, se cambian o no se muestra.
- **Si hay pago o Pro gratis,** se dice en el video ("me dieron la app gratis"), como pide la ley en varios países y cada red.
- **Ritmo:** uno por mes, pegado al drop de "Lo que juntó el cuervo" cuando se pueda.

### El fundador, en público

La construcción en público ya tiene kit en `docs/build-in-public/` (calendario, plantillas y la serie del gancho del día). Lo que suma este manual:
- El fundador es el personaje recurrente (G5): por qué un cuervo, cómo se diseñó el reveal, qué gancho le sirvió esa semana, qué no funcionó y por qué.
- Sets que vuelven: el escritorio de trabajo, la caminata de la mañana, el cuaderno. Siempre los mismos, para que se reconozcan.
- Lo que no se cuenta: datos de usuarios (ni agregados chicos que permitan reconocer a alguien), vida privada, números que no sean propios.

---

## 8. Orgánico primero, después pago

Knox empieza por lo orgánico para encontrar los pilares del mensaje y recién después pauta (K6). `plan.md` §12 pone la condición para pagar: conversión ≥ 3 % y LTV conocido.

### Cuentas y cadencia

Las del calendario de build in public (`docs/build-in-public/calendario.md`): X todos los días hábiles, LinkedIn martes y jueves, TikTok y Reels lunes, miércoles y viernes, y 20 minutos por día respondiendo en cuentas de devs indie y creadores hispanos. Este manual agrega a esa grilla:
- **Una pieza de ángulo por semana** en Reels y TikTok (un guion de §6 o un estático del generador), rotando los seis ángulos de §2. En seis semanas, cada ángulo tuvo su prueba.
- **Una pieza explicativa por semana** (`docs/marketing/contenido-explicativo.md`).
- **El gancho del día** sigue igual; desde ahora sus imágenes salen del generador.

### Cómo leer las señales

De más fuerte a más débil, por pieza y agrupado por ángulo:
1. **Guardados y envíos por mensaje**: la persona lo quiere para después o para alguien. Es la señal de ángulo.
2. **Comentarios con palabras propias**: "me pasa", "yo hago esto con…", "¿cómo se llama la app?". Se copian tal cual (sin el usuario) en una planilla por ángulo: son las frases del próximo anuncio.
3. **Comentarios con un cruce propio** ("¿y si lo juntás con…?"): la persona ya está haciendo gancho.
4. **Altas en la fila** con la `utm_campaign` de esa pieza.
5. Me gusta y vistas: contexto, no decisión.

Un ángulo "ganó" lo orgánico cuando lidera guardados y comentarios con palabras propias durante dos rondas seguidas. Ese y el segundo pasan a pago.

### Cuándo pagar

- Con la app en la tienda y al menos un ángulo ganador en orgánico.
- Con conversión ≥ 3 % y LTV conocido (`plan.md` §12). Antes de eso, solo pruebas chicas para medir el costo por alta en la fila.
- Empezando por Meta (Instagram y Facebook) con los estáticos del generador y los videos de §6; Apple Search Ads cuando esté la ficha.

### Cómo probar un concepto creativo

Un **concepto** es un ángulo con un formato (por ejemplo, `trabado` en "5 razones"). Las imágenes son variaciones del concepto.
- **Un concepto por grupo de anuncios**, con 3 a 5 imágenes nuevas del generador (distintos ganchos del mismo ángulo). Así Meta tiene material fresco (K3) y se compara concepto contra concepto, no imagen contra imagen.
- **El mismo presupuesto y la misma audiencia amplia** para todos los conceptos de la ronda, y una sola cosa cambia entre ellos.
- **No juzgar antes de tiempo:** esperar a que cada concepto tenga unos miles de impresiones y algunas decenas de clics. Es una regla práctica nuestra, no un umbral con fuente: ajustarla con los primeros datos.
- **La referencia son los propios números.** Los promedios de la industria varían mucho y no se usan como meta. El primer concepto que se pauta es la línea de base; cada uno nuevo se compara contra ella.
- **Rotar las imágenes** del concepto ganador cuando la frecuencia sube y la tasa de gancho baja: no es el concepto el que se cansó, es la imagen.

### Métricas de historia, al lado de la conversión

Se optimiza por la historia, no solo por las altas (E7). Por concepto:

| Métrica | Qué es | Qué dice |
|---|---|---|
| **Tasa de gancho** (*hook rate*) | Reproducciones de 3 s / impresiones | Si la primera línea o imagen frena el scroll |
| **Retención del video** (*hold rate*) | Reproducciones de 15 s (o ThruPlay) / reproducciones de 3 s | Si la historia sostiene después del gancho |
| **CTR al link** | Clics al link / impresiones | Si la promesa da ganas de saber más |
| **Alta en la fila / instalación** | Altas con la `utm_campaign` del anuncio / clics | Si la página del ángulo cumple lo que el anuncio prometió |
| **Cohortes D7 y D30** | Retención en la app de quienes llegaron por cada ángulo (PostHog, por la campaña de origen) | Si el ángulo trae gente a la que Lumbre le sirve, no solo clics |
| **Conversión a Pro** | Pruebas y pagos por cohorte de ángulo | El resultado, mirado recién con las cuatro de arriba |

Un ángulo con buen CTR y mala D7 promete algo que la app no da: se corrige el anuncio, no la app.

---

## 9. Minar las palabras de la gente

El mensaje lo escriben los usuarios (K1): si varios dicen que Lumbre les sirvió para algo, ese algo es un ángulo. Siempre con consentimiento y nunca con el contenido de las notas.

**De dónde salen las palabras:**
- **"¿Qué pasó?"** (después de "Sí, hice algo") y **"¿Por qué?"** (después de "La dejo"). Son respuestas privadas del usuario. Lo que sí se puede usar sin pedir nada: conteos agregados de qué acciones ocurren (cuántos "Sí, hice algo" por campo, por ejemplo), sin texto. Para leer o citar lo que alguien escribió, hace falta que esa persona lo comparta.
- **"¡Picó!"** y su tarjeta para compartir: lo que la persona publica en sus redes ya es público, pero igual se le pregunta antes de reusarlo.
- **Reseñas de las tiendas:** se leen todas, se agrupan por situación ("me ayuda con el trabajo", "lo uso para escribir"), y para citar una en un anuncio se le escribe a la persona desde la respuesta de la tienda.
- **Entrevistas y la beta** (`docs/entrevistas/`): la fuente más rica. La guía ya pide permiso para grabar; sumar una pregunta al cierre: "¿Podemos usar esta frase tuya en la web o en un anuncio, sin tu nombre?".
- **Respuestas a los mails de la fila** y comentarios en redes (§8).

**Cómo pedir el permiso en la app (propuesta para decidir):** después de un "¡Picó!", una línea opcional y apagada por defecto, "¿Nos dejás contar tu historia? Te escribimos antes de publicar nada". Va detrás de un flag de PostHog, guarda solo el sí (no el texto) y lleva al contacto de §7. No está en `plan.md`: queda como propuesta.

**Reglas:**
- Nadie del equipo lee notas, hallazgos ni ganchos de usuarios para buscar frases. Los logs no tienen contenido de notas (CLAUDE.md).
- Se cita solo lo que la persona eligió compartir, con su permiso, y sin datos que la identifiquen salvo que pida aparecer.
- Lo que se aprende se anota como situación ("la reunión del lunes"), no como cita, mientras no haya permiso.

---

## 10. Páginas por ángulo

Cada ángulo fuerte tiene su página en `web/`, que hace leer la situación antes del formulario (K4): `notas.html`, `contenido.html` y `negocio.html`. Orden: la situación en palabras de la persona, cómo Lumbre la vuelve un gancho (con un gancho de ejemplo de ese campo), lo que hace la app y el bloque de la fila. El home no las enlaza; van detrás del flag `web_angles` de `web/assets/config.js`.

| Página | Ángulos que llevan ahí | Gancho de ejemplo |
|---|---|---|
| `notas.html` | `notas`, `links` | Notas palimpsesto |
| `contenido.html` | `scroll`, `pagina-en-blanco` (creadores) | Posts con silencio |
| `negocio.html` | `trabado`, `chatbot`, `pagina-en-blanco` (founders) | Comercios liquen |

**Links de los anuncios:** `https://<dominio>/<página>.html?utm_source=<red>&utm_medium=<organico|pago>&utm_campaign=angulo-<id>` (por ejemplo, `utm_campaign=angulo-trabado`). Si el link llega sin `utm_campaign`, la página guarda el alta con `angulo-<página>`. La `og:image` de cada página la genera `design/anuncios/generar.py --og`.

**Cerrar el círculo después del alta (K5, propuesta):** el mail de bienvenida y el primer gancho de quien llegó por un ángulo vuelven sobre ese motivo ("Llegaste por tus notas viejas: importalas y mañana te llega el primer gancho con ellas") y recién después muestran los otros usos. Necesita guardar el ángulo de origen en la cuenta, que hoy no existe; queda para decidir junto con la primera semana de Pro.

### Primera bandada

Quien se anota antes del lanzamiento es parte de la primera bandada: una experiencia, no un descuento. El cierre de la fila (home y las tres páginas) la presenta con tres cosas, una línea tranquila cada una:

- **Tu nombre en los créditos**, en la app, si querés (opt-in).
- **Acceso temprano** a lo nuevo, para probarlo antes y decir qué falta.
- **Un canal directo** con quien hace Lumbre.

Nada de cuentas regresivas, cupos ("quedan N lugares") ni escasez inventada. Va detrás del flag `web_bandada`. La casilla "Quiero mi nombre en los créditos" y el nombre opcional van detrás de `web_bandada_credits`, **apagado** hasta que `/waitlist` los guarde: hoy la web ya los manda como `credits: { opt_in: true, name }` y el servidor los ignora. Para prenderlo hace falta, en `backend/`:

1. Migración: `waitlist.credits_opt_in boolean not null default false` y `waitlist.credits_name text` (hasta 60 caracteres, `check (char_length(credits_name) <= 60)`), y dos parámetros nuevos en `waitlist_join` (`p_credits_opt_in boolean default false`, `p_credits_name text default null`) que se guardan solo en el alta nueva.
2. `_web/waitlist.ts`: `JoinInput.credits`, limpiar el nombre con `shortText(name, 60)` y pasarlo a la RPC; no loguearlo ni mandarlo a analytics (como mucho `credits_opt_in` en `waitlist_joined`).
3. `waitlist/index.ts`: pasar `body.credits` en `join`, y en la página de la fila (`status`) dejar sacarse de los créditos o cambiar el nombre.
4. `web/privacidad.html`: sumar el nombre para los créditos a "Qué guardamos" (se usa solo para eso y se borra con el resto al salir de la fila). Ojo: la política dice que la fila se guarda hasta el lanzamiento, así que los nombres de los créditos tienen que pasar a la app antes de borrarla, y eso también va en el texto.

Los créditos en la app y el canal directo (un mail que responde el fundador, o un grupo) son compromisos: prenderlos solo cuando existan.

---

## 11. Creadores como estrategas creativos

Knox trata a los creadores como estrategas: inventan apodos y primeras líneas mejores que las de la marca. Se les da el ángulo y la libertad, no un guion. Complementa el mensaje a los 20 creadores de `docs/lanzamiento/creadores.md`.

### Brief para mandar

```
Hola [nombre]. Gracias por probar Lumbre.

Lumbre toma lo que guardás (frases, links, notas de voz) y cada mañana junta dos cosas de mundos distintos en un gancho: una idea nueva en una oración, con un ejemplo.

Si te dan ganas de contarlo, te proponemos un ángulo, no un guion:
· La situación: [el ángulo, por ejemplo "guardás ideas para publicar y el lunes igual no sabés qué subir"].
· Lo único que tiene que pasar: que se vea un gancho real tuyo, con los dos hallazgos de donde salió.

Lo demás es tuyo: cómo lo abrís, cómo le decís, en qué formato. Si se te ocurre un apodo para la app o una primera línea mejor que las nuestras, usala (y contanos: la podemos usar en anuncios con tu permiso).

Lo que te pedimos que no hagas:
· Decir que algo está comprobado o dar cifras que no tenemos.
· Urgencia o descuentos ("apurate", "últimos días").
· Hacer de experto que no sos, o armar un podcast falso.
· Mostrar notas con datos de otras personas.

Si recibiste Pro gratis, aclaralo en la publicación: lo pide la ley en varios países y cada red.

Cualquier duda, escribime. [nombre] · [contacto]
```

### Qué se les devuelve

- Sus primeras líneas y apodos que funcionen entran a la planilla de §8, con crédito y con su permiso para pautarlas.
- Si un video suyo se pauta (*whitelisting* o como anuncio de la marca), se acuerda por escrito y, si corresponde, se paga; el "Pro gratis" no cubre pauta.

---

## 12. El generador de anuncios

`design/anuncios/` (ver su `README.md`). Cada gancho es una imagen nueva, y eso es justo lo que premia Meta (K3): escribir un gancho en `ganchos.json` es hacer un anuncio.

```bash
python3 design/anuncios/generar.py --revisar               # largos, ejemplo, emoji y palabras prohibidas
python3 design/anuncios/generar.py --lang todos             # 4:5 y 9:16, en español e inglés
python3 design/anuncios/generar.py --variante todas --solo comercios-liquen
python3 design/anuncios/generar.py --og                     # og:image de las páginas por ángulo
```

Los ganchos de ejemplo no son de usuarios. Cuando se usen ganchos reales de la app, solo los que la persona compartió y con su permiso (§7 y §9).
