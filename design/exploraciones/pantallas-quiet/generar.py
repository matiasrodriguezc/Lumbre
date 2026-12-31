"""Propuesta de pantallas más simples y coherentes (quiet luxury), para aprobar antes de tocar el código. 2026-12-31.

Las formas del cuervo salen de design/system/identidad/generar.py. Uso:
    python design/exploraciones/pantallas-quiet/generar.py
"""
import importlib.util
from pathlib import Path

from shapely.affinity import rotate
from shapely.ops import unary_union

HERE = Path(__file__).parent
spec = importlib.util.spec_from_file_location("G", HERE.parents[1] / "system/identidad/generar.py")
G = importlib.util.module_from_spec(spec)
spec.loader.exec_module(G)

INK, SPARK, MUTED, BORDER = "#0E0E10", "#FF3EA5", "#5A5A5E", "#C6C6C0"


def art(parts, width, pad=2, angle=0):
    """SVG en línea con una o más formas: `parts` es una lista de (geometría, color). El viewBox sale de los bordes."""
    geoms = [rotate(g, angle, origin=(0, 0)) if angle else g for g, _ in parts]
    minx, miny, maxx, maxy = unary_union(geoms).bounds
    minx, miny, maxx, maxy = minx - pad, miny - pad, maxx + pad, maxy + pad
    w, h = maxx - minx, maxy - miny
    paths = "".join(f'<path d="{G.path_d(g)}" fill="{c}" fill-rule="evenodd"/>' for g, (_, c) in zip(geoms, parts))
    return (f'<svg width="{width}" height="{width * h / w:.1f}" viewBox="{minx:.1f} {miny:.1f} {w:.1f} {h:.1f}">'
            f"{paths}</svg>")


head_awake = G.crow_head(True)
head, body = G.crow_parts()
_, body_open = G.crow_parts(True)
wing = G.crow_wing()
stem, other, hook = G.fork_parts()
tool = unary_union([stem, hook])
twig = G.twig(60, 3, True, 5.0, 2.4)
stepped = G.stepped_tool()
feather = G.feather()
eye = G.Point(*G.CROW_EYE).buffer(G.CROW_EYE_R) if hasattr(G, "Point") else None


def counter(width, lit=True):
    from shapely.geometry import Point
    dot = Point(*G.CROW_EYE).buffer(G.CROW_EYE_R * 1.1)
    return art([(head.difference(dot), INK), (dot, SPARK if lit else "#ECECE9")], width)


def crow_full(width):
    from shapely.geometry import Point
    dot = Point(*G.CROW_EYE).buffer(G.CROW_EYE_R)
    return art([(unary_union([body, head]).difference(dot), INK), (dot, SPARK)], width)


def twigs3(width, color=INK):
    from shapely.affinity import translate
    parts = [translate(rotate(twig, a, origin=(30, 12)), 0, dy) for a, dy in ((-55, 0), (-55, 14), (-55, 28))]
    return art([(unary_union(parts), color)], width)


def crow_pro(width):
    from shapely.geometry import Point
    dot = Point(*G.CROW_EYE).buffer(G.CROW_EYE_R)
    return art([(unary_union([body_open, wing, head]).difference(dot), INK), (dot, SPARK)], width)


def fork_closed(width):
    from shapely.geometry import Point
    knot = Point(*G.KNOT).buffer(9)
    return art([(unary_union([stem, hook]), INK), (knot, INK), (Point(*G.KNOT).buffer(5), SPARK)], width)


def glyph(g, width, angle=0, color=INK):
    return art([(g, color)], width, angle=angle)


HOOK_ICON = glyph(tool, 22, angle=-30, color="currentColor")
TWIG = glyph(twig, 26, angle=-20)
STEP = glyph(stepped, 30, angle=-35)
FEATHER = glyph(feather, 26, angle=-35)


def tabbar(active):
    tabs = [("Hoy", counter(24, lit=False).replace(SPARK, INK)), ("Colección", twigs3(22)),
            ("Proyectos", glyph(stepped, 26, angle=-20)), ("Perfil", glyph(feather, 26, angle=-20))]
    items = "".join(f'<div class="tab{" on" if n == active else ""}">{i}<span>{n}</span></div>' for n, i in tabs)
    return f'<div class="tabbar">{items}<div class="fab">{glyph(twig, 20, angle=-50, color="#F2F2EF")}<b>+</b></div></div>'


def phone(title, inner, active, notes_out, notes_in):
    outs = "".join(f"<li>{n}</li>" for n in notes_out)
    ins = "".join(f"<li>{n}</li>" for n in notes_in)
    return f"""
<section class="screen">
  <div class="phone"><div class="island"></div><div class="content">{inner}</div>{tabbar(active) if active else ""}</div>
  <div class="notes"><h3>{title}</h3><h4>Sale</h4><ul class="out">{outs}</ul><h4>Queda</h4><ul class="in">{ins}</ul></div>
</section>"""


hoy = phone("Hoy", f"""
  <p class="date">Miércoles 31 de diciembre</p>
  <div class="center hero">{crow_full(92)}</div>
  <p class="eyebrow center">Tu gancho de hoy</p>
  <div class="pair"><span>Onda verde<br>de semáforos</span><i>×</i><span>Code<br>review</span></div>
  <div class="btn">{HOOK_ICON}Hacé gancho</div>
  <div class="rowlink"><span>Anteriores</span><span class="muted">12 ganchos ›</span></div>
""", "Hoy",
    ["La línea divisoria y «Guardá 3 hallazgos para ganar 1 extra» con su botón Capturar: va a Capturar, que ya está siempre a mano",
     "«Se recarga mañana a las 8:00»: solo aparece cuando ya usaste el gancho",
     "El texto «Dos hallazgos tuyos de mundos distintos…»: lo dice el par de hallazgos",
     "La hoja de pandano y la lista de Anteriores en Hoy: pasan a una pantalla propia"],
    ["El cuervo entero, centrado, con el ojo rosa: el único rosa de la pantalla", "Los dos hallazgos y «Hacé gancho»",
     "Una fila a Anteriores"])

coleccion = phone("Colección", f"""
  <h1>Colección</h1>
  <p class="muted small">38 hallazgos</p>
  <div class="search">Buscar</div>
  <div class="rowlink soft"><span>2 borradores por confirmar</span><span class="muted">›</span></div>
  <div class="item"><div><b>Escasez intencional</b><p>Limitar la oferta sube el valor percibido.</p></div><em>Marketing</em></div>
  <div class="item"><div><b>Onda verde de semáforos</b><p>Sincronizar semáforos crea un flujo continuo.</p></div><em>Urbanismo</em></div>
  <div class="item"><div><b>Separación ciclónica</b><p>Un flujo en espiral separa partículas.</p></div><em>Ingeniería</em></div>
  <div class="item"><div><b>Micorrizas</b><p>Los hongos conectan las raíces de un bosque.</p></div><em>Biología</em></div>
""", "Colección",
    ["Los íconos del sistema de cada categoría (hoja, cubiertos, gráfico, edificio)",
     "La fila de chips de categorías: se filtra desde Buscar",
     "La ramita al lado de cada hallazgo y la línea vertical: con el ícono de la pestaña alcanza",
     "La línea de origen y fecha («Nota de voz · hace 2 horas»): queda en el detalle",
     "El bloque de borradores con su explicación: pasa a una sola fila"],
    ["Título y cuántos hallazgos tenés", "Buscar", "Cada hallazgo en dos líneas, con la categoría en texto chico"])

proyectos = phone("Proyectos", f"""
  <h1>Proyectos</h1>
  <div class="item proj"><div class="icon">{STEP}</div><div><b>Canal de YouTube</b><p>1 gancho</p></div></div>
  <div class="item proj"><div class="icon">{STEP}</div><div><b>Tesis de urbanismo</b><p>4 ganchos</p></div></div>
  <div class="addrow">+ Nuevo proyecto</div>
""", "Proyectos",
    ["El botón de carpeta con «+» del sistema arriba a la derecha",
     "La tarjeta con flecha (›) de cada proyecto",
     "El aviso del límite del plan gratis: aparece recién al querer crear el segundo"],
    ["Cada proyecto como fila con la herramienta escalonada", "«+ Nuevo proyecto» al final de la lista, en texto"])

perfil = phone("Perfil", f"""
  <div class="profilehead">{crow_full(64)}<div><b>Ana</b><p class="muted small">Plan gratis</p></div></div>
  <div class="procard"><span>Lumbre Pro</span><span class="muted">Conocer ›</span></div>
  <p class="group">Tu gancho</p>
  <div class="rowlink"><span>Perfil creativo</span><span class="muted">Software</span></div>
  <div class="rowlink"><span>Tus principios</span><span class="muted">›</span></div>
  <div class="rowlink"><span>Hora del gancho</span><span class="muted">8:00</span></div>
  <p class="group">Lumbre</p>
  <div class="rowlink"><span>Cuenta y privacidad</span><span class="muted">›</span></div>
  <div class="rowlink"><span>Cómo funciona</span><span class="muted">›</span></div>
""", "Perfil",
    ["La lista agrupada de Ajustes de iOS: Cuenta, Suscripción, Créditos, Apariencia, Privacidad y Sesión en bloques",
     "El email como primera fila", "Los textos al pie de cada grupo"],
    ["Arriba, el cuervo (con el ala abierta si sos Pro) y tu nombre", "Pro en una sola fila",
     "Tres ajustes del gancho", "Cuenta, privacidad, apariencia y sesión juntos en una subpantalla"])

capturar = phone("Capturar", f"""
  <div class="sheethead"><span class="muted">Cancelar</span><b>Nuevo hallazgo</b><span></span></div>
  <div class="write">{FEATHER}<span class="placeholder">¿Qué te quedó dando vueltas?</span></div>
  <div class="modes"><span>Voz</span><span>Link</span><span>Foto</span></div>
  <div class="cat">Biología ▾</div>
  <div class="btn">Guardar hallazgo</div>
""", None,
    ["El control segmentado del sistema (Texto · Voz · Link · Foto)",
     "Los chips de categoría con íconos y el campo de texto repetido con la misma categoría",
     "El botón gris deshabilitado"],
    ["Un solo campo grande con la pluma", "Voz, link y foto como tres palabras debajo",
     "La categoría sugerida en un solo chip que se toca para cambiar"])

audit = """
<h2>Lo genérico que encontré</h2>
<ul class="audit">
<li><b>138 íconos del sistema</b> repartidos en 30 pantallas (tacho, lápiz, compartir, tilde, sparkles, carpeta, lupa…). Propuesta: los del mundo del cuervo donde suman (ramita, gancho, herramienta escalonada, pluma) y texto donde no.</li>
<li><b>Íconos de categoría</b>: vienen del backend como símbolos del sistema (<code>symbol_ios</code>). Propuesta: sacarlos y mostrar la categoría en texto chico.</li>
<li><b>Pestañas Perfil y Capturar</b>: persona y «+» del sistema. Propuesta: la pluma para Perfil y la ramita con «+» para Capturar. La barra sigue siendo la del sistema, solo cambian los íconos.</li>
<li><b>Perfil</b> se ve como Ajustes de iOS: lista agrupada con encabezados grises.</li>
<li><b>Capturar</b> se ve como un formulario: control segmentado, chips y un campo repetido.</li>
<li><b>Paywall</b>: los círculos de selección de plan son los del sistema.</li>
<li><b>Mucho texto de ayuda</b> en Hoy, Colección y Proyectos que explica lo que la pantalla ya muestra.</li>
</ul>
<h2>Las reglas de la propuesta</h2>
<ul class="audit">
<li>Todas las pantallas con la misma estructura: título serif, un elemento principal, una lista como mucho y una sola acción.</li>
<li>Nada de íconos del sistema a la vista: formas del cuervo o texto.</li>
<li>Cada fila con dos niveles de texto como mucho. Lo demás, en el detalle.</li>
<li>Sin textos que expliquen la pantalla. Un solo rosa por pantalla, siempre sobre negro.</li>
</ul>
"""

css = """
:root{--bg:#E3E3DF;--surface:#ECECE9;--alt:#D5D5D0;--ink:#0E0E10;--muted:#5A5A5E;--border:#C6C6C0;--spark:#FF3EA5}
*{box-sizing:border-box}body{margin:0;background:#D9D9D4;color:var(--ink);font:15px/1.45 -apple-system,system-ui,sans-serif;padding:40px}
.intro{max-width:880px}h1,h2,.serif{font-family:Fraunces,Georgia,serif;font-weight:600}
h2{font-size:22px;margin:28px 0 10px}.audit li{margin:6px 0}code{font-size:13px}
.grid{display:flex;flex-wrap:wrap;gap:40px;margin-top:30px}
.screen{display:flex;gap:18px;width:560px}
.phone{position:relative;width:300px;height:640px;border-radius:44px;background:var(--bg);border:10px solid #111;overflow:hidden;flex:none}
.island{position:absolute;top:10px;left:50%;width:86px;height:24px;margin-left:-43px;background:#111;border-radius:14px}
.content{padding:58px 22px 0}
.content h1{font-size:30px;margin:4px 0 2px}
.muted{color:var(--muted)}.small{font-size:13px;margin:0 0 14px}
.date{color:var(--muted);font-size:13px;margin:6px 0 34px}.center{text-align:center}.hero{margin:0 0 18px}
.eyebrow{font-size:12px;letter-spacing:.08em;text-transform:uppercase;color:var(--muted);margin:0 0 14px}
.pair{display:flex;align-items:center;justify-content:space-between;font-family:Fraunces,Georgia,serif;font-size:19px;line-height:1.2;margin:0 0 30px}
.pair span:last-child{text-align:right}.pair i{font-style:normal;color:var(--muted)}
.btn{display:flex;align-items:center;justify-content:center;gap:10px;height:50px;border-radius:16px;background:var(--ink);color:#F2F2EF;font-weight:600;margin:0 0 26px}
.rowlink{display:flex;justify-content:space-between;padding:13px 0;border-bottom:1px solid var(--border);font-size:15px}
.rowlink.soft{border:none;background:var(--surface);border-radius:12px;padding:12px 14px;margin:0 0 6px}
.search{height:38px;border-radius:12px;background:var(--surface);color:var(--muted);padding:9px 14px;font-size:14px;margin:0 0 10px}
.item{display:flex;justify-content:space-between;gap:10px;padding:12px 0;border-bottom:1px solid var(--border)}
.item b{font-weight:600;font-size:15px}.item p{margin:2px 0 0;color:var(--muted);font-size:13px;line-height:1.35}
.item em{font-style:normal;font-size:11px;letter-spacing:.06em;text-transform:uppercase;color:var(--muted);white-space:nowrap;padding-top:3px}
.proj{justify-content:flex-start;align-items:center;gap:14px}.icon{width:34px;display:flex;justify-content:center}
.addrow{padding:14px 0;color:var(--ink);font-weight:600}
.profilehead{display:flex;align-items:center;gap:16px;margin:10px 0 18px}.profilehead b{font-family:Fraunces,Georgia,serif;font-size:24px}.profilehead p{margin:0}
.procard{display:flex;justify-content:space-between;background:var(--surface);border-radius:14px;padding:14px;font-weight:600;margin:0 0 8px}
.group{font-size:12px;letter-spacing:.08em;text-transform:uppercase;color:var(--muted);margin:18px 0 0}
.sheethead{display:flex;justify-content:space-between;font-size:15px;margin:0 0 26px}
.write{display:flex;gap:10px;align-items:flex-start;min-height:190px;border-bottom:1px solid var(--border);padding:4px 0 0}
.placeholder{font-family:Fraunces,Georgia,serif;font-size:21px;color:var(--muted);line-height:1.25}
.modes{display:flex;gap:22px;padding:14px 0 22px;font-weight:600;font-size:14px}
.cat{display:inline-block;border:1px solid var(--border);border-radius:999px;padding:6px 14px;font-size:14px;margin:0 0 40px}
.tabbar{position:absolute;bottom:14px;left:12px;right:12px;height:62px;border-radius:31px;background:rgba(236,236,233,.92);border:1px solid var(--border);display:flex;align-items:center;padding:0 8px}
.tab{flex:1;display:flex;flex-direction:column;align-items:center;gap:2px;font-size:9.5px;color:var(--muted)}.tab.on{color:var(--ink);font-weight:600}
.tab svg{height:20px;width:auto}
.fab{width:46px;height:46px;border-radius:23px;background:var(--ink);display:flex;align-items:center;justify-content:center;position:relative}
.fab b{position:absolute;right:7px;top:3px;color:#F2F2EF;font-size:14px}
.notes h3{font-family:Fraunces,Georgia,serif;font-size:22px;margin:0 0 6px}.notes h4{margin:12px 0 4px;font-size:12px;letter-spacing:.08em;text-transform:uppercase;color:var(--muted)}
.notes ul{margin:0;padding-left:18px;font-size:14px}.notes li{margin:4px 0}.out li::marker{content:"– "}.in li::marker{content:"+ "}
"""

html = f"""<!DOCTYPE html><html lang="es"><head><meta charset="utf-8"><title>Lumbre · Pantallas más simples</title>
<style>{css}</style></head><body>
<div class="intro"><h1>Pantallas más simples, una sola estética</h1>
<p>Propuesta para aprobar antes de tocar el código. Las cinco pantallas principales con la misma estructura, menos
información y sin íconos genéricos. Las formas son las del cuervo de la app.</p>{audit}</div>
<div class="grid">{hoy}{coleccion}{proyectos}{perfil}{capturar}</div>
</body></html>"""

(HERE / "index.html").write_text(html)
print("escrito", HERE / "index.html")
