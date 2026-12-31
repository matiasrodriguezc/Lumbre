"""Segunda vuelta del universo del cuervo: alternativas al roce y a la palabra "chispa".
Se corre desde cualquier lado con el python que tiene shapely. Escribe index.html al lado."""
import math, sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "system/identidad"))
import generar as G
from shapely.geometry import Point, Polygon, box
from shapely.affinity import rotate, translate, scale
from shapely.ops import unary_union

OUT = Path(__file__).resolve().parent
INK, SPARK, DORM, LINE, SURF = "#0E0E10", "#FF3EA5", "#D5D5D0", "#C6C6C0", "#ECECE8"

def d(g, tx=0, ty=0, s=1): return G.path_d(g, tx, ty, s)
def P(g, fill=INK, extra=""): return f'<path d="{d(g)}" fill="{fill}" fill-rule="evenodd" {extra}/>'
def svg(w, h, body): return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {w} {h}" width="{w}" height="{h}">{body}</svg>'
def dot(x, y, r, fill=SPARK): return f'<circle cx="{x}" cy="{y}" r="{r}" fill="{fill}"/>'
T = G.taper

# 1. La horquilla: dos ramitas se juntan en un nudo; del nudo se talla el gancho.
STEM = [(26, 60), (100, 47), (172, 35)]
KNOT = (176, 34)
def stem(dx=0, rot=0):
    return rotate(translate(T(STEM, 9, 7), dx, 0), rot, origin=(100, 47))
def other(pts, w0=4.6, w1=7):
    return T(pts, w0, w1)
HOOK = T([KNOT, (190, 20), (206, 12), (220, 16), (224, 28), (216, 38)], 8, 3.4)
horq = [
    svg(240, 80, P(stem(-30, 6)) + P(translate(other([(236, 72), (190, 46)]), 4, 4))),
    svg(240, 80, P(unary_union([stem(), other([(234, 66), (180, 37)]), Point(KNOT).buffer(6.5, 12)]))),
    svg(240, 80, P(unary_union([stem(), other([(200, 50), (180, 37)], 5, 7), Point(KNOT).buffer(8.5, 12)]))),
    svg(240, 80, P(unary_union([stem(), HOOK, Point(KNOT).buffer(8.5, 12)])) + dot(*KNOT, 3.4)),
]

# 2. La pesca: el gancho entra en el tronco, la larva muerde la punta y sale colgada.
LOG = unary_union([box(160, 4, 236, 76).buffer(4, 4)])
HOLE = unary_union([box(150, 30, 200, 50), Point(200, 40).buffer(10, 16)])
def tool(dx):
    t = unary_union([T([(10 + dx, 52), (90 + dx, 44), (150 + dx, 40)], 7, 5.5),
                     T([(150 + dx, 40), (160 + dx, 34), (168 + dx, 36), (167 + dx, 43)], 5.5, 2.6)])
    return t
def larva(x, y):
    segs = unary_union([Point(x + i * 6.4, y + 4 + math.sin(i * .9) * 2.2).buffer(6.2 - i * .45, 12) for i in range(7)])
    return segs
def logs(t, lv=None, bite=None, show_tool=True):
    body = P(LOG.difference(HOLE), DORM)
    if show_tool:
        body += P(t)
    if lv is not None:
        body += P(lv, SURF, f'stroke="{INK}" stroke-width="1.6"')
    if bite:
        body += dot(*bite, 2.8)
    return svg(240, 80, body)
pesca = [
    logs(tool(-40)),
    logs(tool(4)),
    logs(tool(4).difference(LOG.difference(HOLE)) if False else tool(4), None),
    logs(tool(-40), larva(124, 40), bite=(122, 40)),
]
# el segundo y el tercero: la punta adentro del hueco (el tronco tapa lo que entró)
def inside(dx):
    t = tool(dx)
    visible = t.difference(LOG.difference(HOLE))
    return svg(240, 80, P(LOG.difference(HOLE), DORM) + P(visible))
pesca[1], pesca[2] = inside(10), inside(30)

# 3. El plumaje con luz: el cuervo con reflejos en el ala (solo para splash u onboarding).
head, rest = G.crow_parts()
crow_body = P(rest) + P(head)
sheen = "".join(f'<path d="{p}" fill="none" stroke="{SPARK}" stroke-width="{w}" stroke-linecap="round" opacity="{o}"/>'
                for p, w, o in [("M64 62 Q80 66 94 80", 2.4, 1), ("M62 70 Q76 76 88 88", 1.6, .75), ("M60 78 Q70 84 80 94", 1.1, .5)])
plumaje = svg(120, 112, crow_body + sheen + dot(*G.CROW_EYE, G.CROW_EYE_R))
plumaje_ojo = svg(120, 112, crow_body + dot(*G.CROW_EYE, G.CROW_EYE_R))

# 4. La hoja de pandano: cada idea tallada deja su negativo; la hoja es el historial.
def leaf(cuts):
    outline = Polygon([(6, 40), (60, 22), (200, 16), (340, 22), (394, 36), (340, 52), (200, 58), (60, 54)])
    spines = unary_union([Polygon([(x, 19 - (x % 3)), (x + 5, 13), (x + 8, 18)]) for x in range(30, 380, 22)])
    g = unary_union([outline, spines])
    for i, (x, steps) in enumerate(cuts):
        notch = unary_union([box(x + j * 7, 10, x + 26 - j * 7 + 30, 22 + j * 8) for j in range(steps)])
        g = g.difference(notch)
    return g
hoja = svg(400, 70, P(leaf([(40, 1), (110, 2), (180, 3), (250, 2)]), DORM) + P(box(0, 0, 0.1, 0.1)))
hoja_hoy = svg(400, 70, P(leaf([(40, 1), (110, 2), (180, 3), (250, 2)]), DORM)
               + P(translate(T([(0, 0), (20, -6), (44, -8)], 5, 2.6), 322, 52)))

css = (OUT.parents[0] / "universo-cuervo/pagina.css").read_text()
anim = """
.film{display:grid;grid-template-columns:repeat(4,1fr);gap:10px}.film .card{padding:12px}.film svg{width:100%;height:auto}
.n{font-size:12px;color:var(--muted)}
.pick td:first-child{font-weight:600;white-space:nowrap}
"""
def film(frames, caps):
    return '<div class="film">' + "".join(f'<div class="card">{f}<p class="n">{c}</p></div>' for f, c in zip(frames, caps)) + "</div>"

html = f"""<!doctype html><html lang="es"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Universo del cuervo · segunda vuelta</title><style>{css}{anim}</style><main>
<span class="tag">Exploración · para elegir</span>
<h1>Qué hace el cuervo cuando junta dos cosas</h1>
<p class="lead">El roce no convence: dos ramitas cruzadas no parecen fuego, y el cuervo no tiene nada que ver con el fuego. La investigación (<code>../universo-cuervo/investigacion.md</code>) trae algo mejor y verdadero: <b>el cuervo talla el gancho en el nudo donde se juntan dos ramitas</b>.</p>

<h2>A. La horquilla</h2>
<p>El cuervo elige una horquilla, corta una de las dos ramitas debajo del nudo y talla la madera de la unión hasta dejar un gancho (Hunt y Gray 2004; Klump et al. 2015). En Lumbre: un hallazgo es el mango, el otro se vuelve el gancho, y el nudo donde se unen es la idea nueva. El rosa queda en el nudo, sobre negro.</p>
{film(horq, ["Dos ramitas de mundos distintos", "Se juntan en un nudo", "El cuervo corta lo que sobra", "Del nudo sale el gancho"])}

<h2>B. La pesca</h2>
<p>Con el gancho, el cuervo sondea un tronco podrido; la larva muerde la punta y sale colgada (Bluff et al. 2010; Rutz et al. 2010). Los investigadores lo llaman pescar. En Lumbre: cada mañana el cuervo pesca con tus hallazgos, y "picó" cuando sale la idea. El rosa va donde muerde, sobre la punta negra.</p>
{film(pesca, ["El gancho llega al tronco", "Entra en el hueco", "Sondea", "¡Picó!"])}

<p>Las dos se pueden encadenar: la horquilla arma el gancho (la combinación) y la pesca saca la idea (el reveal). Para 900 ms alcanza con una; la otra puede vivir en el onboarding.</p>

<h2>Más rasgos para jugar</h2>
<div class="grid g2">
  <div class="card"><div class="art">{plumaje}</div><h3>El plumaje con luz</h3><p class="cap">Negro con reflejos violeta y azul cuando le da buena luz (fuentes secundarias coincidentes). Para el splash o el onboarding: el reflejo en rosa, siempre sobre el negro del ala. Es lo único del animal que se acerca a "lumbre": la luz sobre el negro.</p></div>
  <div class="card"><div class="art">{hoja_hoy}</div><h3>La hoja de pandano</h3><p class="cap">Cuando el cuervo arranca una herramienta escalonada de la hoja, deja su negativo, que dura años (Hunt 2000; Hunt y Gray 2004). Para el historial: cada idea pasada es un hueco tallado en la hoja.</p></div>
  <div class="card"><h3>El pico de cincel</h3><p class="cap">Casi recto arriba, con la mandíbula de abajo más gruesa y curvada hacia arriba (Kenward 2004; Matsui 2016). Afinaría la silueta del logo para que no sea un cuervo genérico.</p></div>
  <div class="card"><h3>Un solo ojo en la punta</h3><p class="cap">Mira la punta de la herramienta con su ojo dominante (Martinho 2014). Sostiene el ojo rosa como único color: el ojo que mira lo que está haciendo.</p></div>
  <div class="card"><h3>Los padres dejan herramientas</h3><p class="cap">El primer año, los juveniles usan las herramientas que descartan los padres (Holzhaider 2010). Para el onboarding: "te dejamos las primeras ramitas" con hallazgos de ejemplo.</p></div>
  <div class="card"><h3>Cuida más lo que le costó</h3><p class="cap">Guarda la herramienta bajo la pata o en un hueco, y cuida más los ganchos que le costó hacer (Klump 2015, 2021). Sostiene el gesto de pisar la ramita y un "guardado especial" para ideas trabajadas.</p></div>
</div>

<h2>Cómo se podría llamar</h2>
<table class="pick">
<tr><th>Palabra</th><th>De dónde sale</th><th>Cómo suena en la app</th><th>En inglés</th></tr>
<tr><td>Gancho</td><td>La herramienta que talla. Y en el Río de la Plata, "hacer gancho" es presentar a dos que no se conocían.</td><td>"Tu gancho de hoy", "Tallar el gancho", "Guardar gancho"</td><td>hook (también: lo que engancha de una idea)</td></tr>
<tr><td>Pesca</td><td>Cómo saca la larva: la larva muerde y sale colgada.</td><td>"La pesca de hoy", "¡Picó!", "Lo que picó esta semana"</td><td>catch ("today's catch")</td></tr>
<tr><td>Nudo</td><td>La unión de las dos ramitas, donde se talla el gancho.</td><td>"Tu nudo de hoy", "Atar"</td><td>knot</td></tr>
<tr><td>Chispa</td><td>No sale del cuervo: sale del nombre Lumbre.</td><td>Como hoy</td><td>spark</td></tr>
</table>
<p>Ojo con el nombre: si "chispa" se va, Lumbre pierde la palabra que lo unía al resto. El lazo que queda es la luz sobre el plumaje.</p>
</main></html>"""
(OUT / "index.html").write_text(html)
print("ok", OUT / "index.html")
