// Plumas que caen detrás de la página (flag web_feathers), como en la bienvenida de la app (FallingFeathers en
// LumbreDesign): la misma pluma, el mismo vaivén y la misma regla de que nunca hay dos a la misma altura. Acá van
// mucho más claras, porque pasan detrás del texto. Con "reducir movimiento" quedan quietas.

const FEATHER = new Path2D("M0.8 11.5 L12.5 11.1 L13.5 11.7 L14.4 12.1 L15.9 12.7 L17.2 13.0 L19.3 13.5 L21.0 13.8 L23.5 14.2 L26.0 14.4 L27.6 12.5 L27.8 12.4 L28.1 12.4 L28.4 12.6 L28.5 12.9 L27.9 14.6 L33.5 14.8 L38.7 14.7 L42.4 14.5 L46.5 14.2 L50.2 13.6 L52.8 13.0 L54.9 12.4 L56.5 11.7 L57.4 11.1 L57.8 10.6 L58.1 10.1 L58.3 10.0 L58.7 9.9 L58.8 9.8 L58.8 9.6 L58.8 9.4 L58.7 9.3 L57.9 9.2 L57.4 8.4 L56.8 7.7 L55.9 7.0 L54.9 6.4 L52.8 5.4 L51.3 4.9 L49.6 4.4 L47.1 3.9 L44.0 3.4 L43.4 4.9 L43.2 5.1 L42.9 5.1 L42.6 4.9 L42.5 4.6 L42.7 3.2 L40.2 3.0 L38.0 2.9 L35.0 2.8 L32.7 2.8 L29.0 3.0 L24.8 3.5 L21.6 4.1 L18.7 4.9 L16.3 5.8 L15.1 6.4 L14.4 6.8 L13.7 7.2 L13.0 7.9 L12.4 8.6 L12.1 9.2 L11.8 9.4 L0.8 9.7 L0.5 9.8 L0.2 10.1 L0.1 10.4 L0.1 10.8 L0.2 11.1 L0.5 11.4Z");

// x en fracción del ancho, ancho en px, fase de la caída, amplitud del vaivén y tono (0 a 1).
const PLUMES = [
  { x: 0.08, w: 96, phase: 0.0, sway: 46, depth: 1 },
  { x: 0.74, w: 48, phase: 0.125, sway: 26, depth: 0.45 },
  { x: 0.42, w: 80, phase: 0.25, sway: 38, depth: 0.85 },
  { x: 0.9, w: 40, phase: 0.375, sway: 20, depth: 0.35 },
  { x: 0.2, w: 60, phase: 0.5, sway: 30, depth: 0.6 },
  { x: 0.6, w: 104, phase: 0.625, sway: 50, depth: 1 },
  { x: 0.32, w: 36, phase: 0.75, sway: 18, depth: 0.3 },
  { x: 0.84, w: 70, phase: 0.875, sway: 36, depth: 0.7 },
];

const FALL = 22; // segundos que tarda una pluma en cruzar la pantalla

export function startFeathers() {
  if (document.querySelector(".plumas")) return;
  const canvas = document.createElement("canvas");
  canvas.className = "plumas";
  canvas.setAttribute("aria-hidden", "true");
  document.body.prepend(canvas);
  const ctx = canvas.getContext("2d");
  const ink = getComputedStyle(document.documentElement).getPropertyValue("--ink").trim() || "#0E0E10";
  const still = matchMedia("(prefers-reduced-motion: reduce)");
  let width = 0, height = 0;

  function resize() {
    const ratio = Math.min(devicePixelRatio || 1, 2);
    width = innerWidth; height = innerHeight;
    canvas.width = width * ratio; canvas.height = height * ratio;
    ctx.setTransform(ratio, 0, 0, ratio, 0, 0);
  }

  function draw(t) {
    ctx.clearRect(0, 0, width, height);
    ctx.fillStyle = ink;
    const scale = width < 640 ? 0.7 : 1;
    const plumes = width < 640 ? PLUMES.filter((_, i) => i % 2 === 0) : PLUMES;
    for (const p of plumes) {
      const w = p.w * scale;
      const travel = height + 240;
      const progress = ((t / FALL + p.phase) % 1 + 1) % 1;
      // Una vuelta de vaivén cada ~4 s; la pluma se inclina hacia donde va.
      const angle = (t * 2 * Math.PI) / 4.2 + p.phase * 6;
      const swing = Math.sin(angle), lean = Math.cos(angle);
      const x = p.x * width + p.sway * scale * swing;
      const y = -120 + progress * travel - 10 * Math.abs(lean);
      // Aparecen y se van de a poco, arriba y abajo.
      const edge = Math.min(1, y / (height * 0.12), (height - y) / (height * 0.12));
      ctx.globalAlpha = Math.max(0, edge) * (0.015 + 0.03 * p.depth);
      ctx.save();
      ctx.translate(x, y);
      ctx.rotate(((-50 + 24 * lean) * Math.PI) / 180);
      ctx.scale(w / 60, w / 60);
      ctx.translate(-30, -10);
      ctx.fill(FEATHER);
      ctx.restore();
    }
  }

  let frame = 0;
  function loop(now) {
    draw(now / 1000);
    frame = requestAnimationFrame(loop);
  }

  function start() {
    cancelAnimationFrame(frame);
    if (still.matches) draw(FALL * 0.4);
    else frame = requestAnimationFrame(loop);
  }

  resize();
  addEventListener("resize", () => { resize(); if (still.matches) draw(FALL * 0.4); });
  still.addEventListener?.("change", start);
  start();
}
