"""Logo Pro, segunda vuelta: algo más avanzado que el gancho (exploración, 2026-12-30).

Cada opción sale de un hecho con fuente (design/exploraciones/universo-cuervo/investigacion.md).
Un solo rosa por pantalla, siempre sobre negro: el ojo.
"""
import importlib.util
from pathlib import Path

from shapely.affinity import rotate, scale, translate
from shapely.geometry import Point, Polygon
from shapely.ops import unary_union

HERE = Path(__file__).parent
spec = importlib.util.spec_from_file_location("G", HERE.parents[1] / "system/identidad/generar.py")
G = importlib.util.module_from_spec(spec)
spec.loader.exec_module(G)
INK, GRAY, GRAPH, BONE, SPARK = G.NEURON, G.GRAY, G.GRAPHITE, G.BONE, G.SPARK
T = G.taper
crow_g, eye = G.crow()
GROUND = 112


def stick(x0, x1, y, w0=4.2, w1=3.0, bend=0.0):
    return T([(x0, y), ((x0 + x1) / 2, y - bend), (x1, y)], w0, w1)


# A. Metaherramienta (Taylor et al. 2007): un palito corto en el pico para alcanzar uno largo.
meta = unary_union([crow_g, T([(24, 40), (8, 54), (-6, 68)], 3.6, 3.0), stick(-56, 8, GROUND, 4.6, 3.4, 1.5)])

# B. Herramientas en cadena (Wimpenny et al. 2009): hasta tres, cada una alcanza la siguiente.
chain = unary_union([crow_g, stick(-26, -6, GROUND, 3.6, 3.0), stick(-58, -30, GROUND, 4.0, 3.2),
                     stick(-100, -62, GROUND, 4.4, 3.4)])

# C. Herramienta compuesta (von Bayern et al. 2018; 4 de 8 cuervos encastraron piezas): bajo la pata.
parts = [T([(18, GROUND), (54, GROUND)], 6.4, 6.4), T([(54, GROUND), (86, GROUND)], 4.4, 4.4),
         T([(86, GROUND), (112, GROUND)], 3.0, 2.6),
         Point(54, GROUND).buffer(4.4, 12), Point(86, GROUND).buffer(3.4, 12)]
compound = unary_union([crow_g, G.organic(parts, 0.6, 0.1)])

# D. Herramienta escalonada (Hunt y Gray 2004): la de más operaciones de las tres de Pandanus. En el pico.
st = scale(G.stepped_tool(), -0.52, 0.52, origin=(0, 0))
st = translate(rotate(st, -40, origin=(0, 0)), 28, 38)
stepped = unary_union([crow_g, st])

# E. Alas abiertas: sin herramienta, el cuervo se estira. Alas anchas, de ave de bosque (Kenward et al. 2004).
wing = Polygon([(60, 54), (64, 40), (74, 26), (90, 12), (108, 4), (120, 4), (116, 12), (124, 14), (118, 22),
                (126, 26), (116, 32), (122, 38), (108, 42), (112, 48), (96, 54), (86, 62)])
wings = G.organic([crow_g.union(Point(eye).buffer(G.CROW_EYE_R + .1, 16)), wing], 1.2, 0.05)
wings = wings.difference(Point(eye).buffer(G.CROW_EYE_R, 16))

OPTS = [
    ("A", "Metaherramienta", "Un palito corto en el pico para alcanzar uno largo: una herramienta para conseguir otra. "
     "Seis de siete cuervos intentaron la secuencia correcta en el primer intento (Taylor et al. 2007). Pro = herramientas que te consiguen más.", meta),
    ("B", "Herramientas en cadena", "Tres palitos, cada uno más largo: con el corto se alcanza el mediano y con el mediano, el largo. "
     "Cuatro de siete cuervos resolvieron la cadena de tres (Wimpenny et al. 2009). Se lee como niveles.", chain),
    ("C", "Herramienta compuesta", "Piezas que se encastran en una más larga, bajo la pata. Cuatro de ocho cuervos combinaron piezas sin ayuda "
     "(von Bayern et al. 2018). La más \"ingeniería\".", compound),
    ("D", "Herramienta escalonada", "La de Pandanus, la que más operaciones lleva de las tres que hace el cuervo (Hunt y Gray 2004), en el pico. "
     "Ojo: ya es el ícono de Proyectos.", stepped),
    ("E", "Alas abiertas", "Sin herramienta: el cuervo estirando el ala. Más presencia y más premium, pero se aleja de la historia de las herramientas.", wings),
]


def P(g, fill, tx=0, ty=0, s=1):
    return f'<path d="{G.path_d(g, tx, ty, s)}" fill="{fill}" fill-rule="evenodd"/>'


def eye_dot(tx, ty, s):
    return f'<circle cx="{(eye[0] + tx) * s:.2f}" cy="{(eye[1] + ty) * s:.2f}" r="{G.CROW_EYE_R * s:.2f}" fill="{SPARK}"/>'


def tile(g, bg, ink, w, h, pad, rx=0):
    tx, ty, s = G.fit(g, (w, h), pad)
    return (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {w} {h}" width="{w}" height="{h}">'
            f'<rect width="{w}" height="{h}" rx="{rx}" fill="{bg}"/>{P(g, ink, tx, ty, s)}{eye_dot(tx, ty, s)}</svg>')


css = (HERE / "index.html").read_text().split("<style>")[1].split("</style>")[0]
css += """
.opt{display:grid;grid-template-columns:260px 1fr;gap:24px;align-items:center}
.opt .big svg{width:260px;height:auto;border-radius:16px}
.sizes{display:flex;gap:16px;align-items:end;margin-top:12px}
.sizes svg{border-radius:10px}
.sizes .icon svg{width:120px;height:120px;filter:drop-shadow(0 2px 6px rgba(0,0,0,.12))}
"""
sections = []
for key, name, desc, g in OPTS:
    sections.append(
        f'<section><div class="opt"><div class="big">{tile(g, GRAY, INK, 260, 220, 18)}</div><div><h2>{key}. {name}</h2><p>{desc}</p>'
        f'<div class="sizes"><div class="icon">{tile(g, GRAY, INK, 120, 120, 14, 27)}</div>'
        f'{tile(g, GRAPH, BONE, 120, 120, 14, 27)}{tile(g, GRAY, INK, 58, 58, 5, 13)}{tile(g, GRAY, INK, 29, 29, 2, 7)}</div></div></div></section>')
html = (f'<!doctype html><html lang="es"><head><meta charset="utf-8"><title>Lumbre · Logo Pro (2)</title><style>{css}</style></head><body><main>'
        '<h1>Más pro que el gancho</h1><p class="lead">Cinco opciones a partir de lo más avanzado que se le conoce al cuervo de Nueva Caledonia. '
        'Cada una con su fuente; el ojo sigue siendo el único rosa.</p>' + "".join(sections) + "</main></body></html>")
(HERE / "opciones-2.html").write_text(html)
print("escrito", HERE / "opciones-2.html")
