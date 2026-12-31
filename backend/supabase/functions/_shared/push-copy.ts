// Textos de las push del gancho (auditoría del 31/12/2026, G4 y G5). Sin base de datos, para testear.
//
// - Diaria: rota entre varios textos con la voz calma del cuervo, elegidos por el id del gancho (el mismo gancho, el
//   mismo texto). Si hay categoría, va como pista: el nombre de la categoría de uno de los dos hallazgos, nunca el
//   contenido de una nota. Del cuervo solo se dice lo que está en la tabla con fuentes de
//   design/exploraciones/universo-cuervo/investigacion.md: talla el gancho en el nudo donde se juntan dos ramitas
//   (Hunt y Gray 2004; Klump et al. 2015), hace herramientas con ramitas y hojas de pandano (Hunt 1996), guarda la
//   herramienta bajo la pata entre un uso y otro (Klump et al. 2015) y "picó" es la larva que muerde la punta (Hunt 2000).
// - Volver sin culpa: después de 5 avisos sin abrir, uno por semana como mucho, sin reproches.
// - Semana liviana (G5): para quien no abrió ningún gancho en 7 días, el domingo, sin IA y solo con una cantidad.
// Español rioplatense con voseo e inglés. Sin emojis ni signos de exclamación. Los textos no se loguean.

import { clip, fnv1a } from "./text.ts";

export interface PushCopy {
  /** Para analytics: qué texto salió (nunca el texto). */
  id: string;
  title: string;
  body: string;
}

type Locale = "es" | "en";
type Template = { id: string; title: string; body: string };

const DAILY: Record<Locale, { plain: Template[]; category: Template[] }> = {
  es: {
    plain: [
      { id: "d1", title: "Tu gancho de hoy", body: "Dos hallazgos tuyos de mundos distintos hicieron gancho. Abrí Lumbre para verlo." },
      { id: "d2", title: "Picó algo", body: "Hoy se cruzaron dos hallazgos tuyos que no se conocían. Te está esperando." },
      {
        id: "d3",
        title: "Del nudo, un gancho",
        body: "El cuervo de Nueva Caledonia talla su gancho en el nudo donde se juntan dos ramitas. El tuyo de hoy ya está.",
      },
      {
        id: "d4",
        title: "Tu gancho de hoy",
        body: "El cuervo hace sus herramientas con ramitas y hojas de pandano; vos, tus ganchos con lo que guardás. Hoy salió uno.",
      },
    ],
    category: [
      { id: "c1", title: "Tu gancho de hoy", body: "Algo de «{category}» hizo gancho con un hallazgo de otro mundo. Está listo cuando quieras." },
      { id: "c2", title: "Picó algo", body: "Una ramita de «{category}» se cruzó con otra que no conocía. Pasá a ver qué salió." },
      { id: "c3", title: "Dos ramitas, un nudo", body: "Una viene de «{category}». Del nudo salió tu gancho de hoy." },
    ],
  },
  en: {
    plain: [
      { id: "d1", title: "Today's hook", body: "Two of your discoveries from different worlds made a hook. Open Lumbre to see it." },
      { id: "d2", title: "Something bit", body: "Two of your discoveries that had never met crossed paths today. It's waiting for you." },
      {
        id: "d3",
        title: "From the knot, a hook",
        body: "The New Caledonian crow carves its hook from the knot where two twigs meet. Yours for today is ready.",
      },
      {
        id: "d4",
        title: "Today's hook",
        body: "The crow makes its tools from twigs and pandanus leaves; you make hooks from what you save. One is ready.",
      },
    ],
    category: [
      { id: "c1", title: "Today's hook", body: "Something from “{category}” made a hook with a discovery from another world. It's ready when you are." },
      { id: "c2", title: "Something bit", body: "A twig from “{category}” crossed one it had never met. Come see what came out." },
      { id: "c3", title: "Two twigs, one knot", body: "One comes from “{category}”. Today's hook came out of the knot." },
    ],
  },
};

const COMEBACK: Record<Locale, Template[]> = {
  es: [
    {
      id: "k1",
      title: "Sin apuro",
      body: "El cuervo guarda su herramienta bajo la pata hasta volver a usarla. Tus hallazgos también esperan: cuando quieras, hay un gancho listo.",
    },
    { id: "k2", title: "Acá sigue", body: "No pasa nada si no entraste estos días. Tus hallazgos siguen guardados y hoy hay un gancho nuevo." },
  ],
  en: [
    {
      id: "k1",
      title: "No rush",
      body: "The crow keeps its tool under its foot until it needs it again. Your discoveries wait too: whenever you're ready, a hook is there.",
    },
    { id: "k2", title: "Still here", body: "No worries if you haven't come by lately. Your discoveries are still saved, and there's a new hook today." },
  ],
};

/** El texto fijo de antes de la auditoría: lo que sale con app_config.push_rotation_enabled en false. */
export const DAILY_FIXED: Record<Locale, PushCopy> = {
  es: { ...DAILY.es.plain[0], id: "fixed" },
  en: { ...DAILY.en.plain[0], id: "fixed" },
};

function locale(value: string): Locale {
  return value === "en" ? "en" : "es";
}

/** La categoría como pista: el nombre que le puso la persona, corto y sin comillas que rompan el texto. */
export function categoryHint(name: string | null | undefined): string | null {
  const clean = (name ?? "").replace(/[«»“”"]/g, "").replace(/\s+/g, " ").trim();
  return clean ? clip(clean, 30) : null;
}

/** El texto de la push diaria: estable por gancho, con la categoría si la hay. */
export function dailyCopy(lang: string, sparkId: string, category: string | null | undefined): PushCopy {
  const hint = categoryHint(category);
  const set = DAILY[locale(lang)];
  const list = hint ? set.category : set.plain;
  const template = list[fnv1a(`push:${sparkId}`) % list.length];
  return { id: `daily.${template.id}`, title: template.title, body: template.body.replace("{category}", hint ?? "") };
}

/** "Volver sin culpa": el texto de la push semanal para quien dejó de abrir los avisos. */
export function comebackCopy(lang: string, sparkId: string): PushCopy {
  const list = COMEBACK[locale(lang)];
  const template = list[fnv1a(`comeback:${sparkId}`) % list.length];
  return { id: `comeback.${template.id}`, title: template.title, body: template.body };
}

/** La semana liviana (G5): solo cuántos ganchos se hicieron y siguen esperando. Nada de lo que guardó. */
export function nudgeCopy(lang: string, waiting: number): PushCopy {
  const n = Math.max(1, Math.floor(waiting));
  if (locale(lang) === "en") {
    return {
      id: "nudge",
      title: "Your week in Lumbre",
      body: n === 1
        ? "Your discoveries made a hook this week. It's still there, no rush."
        : `Your discoveries made ${n} hooks this week. They're still there, no rush.`,
    };
  }
  return {
    id: "nudge",
    title: "Tu semana en Lumbre",
    body: n === 1
      ? "Esta semana tus hallazgos hicieron un gancho. Sigue ahí, sin apuro."
      : `Esta semana tus hallazgos hicieron ${n} ganchos. Siguen ahí, sin apuro.`,
  };
}

/**
 * Cuántos avisos seguidos quedaron sin abrir: `statuses` son los estados de los últimos ganchos diarios avisados, del
 * más nuevo al más viejo. Un gancho que sigue `pending` no se abrió; el primero abierto corta la racha.
 */
export function unopenedStreak(statuses: string[]): number {
  let n = 0;
  for (const status of statuses) {
    if (status !== "pending") break;
    n++;
  }
  return n;
}

/** Todos los textos, para los tests (largo, voz y que no haya signos de exclamación). */
export function allCopies(): Array<{ locale: Locale; id: string; title: string; body: string }> {
  return (["es", "en"] as const).flatMap((l) => [
    ...DAILY[l].plain.map((t) => ({ ...t, locale: l })),
    ...DAILY[l].category.map((t) => ({ ...t, locale: l, body: t.body.replace("{category}", "Diseño") })),
    ...COMEBACK[l].map((t) => ({ ...t, locale: l })),
    { ...nudgeCopy(l, 1), locale: l },
    { ...nudgeCopy(l, 4), locale: l },
  ]);
}
