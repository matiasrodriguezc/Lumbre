"""Proyectos que orientan el gancho: propuesta para aprobar antes de tocar el código (2026-12-31).

Toma las formas y el estilo de pantallas-quiet/ (que reescribe su propio index.html al importarlo: es idéntico).
Uso:
    python design/exploraciones/proyectos-con-rumbo/generar.py
"""
import importlib.util
from pathlib import Path

HERE = Path(__file__).parent
spec = importlib.util.spec_from_file_location("Q", HERE.parent / "pantallas-quiet/generar.py")
Q = importlib.util.module_from_spec(spec)
spec.loader.exec_module(Q)
spec2 = importlib.util.spec_from_file_location("H", HERE.parent / "hoy-antes-del-gancho/generar.py")
H = importlib.util.module_from_spec(spec2)
spec2.loader.exec_module(H)

G, glyph, counter, fork_closed = Q.G, Q.glyph, Q.counter, Q.fork_closed
HOOK = Q.HOOK_ICON
STEP = glyph(Q.stepped, 26, angle=-35)
STEP_DIM = glyph(Q.stepped, 26, angle=-35, color="#8E8E92")
HEAD = counter(22)


def tabbar(active):
    """La barra de hoy (paso 95m): un bloque con 4 pestañas y Capturar aparte, en su círculo, con la pluma sola."""
    tabs = [("Hoy", glyph(Q.tool, 22, angle=-30)), ("Colección", Q.twigs3(22)),
            ("Proyectos", glyph(Q.stepped, 26, angle=-20)), ("Perfil", counter(24, lit=False).replace(Q.SPARK, Q.INK))]
    items = "".join(f'<div class="tab{" on" if n == active else ""}">{i}<span>{n}</span></div>' for n, i in tabs)
    return f'<div class="bar"><div class="block">{items}</div><div class="cap">{glyph(Q.feather, 22, angle=-35)}</div></div>'


def phone(title, inner, active, notes):
    lis = "".join(f"<li>{n}</li>" for n in notes)
    bar = tabbar(active) if active else ""
    return f"""
<section class="screen">
  <div class="phone"><div class="island"></div><div class="content">{inner}</div>{bar}</div>
  <div class="notes"><h3>{title}</h3><ul>{lis}</ul></div>
</section>"""


def sheet(inner):
    return f'<div class="dim"></div><div class="sheet"><div class="grab"></div>{inner}</div>'


proyectos = phone("Proyectos", f"""
  <h1>Proyectos</h1>
  <p class="muted small">El cuervo talla el gancho de cada mañana para el proyecto que tiene en la mira.</p>
  <div class="item proj on"><div class="icon">{STEP}</div><div><b>La revista del barrio</b>
    <p>{HEAD}<span class="aim">En la mira</span> · 4 ganchos</p></div></div>
  <div class="item proj"><div class="icon">{STEP_DIM}</div><div><b>Onboarding de la app</b><p>2 ganchos</p></div></div>
  <div class="item proj"><div class="icon">{STEP_DIM}</div><div><b>Charla de marzo</b><p>Sin ganchos todavía</p></div></div>
  <div class="addrow">+ Nuevo proyecto</div>
""", "Proyectos", [
    "Un solo proyecto <b>en la mira</b> a la vez: lo marca la cabeza del cuervo con el ojo rosa. Es el único rosa de la pantalla.",
    "Mantener apretado un proyecto → <i>Poner en la mira</i> o <i>Sacar de la mira</i>.",
    "Sin proyecto en la mira, el gancho de cada mañana es libre, como hoy.",
])

nuevo = phone("Nuevo proyecto", sheet("""
  <h2 class="sheettitle">Nuevo proyecto</h2>
  <label>Nombre</label><div class="field">La revista del barrio</div>
  <label>¿Qué querés resolver?</label><div class="field tall">Que la gente del barrio la lea y no la tire al primer vistazo</div>
  <div class="more">Más detalle <span class="muted">· para quién, qué no se puede</span> ›</div>
  <div class="toggle"><span>Que el gancho de cada mañana trabaje para este proyecto</span><i class="sw"></i></div>
  <div class="btn">Crear proyecto</div>
"""), None, [
    "Dos campos: el nombre y <b>qué querés resolver</b>, en una o dos líneas. Es el brief corto del paso 99, sin formulario.",
    "«Más detalle» se abre si querés: para quién es y qué no se puede (plata, tiempo, tono). Todo editable después.",
    "El interruptor lo pone en la mira. Viene prendido si no tenés otro proyecto en la mira.",
])

hoy = phone("Hoy, con un proyecto en la mira", f"""
  <h1>Hoy</h1>
  <div class="center scene">{H.E}</div>
  <p class="eyebrow center">Para La revista del barrio</p>
  <p class="lead center">Tenés un gancho disponible</p>
  <div class="btn">{HOOK}Hacé gancho</div>
""", "Hoy", [
    "Lo único nuevo es la línea chica <b>«Para La revista del barrio»</b> arriba del texto: dice para qué va a ser el gancho sin adelantar el par.",
    "Tocarla abre la lista para cambiar de proyecto o elegir <i>Libre por hoy</i>.",
    "La notificación de la mañana dice lo mismo: «Tu gancho para La revista del barrio».",
])

reveal = phone("El gancho, aplicado al proyecto", f"""
  <div class="card">
    <p class="muted small">Tu gancho para La revista del barrio</p>
    <div class="pairrow"><div><em>Cerca · Diseño</em><b>Carteles de feria</b></div><div class="r"><em>Lejos · Biología</em><b>Rastros de hormigas</b></div></div>
    <div class="center">{fork_closed(150)}</div>
    <h2 class="serif title">La revista que deja rastro</h2>
    <p class="body">Cada número deja una marca en la calle (un cartel de feria con la tapa) que lleva al siguiente. La gente la busca en vez de tirarla.</p>
  </div>
""", None, [
    "Una ramita es <b>cercana</b> al proyecto (un hallazgo tuyo que tiene que ver con el problema) y la otra <b>lejana</b>, de la banda de siempre. Así el gancho cae sobre tu problema sin volverse obvio.",
    "La IA recibe el problema como dato y aplica la idea a él. El cuervo no la resuelve: la propone.",
    "Guardar idea la guarda directo en ese proyecto, sin preguntar dónde.",
])

detalle = phone("Adentro del proyecto", f"""
  <p class="muted small back">‹ Proyectos</p>
  <h1>La revista del barrio</h1>
  <p class="brief">Que la gente del barrio la lea y no la tire al primer vistazo</p>
  <div class="outline">Estoy trabado <span>›</span></div>
  <p class="group">4 ganchos</p>
  <div class="item"><div><b>La revista que deja rastro</b><p>Carteles de feria × Rastros de hormigas</p></div></div>
  <div class="item"><div><b>Índice como menú de bodegón</b><p>Menús × Navegación</p></div></div>
  <div class="item"><div><b>Tapas que se completan</b><p>Álbum de figuritas × Series</p></div></div>
""", "Proyectos", [
    "Arriba, el problema en tus palabras. Tocarlo lo edita.",
    "<b>Estoy trabado</b>: la entrada rápida del paso 99. Pregunta qué te frena y te da un gancho extra para el proyecto o una consigna concreta.",
    "Abajo, los ganchos guardados ahí. El planificador de cada uno ya recibe el problema como contexto, no solo el nombre.",
    "El tablero (por hacer, haciendo, hecho) sigue en la 1.1.",
])

trabado = phone("Estoy trabado", sheet("""
  <h2 class="sheettitle">¿Qué te frena?</h2>
  <p class="muted small">La revista del barrio</p>
  <div class="opt">No sé por dónde empezar</div>
  <div class="opt">Tengo ideas, pero ninguna me cierra</div>
  <div class="opt">Siempre se me ocurre lo mismo</div>
  <div class="opt">Otra cosa…</div>
  <p class="muted small foot">Te damos un gancho para el proyecto o una consigna para hoy. En el plan gratis, una vez por semana.</p>
"""), None, [
    "«No sé por dónde empezar» → una consigna chica para hoy, sin gancho.",
    "«Ninguna me cierra» y «Siempre lo mismo» → un gancho extra con la ramita lejana más lejos que de costumbre.",
    "«Otra cosa…» deja escribirlo en una línea.",
])

css = Q.css + """
.notes ul{padding-left:18px}.notes li{margin:6px 0}.notes li::marker{content:"· "}
.item.proj.on b{font-weight:700}.item p svg{height:12px;width:auto;vertical-align:-2px;margin-right:5px}
.aim{color:var(--ink);font-weight:600}
.dim{position:absolute;inset:0;background:rgba(14,14,16,.18)}
.sheet{position:absolute;left:0;right:0;bottom:0;top:70px;background:var(--surface);border-radius:26px 26px 0 0;padding:14px 22px}
.grab{width:36px;height:5px;border-radius:3px;background:var(--border);margin:0 auto 18px}
.sheettitle{font-family:Fraunces,Georgia,serif;font-size:24px;margin:0 0 14px}
label{display:block;font-size:12px;letter-spacing:.06em;text-transform:uppercase;color:var(--muted);margin:14px 0 6px}
.field{background:var(--bg);border-radius:12px;padding:11px 14px;font-size:15px}.field.tall{min-height:64px}
.more{margin:16px 0;font-size:14px;font-weight:600}
.toggle{display:flex;gap:14px;align-items:center;justify-content:space-between;border-top:1px solid var(--border);border-bottom:1px solid var(--border);padding:12px 0;margin:0 0 22px;font-size:14px}
.sw{flex:none;width:44px;height:26px;border-radius:13px;background:var(--ink);position:relative}.sw::after{content:"";position:absolute;right:3px;top:3px;width:20px;height:20px;border-radius:10px;background:#F2F2EF}
.scene svg.st{width:100%;height:auto}.scene{margin:18px 0 8px}
.lead{font-size:17px;font-weight:600;margin:0 0 22px}.eyebrow{margin:0 0 6px}
.card{position:absolute;left:14px;right:14px;top:70px;bottom:90px;background:var(--surface);border:1px solid var(--border);border-radius:24px;padding:18px}
.pairrow{display:flex;justify-content:space-between;gap:12px;margin:10px 0 6px}.pairrow em{display:block;font-style:normal;font-size:10.5px;letter-spacing:.06em;text-transform:uppercase;color:var(--muted)}
.pairrow b{font-size:14px}.pairrow .r{text-align:right}
.title{font-size:23px;line-height:1.15;margin:8px 0}.body{font-size:13.5px;margin:0}
.back{margin:0 0 6px}.brief{font-family:Fraunces,Georgia,serif;font-size:17px;line-height:1.3;margin:6px 0 16px}
.outline{display:flex;justify-content:space-between;border:1px solid var(--ink);border-radius:14px;padding:12px 16px;font-weight:600;margin:0 0 18px}
.opt{border-bottom:1px solid var(--border);padding:14px 0;font-size:15px}.foot{margin-top:18px}
.bar{position:absolute;bottom:14px;left:10px;right:10px;display:flex;gap:8px}
.block{flex:1;height:58px;border-radius:29px;background:rgba(236,236,233,.92);border:1px solid var(--border);display:flex;align-items:center;padding:0 6px}
.cap{width:58px;height:58px;border-radius:29px;background:rgba(236,236,233,.92);border:1px solid var(--border);display:flex;align-items:center;justify-content:center}
.decide{max-width:880px;margin-top:40px}.decide ol li{margin:8px 0}
"""

intro = """<div class="intro"><h1>Proyectos que orientan el gancho</h1>
<p>Hoy un proyecto es una carpeta. La propuesta: <b>un proyecto es un problema tuyo</b>, y el que tenés en la mira
orienta el gancho de cada mañana. Colección junta el material, Hoy lo cruza y Proyectos le da rumbo al cruce.
Reemplaza al modo problema del paso 99: el brief deja de ser una pantalla aparte y pasa a vivir en el proyecto.</p>
<p><b>En el universo del cuervo:</b> cada proyecto es un tronco con un hueco. El cuervo talla el gancho a medida de
ese hueco, como el de verdad, que usa ganchos para sacar larvas de la madera muerta (Hunt 1996; Bluff et al. 2010).
«En la mira» es el tronco al que va.</p></div>"""

decide = """<div class="decide"><h2>Lo que falta decidir</h2><ol>
<li><b>Plan gratis.</b> Recomiendo que el único proyecto del plan gratis también pueda ponerse en la mira: es lo que le
da sentido a la pestaña y el costo es el mismo (un gancho por día). Pro suma proyectos ilimitados, ganchos extra para el
proyecto y «Estoy trabado» sin tope. El plan decía «modo problema: Pro».</li>
<li><b>Cuántos días.</b> Recomiendo que, con un proyecto en la mira, el gancho de todos los días vaya al proyecto, con
«Libre por hoy» a mano. La otra opción es alternar (un día para el proyecto, otro libre) para no perder la sorpresa.</li>
<li><b>Cercano y lejano.</b> El paso 99 pide medir el par cercano-lejano contra la banda normal. Propongo medirlo con el
puntaje de cada gancho: mitad de los usuarios con el par cercano-lejano y mitad con dos ramitas de la banda.</li>
</ol></div>"""

html = f"""<!DOCTYPE html><html lang="es"><head><meta charset="utf-8"><title>Lumbre · Proyectos que orientan el gancho</title>
<style>{css}</style></head><body>{intro}
<div class="grid">{proyectos}{nuevo}{hoy}{reveal}{detalle}{trabado}</div>{decide}
</body></html>"""
(HERE / "index.html").write_text(html)
print("escrito", HERE / "index.html")
