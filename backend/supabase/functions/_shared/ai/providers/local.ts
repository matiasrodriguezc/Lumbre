// Proveedor local: simula al modelo sin claves ni red. Determinístico (mismo pedido, misma respuesta)
// y creíble para probar la app de punta a punta. Cuesta 0, pero el gateway igual lo registra en llm_calls.
//
// - Destilación: título de las primeras palabras, tesis de la primera oración, principio con plantilla,
//   confianza según el largo del texto (baja si no hay texto: no puede leer imágenes ni PDFs).
// - Gancho (spark): "A × B" y 1–2 oraciones que cruzan los principios con plantillas elegidas por hash del par.
// - Planificador: plantilla según el atajo (la prueba más chica, a quién mostrarla, una pregunta difícil; y backlog,
//   abogado del diablo o stack si se escriben) o genérica, en streaming.
//   Con el método de los tres cuartos, recorre Soñador, Realista y Crítico según el estado del hilo y cierra con la síntesis.
//   Con una lente (modelo de negocio, trama, post, 3 lugares, presentarla), responde con su formato y la marca [[lens:…]].
//   Con el método v3, sigue el flujo de planner.v3: núcleo (sin insight), versiones opuestas, "Tu opinión" y Crítico
//   que pregunta, empezando por el insight.

import { clip, firstSentence, fnv1a, wordCount } from "../../text.ts";
import { CRITIC_FIXED } from "../prompts/planner.v3.ts";
import {
  type ChatProvider,
  type CompletionRequest,
  type ConceptBrief,
  estimateTokens,
  type ProjectBrief,
  type StreamChunk,
  type Usage,
} from "../types.ts";

export const LOCAL_MODEL = "local";

function stripEnd(text: string): string {
  return text.trim().replace(/[.!?…\s]+$/u, "");
}

function lowerFirst(text: string): string {
  if (!text) return text;
  // No baja siglas ni nombres propios evidentes (dos mayúsculas seguidas).
  if (/^[A-ZÁÉÍÓÚÑ]{2}/u.test(text)) return text;
  return text[0].toLowerCase() + text.slice(1);
}

function core(concept: ConceptBrief): string {
  return stripEnd(concept.principle ?? concept.thesis);
}

function shortTitle(title: string): string {
  return clip(title.replace(/…$/u, ""), 28);
}

// ---------------------------------------------------------------
// Destilación
// ---------------------------------------------------------------
const PRINCIPLES = [
  (t: string) => `Detrás de «${t}» hay un mecanismo simple que funciona fuera de su contexto original.`,
  (t: string) => `Lo que hace funcionar «${t}» es una regla que se puede copiar en otro sistema.`,
  (t: string) => `«${t}» muestra que un cambio chico en el lugar justo reordena todo lo demás.`,
  (t: string) => `En «${t}», la restricción es lo que produce el resultado, no un obstáculo.`,
];

export function localDistill(task: Extract<CompletionRequest["local"], { kind: "distill" }>) {
  const text = task.text.trim();
  const words = wordCount(text);
  if (words === 0) {
    return { concepts: [], confidence: "low", reason: task.hasAttachment ? "local_cannot_read_files" : "empty" };
  }
  const sentence = clip(firstSentence(text), 240);
  const titleSource = task.sourceTitle?.trim() || sentence;
  const title = clip(stripEnd(titleSource).split(/\s+/).slice(0, 7).join(" "), 60);
  const principle = PRINCIPLES[fnv1a(title) % PRINCIPLES.length](title);
  const confidence = words >= 120 ? "high" : words >= 30 ? "medium" : "low";
  return {
    concepts: [{ domain: null, title, thesis: /[.!?]$/u.test(sentence) ? sentence : `${sentence}.`, principle }],
    confidence,
    reason: confidence === "low" ? "too_short" : null,
  };
}

// ---------------------------------------------------------------
// Gancho (spark en el código)
// ---------------------------------------------------------------
const SPARKS = [
  (a: ConceptBrief, b: ConceptBrief) =>
    `Llevá «${a.title}» al terreno de «${b.title}»: ${lowerFirst(core(a))}. ¿Qué pasaría si eso se aplicara a que ${lowerFirst(stripEnd(b.thesis))}?`,
  (a: ConceptBrief, b: ConceptBrief) =>
    `${core(b)}. Mirá «${a.title}» con esa regla y buscá la parte que se podría diseñar igual.`,
  (a: ConceptBrief, b: ConceptBrief) =>
    `Un experimento: tratá «${b.title}» como si fuera «${a.title}». Si ${lowerFirst(core(a))}, la versión nueva aprovecha eso desde el día uno.`,
  (a: ConceptBrief, b: ConceptBrief) =>
    `«${a.title}» y «${b.title}» comparten algo: ${lowerFirst(core(a))}. Probá armar algo chico que use las dos ideas a la vez.`,
  (a: ConceptBrief, b: ConceptBrief) =>
    `Si ${lowerFirst(stripEnd(a.thesis))}, ¿qué versión de «${b.title}» se apoyaría en eso en vez de pelearlo?`,
  (a: ConceptBrief, b: ConceptBrief) =>
    `De «${a.title}» sacá que ${lowerFirst(core(a))}; de «${b.title}», que ${lowerFirst(core(b))}. El gancho está en hacer las dos cosas en el mismo lugar.`,
];

export function localSpark(a: ConceptBrief, b: ConceptBrief, project: ProjectBrief | null = null) {
  // El orden del par no cambia la plantilla, pero sí cuál concepto va primero según el hash.
  const hash = fnv1a([a.id, b.id].sort().join(":"));
  const [first, second] = hash & 1 ? [b, a] : [a, b];
  const base = SPARKS[hash % SPARKS.length](first, second);
  // Con un proyecto en la mira (paso 99), la plantilla lo aterriza en el problema.
  const body = project ? `Para «${project.name}»: ${lowerFirst(base)} Probalo esta semana con ${lowerFirst(stripEnd(project.problem))}.` : base;
  return { title: `${shortTitle(first.title)} × ${shortTitle(second.title)}`, body: clip(body, 420) };
}

// ---------------------------------------------------------------
// Planificador
// ---------------------------------------------------------------
export function localPlanner(task: Extract<CompletionRequest["local"], { kind: "planner" }>): string {
  if (task.lens) return localLens(task);
  if (task.disney && task.v3) return localDisneyV3(task);
  if (task.disney) return localDisney(task);
  const { spark, a, b, project, deep } = task;
  const where = project ? ` dentro de «${project}»` : "";
  switch (task.preset) {
    case "smallest_test":
      return [
        `La prueba más chica para «${spark.title}»${where}:`,
        `- Esta semana: mostrale lo de «${a.title}» con lo de «${b.title}» a tres personas, en lo que ya tengas a mano (un boceto, un mensaje, una charla).`,
        `- Para seguir: que al menos una pida más sin que se lo ofrezcas.`,
        `- Para soltarla: que nadie la entienda sin explicación.`,
      ].join("\n");
    case "who_to_ask":
      return [
        `A quién mostrarle «${spark.title}» primero:`,
        `- A alguien que vive lo de «${a.title}» todos los días: ¿qué le cambiaría esto?`,
        `- A alguien que sabe de «${b.title}»: ¿qué parte le suena forzada?`,
        `- A alguien que no sabe nada de los dos: ¿lo entiende en una frase?`,
      ].join("\n");
    case "hard_question":
      return `¿Qué tendría que ser cierto para que alguien deje lo que hace hoy por «${spark.title}», y cómo lo sabrías esta semana?`;
    case "backlog": {
      const items = [
        `Escribir en una frase qué problema resuelve «${spark.title}» y para quién.`,
        `Armar la versión mínima que use «${a.title}» como mecanismo central.`,
        `Sumar lo de «${b.title}» como el detalle que la hace distinta.`,
        `Probarlo con 3 personas y anotar qué entienden sin explicación.`,
        `Decidir qué se corta antes de seguir.`,
      ];
      if (deep) items.push("Definir una métrica de éxito para la primera semana.", "Listar los riesgos y cómo detectar cada uno temprano.");
      return `Backlog para «${spark.title}»${where}:\n${items.map((item, i) => `${i + 1}. ${item}`).join("\n")}`;
    }
    case "devils_advocate":
      return [
        `Tres preguntas difíciles para «${spark.title}», sin veredicto:`,
        `- ¿Por qué alguien cambiaría lo que hace hoy por esto? Si la respuesta es "porque es nuevo", no alcanza.`,
        `- «${a.title}» funciona en su contexto original por razones que quizás acá no están. ¿Cuáles se pierden?`,
        `- Lo de «${b.title}» puede sumar complejidad sin sumar valor. ¿Qué pasa si lo sacás?`,
        deep ? `- El riesgo más grande no es técnico: es que nadie lo pida. Buscá una señal de demanda antes de construir.` : "",
      ].filter(Boolean).join("\n");
    case "stack":
      return [
        `Un stack simple para «${spark.title}»:`,
        `- Prototipo: una página o una app de una sola pantalla, sin cuentas.`,
        `- Datos: una tabla con lo mínimo; nada de servicios aparte hasta que haga falta.`,
        `- Medición: un solo evento que diga si la idea se usó.`,
        deep ? `- Después: automatizar lo que hoy hacés a mano solo cuando se repita tres veces.` : "",
      ].filter(Boolean).join("\n");
    default:
      return [
        `Sobre «${spark.title}»${where}: el punto fuerte es que ${lowerFirst(core(a))}.`,
        `Para avanzar, elegí una sola cosa concreta para probar esta semana y medí si cambia algo.`,
        deep ? `Si funciona, sumá lo de «${b.title}» como segunda capa y revisá qué parte se puede simplificar.` : "",
      ].filter(Boolean).join(" ");
  }
}

/** Lentes sin modelo: el formato de planner_lens.v1 con plantillas que usan el gancho y las dos neuronas. */
function localLens(task: Extract<CompletionRequest["local"], { kind: "planner" }>): string {
  const { spark, a, b, deep } = task;
  const mark = (lines: string[]) => `[[lens:${task.lens}]]\n\n${lines.join("\n")}`;
  switch (task.lens!) {
    case "business_model":
      return mark([
        `**Para quién**: quien hoy resuelve a mano lo que toca «${a.title}» y lo sufre cada semana.`,
        `**El problema**: ${lowerFirst(stripEnd(a.thesis))}, y hoy no hay una forma simple de aprovecharlo.`,
        `**La propuesta**: «${spark.title}», una forma de usar eso con la regla de «${b.title}».`,
        `**Por qué estos dos hallazgos**: de «${a.title}» sale que ${lowerFirst(core(a))}; de «${b.title}», que ${lowerFirst(core(b))}. Juntos son difíciles de copiar.`,
        "**Cómo llega**: una comunidad donde ya estén esas personas, un contenido que muestre el cruce y el boca a boca de las primeras diez.",
        "**Cómo cobra**: suscripción mensual que paga quien lo usa. Precio: supuesto a validar.",
        "**Qué cuesta**: tu tiempo para armar la primera versión y para hablar con las primeras personas.",
        "**El experimento**: ofrecerlo a cinco personas esta semana, a mano, y ver si alguna paga o deja una seña.",
        ...(deep ? ["", "Si dos de cinco dicen que sí, armá la versión mínima; si nadie, cambiá el «para quién» antes que la propuesta."] : []),
      ]);
    case "plot":
      return mark([
        `**Logline**: alguien que vive según «${a.title}» descubre «${b.title}» y tiene que elegir entre los dos antes de perder lo que más quiere.`,
        `**El mundo**: un lugar chico donde ${lowerFirst(stripEnd(a.thesis))}.`,
        "**Protagonista**: quiere que todo siga igual; necesita, aunque no lo sepa, que algo cambie.",
        `**El conflicto**: ${lowerFirst(core(b))}, y eso choca con todo lo que conoce.`,
        "**Tres actos**:",
        `1. Planteo: la vida ordenada por «${a.title}» y la primera grieta.`,
        `2. Confrontación: prueba la regla de «${b.title}» y le sale caro.`,
        `3. Desenlace: encuentra la forma de hacer las dos cosas a la vez: «${spark.title}».`,
        `**El giro**: lo que parecía la amenaza era la otra mitad de la idea.`,
        "**Primera escena**: abre en un día cualquiera, con un gesto repetido mil veces. Esta vez, algo no encaja.",
        ...(deep ? ["", "Para la versión larga: un personaje secundario que encarne cada hallazgo y una escena donde discutan."] : []),
      ]);
    case "post":
      return mark([
        `**Primera línea**: Junté «${shortTitle(a.title)}» con «${shortTitle(b.title)}» y no me lo esperaba.`,
        `**El post**: Hace un tiempo guardé una idea: ${lowerFirst(stripEnd(a.thesis))}.`,
        "",
        `Hace poco guardé otra que no tenía nada que ver: ${lowerFirst(stripEnd(b.thesis))}.`,
        "",
        `Cruzándolas salió esto: ${stripEnd(spark.body || spark.title)}.`,
        "",
        "Todavía no sé si funciona, pero esta semana lo voy a probar en chico.",
        "**Cierre**: ¿Qué dos ideas tuyas, que no tienen nada que ver, cruzarías?",
        "**Otras dos primeras líneas**:",
        "- Dos ideas que no tenían nada que ver, y una tercera que no puedo dejar de pensar.",
        `- ¿Qué pasa si mirás «${shortTitle(b.title)}» con los ojos de «${shortTitle(a.title)}»?`,
      ]);
    case "three_places":
      return mark([
        `**Lugar 1**: un producto. «${spark.title}» como algo que se usa todos los días; lo de «${a.title}» es lo que se toca.`,
        `**Lugar 2**: un evento. Una noche donde la gente vive la regla de «${b.title}» en el cuerpo, no en una pantalla.`,
        "**Lugar 3**: una pieza de contenido. Una serie corta que muestra el cruce con un caso por semana.",
        "**Dónde se sostiene mejor**: en el evento la idea sigue siendo la misma sin forzarla; en el producto se achica a una función. Si solo funcionara en uno, sería una ejecución y no una idea.",
        ...(deep ? ["", "Probá el lugar más débil primero: si ahí también aguanta, la idea es más grande de lo que parece."] : []),
      ]);
    case "pitch":
      return mark([
        "**La historia en 5 líneas**:",
        `1. Había una vez gente que vivía según «${a.title}».`,
        "2. Todos los días hacían lo mismo, aunque algo no cerraba.",
        `3. Hasta que un día alguien probó la regla de «${b.title}».`,
        `4. Por eso nació «${spark.title}».`,
        "5. Hasta que finalmente lo raro pasó a ser lo normal.",
        "**Las tres objeciones**:",
        "- «Ya existe algo parecido.» Respuesta: lo que existe toma uno de los dos hallazgos; esto toma los dos.",
        "- «¿Quién lo pide?» Respuesta: todavía es un supuesto a validar con cinco personas esta semana.",
        "- «Sale caro.» Respuesta: la primera versión se hace a mano, sin construir nada.",
        `**La frase para cerrar**: «${spark.title}»: lo que pasa cuando «${shortTitle(a.title)}» se cruza con «${shortTitle(b.title)}».`,
      ]);
  }
}

/** Tres cuartos de Disney sin modelo: avanza por cantidad de respuestas en cada cuarto, como pide el prompt. */
function localDisney(task: Extract<CompletionRequest["local"], { kind: "planner" }>): string {
  const state = task.disney!;
  const { spark, a, b } = task;
  const folded = task.message.normalize("NFD").replace(/\p{Diacritic}/gu, "").toLowerCase();
  const skip = /siguiente cuarto|pasemos|pasamos/.test(folded);
  // La respuesta de ahora cuenta para el cuarto actual.
  const answers = (room: "dreamer" | "realist" | "critic") => state.userTurns[room] + (state.current === room ? 1 : 0);
  const mark = (room: string, text: string) => `[[room:${room}]]\n\n${text}`;

  if (!state.current) {
    return mark("dreamer", `Entramos al cuarto del Soñador. Imaginá que «${spark.title}» funciona por completo: sin presupuesto, sin reglas y sin nadie que diga que no. ¿Cómo se ve? ¿Quién lo usa y qué cambia en su día?`);
  }
  if (state.current === "dreamer") {
    const n = answers("dreamer");
    if (!skip && n === 1) return mark("dreamer", `Ahora más grande: ¿qué pasa si en vez de unas pocas personas lo usa todo un país? ¿Qué parte de «${a.title}» se vuelve enorme?`);
    if (!skip && n === 2) return mark("dreamer", `Una vez más, sin techo: si dentro de diez años esto fuera lo que todos asocian con «${b.title}», ¿cómo sería?`);
    return mark("realist", "Pasamos al cuarto del Realista. Para volver real ese sueño: ¿cuáles son los pasos, qué gente hace falta, cuánta plata y qué es lo primero que tiene que pasar?");
  }
  if (state.current === "realist") {
    if (!skip && answers("realist") === 1) return mark("realist", "Bajemos lo primero a tierra: ¿qué podés hacer esta semana, con lo que ya tenés, para que eso pase?");
    return mark("critic", "Pasamos al cuarto del Crítico. Primera pregunta: ¿qué le falta a esto?");
  }
  if (state.current === "critic") {
    const n = answers("critic");
    if (!skip && n === 1) return mark("critic", "Segunda: ¿qué puede salir mal?");
    if (!skip && n === 2) return mark("critic", "Última: ¿quién odiaría esto, y por qué?");
  }
  if (state.current === "critic" || (state.current !== "plan" && skip)) {
    const least = (["dreamer", "realist", "critic"] as const)
      .reduce((min, room) => (state.userTurns[room] < state.userTurns[min] ? room : min), "dreamer" as "dreamer" | "realist" | "critic");
    const names = { dreamer: "Soñador", realist: "Realista", critic: "Crítico" };
    return mark("plan", [
      `**El sueño**: «${spark.title}» como lo que todos usan sin pensarlo.`,
      "",
      "**El plan**:",
      "1. Esta semana: probar la versión más chica con 3 personas.",
      `2. Armar el mecanismo central con lo de «${a.title}».`,
      `3. Sumar lo de «${b.title}» como el detalle que lo hace distinto.`,
      "4. Medir si vuelven solos.",
      "5. Decidir qué se corta y qué crece.",
      "",
      "**Los tres agujeros**:",
      "- Falta saber quién lo pide hoy. Arreglo: hablar con cinco personas antes de construir.",
      "- Puede salir caro. Arreglo: hacerlo a mano la primera vez.",
      "- Lo odiarían quienes viven del sistema actual. Arreglo: sumarlos como aliados desde el paso 1.",
      "",
      `**El cuarto que salteás**: el ${names[least]}. Volvé ahí la próxima vez antes de pasar al siguiente.`,
    ].join("\n"));
  }
  return mark("plan", `Sobre «${spark.title}»: elegí una sola cosa del plan para esta semana y medí si cambia algo.`);
}

/**
 * Método v3 sin modelo (planner.v3): núcleo de la idea al abrir (la idea y qué toma de cada hallazgo, sin insight), Soñador con empujón y versiones opuestas, Realista
 * en dos preguntas, "Tu opinión" y un Crítico que pregunta (dos fijas y la del banco). Una pregunta por mensaje.
 */
function localDisneyV3(task: Extract<CompletionRequest["local"], { kind: "planner" }>): string {
  const state = task.disney!;
  const { spark, a, b } = task;
  const { criticQuestion, instinct, principles = [] } = task.v3!;
  const folded = task.message.normalize("NFD").replace(/\p{Diacritic}/gu, "").toLowerCase();
  const skip = /siguiente cuarto|pasemos|pasamos/.test(folded);
  const answers = (room: "dreamer" | "realist" | "instinct" | "critic") =>
    state.userTurns[room] + (state.current === room ? 1 : 0);
  const mark = (room: string, text: string) => `[[room:${room}]]\n\n${text}`;
  const toInstinct = () => mark("instinct", "Antes de pasar al Crítico: en una línea, ¿qué te parece tu idea, así como te sale?");

  if (!state.current) {
    return mark("dreamer", [
      `**La idea en una frase**: ${stripEnd(spark.body || spark.title)}.`,
      `**Qué toma de cada hallazgo**: de «${a.title}», ${lowerFirst(core(a))}; de «${b.title}», ${lowerFirst(core(b))}.`,
      "",
      "Entramos al cuarto del Soñador. Si esto funcionara por completo, sin presupuesto ni nadie que diga que no, ¿cómo se vería un día cualquiera de quien lo usa?",
    ].join("\n"));
  }
  if (state.current === "dreamer") {
    const n = answers("dreamer");
    if (!skip && n === 1) return mark("dreamer", `Ahora más grande: si en vez de unas pocas personas lo usara todo un país, ¿qué parte de «${a.title}» se volvería enorme?`);
    if (!skip && n === 2) return mark("dreamer", "Ahora dos versiones opuestas que cambien una sola cosa, por ejemplo para quién es: ¿cómo sería la versión para chicos y cómo la versión para expertos?");
    return mark("realist", "Pasamos al cuarto del Realista. Para que pase, ¿qué es lo primero que tiene que ocurrir, con qué gente y con qué plata?");
  }
  if (state.current === "realist") {
    if (!skip && answers("realist") === 1) return mark("realist", "Bajemos eso a esta semana: ¿qué podés hacer con lo que ya tenés para que arranque?");
    return toInstinct();
  }
  if (state.current === "instinct") {
    // "Tu opinión" no se saltea: un pedido de pasar sin darla vuelve a pedirla.
    if (skip) return toInstinct();
    return mark("critic", `Gracias. Pasamos al cuarto del Crítico. Primera pregunta: ${CRITIC_FIXED[0]}`);
  }
  if (state.current === "critic") {
    const n = answers("critic");
    if (!skip && n === 1) return mark("critic", `Segunda: ${CRITIC_FIXED[1]}`);
    if (!skip && n === 2) return mark("critic", `Última: ${criticQuestion}`);
    const least = (["dreamer", "realist", "critic"] as const)
      .reduce((min, room) => (state.userTurns[room] < state.userTurns[min] ? room : min), "dreamer" as "dreamer" | "realist" | "critic");
    const names = { dreamer: "Soñador", realist: "Realista", critic: "Crítico" };
    return mark("plan", [
      `**El sueño**: «${spark.title}» como algo que todos usan sin pensarlo.`,
      "",
      "**El plan**:",
      "1. Esta semana: probar la versión más chica con 3 personas.",
      `2. Armar el mecanismo central con lo de «${a.title}».`,
      `3. Sumar lo de «${b.title}» como el detalle que lo hace distinto.`,
      "4. Medir si vuelven solos.",
      "5. Decidir qué se corta y qué crece.",
      "",
      "**Los tres agujeros**:",
      "- Todavía no está claro el insight. Arreglo: escuchar a cinco personas antes de construir.",
      "- No está claro de quién es el problema. Arreglo: elegir una sola persona y diseñar para ella.",
      "- La pregunta del banco quedó abierta. Arreglo: volver a ella después de la primera prueba.",
      "",
      instinct
        ? `**Tu instinto**: antes del Crítico dijiste «${stripEnd(instinct)}». Lo que contestaste después lo matiza, no lo contradice.`
        : "**Tu instinto**: no lo dijiste antes del Crítico.",
      "",
      ...(principles.length
        ? [`**Tus principios**: ${principles.map((p) => `«${stripEnd(p)}»: encaja, si la primera prueba lo confirma.`).join(" ")}`, ""]
        : []),
      `**El cuarto que salteás**: el ${names[least]}. Volvé ahí la próxima vez antes de pasar al siguiente.`,
    ].join("\n"));
  }
  return mark("plan", `Sobre «${spark.title}»: elegí una sola cosa del plan para esta semana y medí si cambia algo.`);
}

function localSummary(task: Extract<CompletionRequest["local"], { kind: "summary" }>): string {
  const points = task.messages
    .filter((m) => m.role === "user")
    .map((m) => clip(firstSentence(m.content), 120));
  const previous = task.previous ? `${task.previous} ` : "";
  return clip(`${previous}Se habló de: ${points.join("; ")}.`, 1500);
}

// ---------------------------------------------------------------
// Temas puente
// ---------------------------------------------------------------
type Topic = { title: string; why: string };

// Unos cruces conocidos, por par de slugs ordenado. Para el resto, plantillas con los nombres de los dominios.
const BRIDGES: Record<string, { es: Topic[]; en: Topic[] }> = {
  "arte|biologia": {
    es: [
      { title: "Bioarte", why: "Obras hechas con materia viva: cultivos, bacterias y tejidos como material de artista." },
      { title: "Biomimética", why: "Diseñar copiando soluciones de la naturaleza, entre la forma y la función." },
      { title: "Ilustración científica", why: "Dibujar seres vivos con el rigor de la biología y el oficio del arte." },
    ],
    en: [
      { title: "Bioart", why: "Artworks made with living matter: cultures, bacteria and tissue as an artist's material." },
      { title: "Biomimicry", why: "Design that copies nature's solutions, between form and function." },
      { title: "Scientific illustration", why: "Drawing living things with biology's rigor and an artist's craft." },
    ],
  },
  "biologia|tecnologia": {
    es: [
      { title: "Algoritmos evolutivos", why: "Programas que mejoran por selección y mutación, como las especies." },
      { title: "Bioinformática", why: "Software y datos para leer genomas y proteínas." },
      { title: "Computación con ADN", why: "Usar moléculas de ADN para guardar datos y hacer cálculos." },
    ],
    en: [
      { title: "Evolutionary algorithms", why: "Programs that improve through selection and mutation, like species do." },
      { title: "Bioinformatics", why: "Software and data to read genomes and proteins." },
      { title: "DNA computing", why: "Using DNA molecules to store data and run computations." },
    ],
  },
};

export function localBridge(task: Extract<CompletionRequest["local"], { kind: "bridge" }>): { topics: Topic[] } {
  const known = BRIDGES[[task.a.slug, task.b.slug].sort().join("|")];
  if (known) return { topics: known[task.locale] };
  const a = task.a.name;
  const b = task.b.name;
  return {
    topics: task.locale === "en"
      ? [
        { title: clip(`History of ${a} and ${b}`, 40), why: `How ${a.toLowerCase()} and ${b.toLowerCase()} shaped each other over time.` },
        { title: clip(`${a} methods in ${b}`, 40), why: `Tools from ${a.toLowerCase()} applied to problems of ${b.toLowerCase()}.` },
      ]
      : [
        { title: clip(`Historia de ${a.toLowerCase()} y ${b.toLowerCase()}`, 40), why: `Cómo se influyeron ${a.toLowerCase()} y ${b.toLowerCase()} a lo largo del tiempo.` },
        { title: clip(`Métodos de ${a.toLowerCase()} en ${b.toLowerCase()}`, 40), why: `Herramientas de ${a.toLowerCase()} aplicadas a problemas de ${b.toLowerCase()}.` },
      ],
  };
}

// ---------------------------------------------------------------
// Resumen semanal (weekly.v1)
// ---------------------------------------------------------------
/**
 * Sin modelo: respuestas de plantilla que hacen la pregunta en vez de contestarla, y recomienda la más reciente.
 * Con principios, la primera razón nombra el primero.
 */
export function localWeekly(task: Extract<CompletionRequest["local"], { kind: "weekly" }>) {
  const en = task.locale === "en";
  const sparks = task.sparks.map((s) => ({
    id: s.id,
    insight: en
      ? `Check whether "${clip(s.title, 60)}" names something people feel and nobody says, or only describes it.`
      : `Fijate si «${clip(s.title, 60)}» nombra algo que la gente siente y nadie dice, o solo lo describe.`,
    idea: en
      ? "If it fits in one sentence and works in more than one format, it's an idea; if not, it's one execution."
      : "Si entra en una frase y funciona en más de un formato, es una idea; si no, es una ejecución.",
    pieces: en ? "It could be a post, a short talk and a prototype." : "Podría ser un post, una charla corta y un prototipo.",
    distinct: en
      ? "Search for it before you start: it could be mistaken for something that already exists in that field."
      : "Buscalo antes de arrancar: se podría confundir con algo que ya existe en ese campo.",
  }));
  const first = task.sparks[0];
  const reasons = [
    task.principles.length
      ? (en ? `It fits your principle "${clip(task.principles[0], 80)}".` : `Va con tu principio «${clip(task.principles[0], 80)}».`)
      : (en ? "It's the most recent one: it's still fresh." : "Es el más reciente: todavía lo tenés fresco."),
    en ? "It gives you the most pieces to try this week." : "Es el que más piezas te da para probar esta semana.",
  ];
  return { sparks, recommendation: { id: first?.id ?? "", reasons } };
}

// ---------------------------------------------------------------
// Proveedor
// ---------------------------------------------------------------
function respond(req: CompletionRequest): string {
  const task = req.local;
  switch (task.kind) {
    case "distill":
      return JSON.stringify(localDistill(task));
    case "spark":
      return JSON.stringify(localSpark(task.a, task.b, task.project ?? null));
    case "planner":
      return localPlanner(task);
    case "summary":
      return localSummary(task);
    case "bridge":
      return JSON.stringify(localBridge(task));
    case "weekly":
      return JSON.stringify(localWeekly(task));
  }
}

function usageFor(req: CompletionRequest, output: string): Usage {
  const input = req.system.map((s) => s.text).join("\n") +
    req.messages.map((m) => typeof m.content === "string" ? m.content : m.content.map((p) => p.type === "text" ? p.text : "").join(" ")).join("\n");
  return { inputTokens: estimateTokens(input), outputTokens: estimateTokens(output), cachedTokens: 0, cacheWriteTokens: 0 };
}

export class LocalProvider implements ChatProvider {
  readonly name = "local" as const;

  complete(req: CompletionRequest): Promise<{ text: string; usage: Usage }> {
    const text = respond(req);
    return Promise.resolve({ text, usage: usageFor(req, text) });
  }

  async *stream(req: CompletionRequest): AsyncIterable<StreamChunk> {
    const text = respond(req);
    // Palabra por palabra, como llegaría del modelo.
    const pieces = text.match(/\S+\s*/gu) ?? [];
    for (const piece of pieces) {
      yield { delta: piece };
      await new Promise((resolve) => setTimeout(resolve, 12));
    }
    yield { done: true, usage: usageFor(req, text) };
  }
}
