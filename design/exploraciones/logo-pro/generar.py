"""Alternativas del logo para Pro (exploración, 2026-12-30). Usa las formas de design/system/identidad/generar.py.

El cuervo guarda la herramienta bajo la pata o en un hueco entre un uso y otro (Klump et al. 2015).
Regla de marca: un solo rosa por pantalla, siempre sobre negro.
"""
import importlib.util
import math
from pathlib import Path

from shapely.affinity import affine_transform, rotate, scale, translate
from shapely.ops import unary_union

HERE = Path(__file__).parent
spec = importlib.util.spec_from_file_location("G", HERE.parents[1] / "system/identidad/generar.py")
G = importlib.util.module_from_spec(spec)
spec.loader.exec_module(G)
INK, GRAY, GRAPH, BONE, SPARK = G.NEURON, G.GRAY, G.GRAPHITE, G.BONE, G.SPARK
MID = "#8E8E8A"  # border-strong: el brillo del plumaje, sin colores nuevos

crow_g, eye = G.crow()
stem, other, hook = G.fork_parts()
tool = unary_union([stem, hook])


def tool_at(width, x, y, angle=0):
    """La herramienta (mango + gancho) acostada, de `width` de ancho, con su borde izquierdo en x y su base en y."""
    kx, ky = G.KNOT
    t = rotate(tool, math.degrees(math.atan2(20, 136)), origin=(kx, ky))
    minx, miny, maxx, maxy = t.bounds
    s = width / (maxx - minx)
    t = scale(t, s, s, origin=(minx, maxy))
    t = translate(t, x - minx, y - maxy)
    return rotate(t, angle, origin=(x, y)) if angle else t


def P(g, fill, tx=0, ty=0, s=1):
    return f'<path d="{G.path_d(g, tx, ty, s)}" fill="{fill}" fill-rule="evenodd"/>'


def svg(w, h, body, size=None):
    wh = f' width="{size[0]}" height="{size[1]}"' if size else ""
    return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {w} {h}"{wh}>{body}</svg>'


def eye_dot(tx=0, ty=0, s=1, fill=SPARK):
    return f'<circle cx="{(eye[0] + tx) * s:.2f}" cy="{(eye[1] + ty) * s:.2f}" r="{G.CROW_EYE_R * s:.2f}" fill="{fill}"/>'


# El cuervo parado sobre su herramienta: las patas terminan en y ≈ 108.5; la herramienta va justo abajo.
pro_tool = tool_at(92, 18, 116)
pro_shape = unary_union([crow_g, pro_tool])


def mark(bg, ink, w=140, h=124, pad=8):
    tx, ty, s = G.fit(pro_shape, (w, h), pad)
    return svg(w, h, f'<rect width="{w}" height="{h}" fill="{bg}"/>' + P(pro_shape, ink, tx, ty, s) + eye_dot(tx, ty, s))


def icon(bg, ink, shape, sheen=False):
    tx, ty, s = G.fit(shape, (1024, 1024), 1024 * 0.1)
    body = f'<rect width="1024" height="1024" rx="228" fill="{bg}"/>' + P(shape, ink, tx, ty, s)
    if sheen:
        # Reflejo en el ala: tres trazos en gris claro sobre el negro, sin sumar rosa.
        for d, w, o in [("M64 62 Q80 66 94 80", 2.6, .9), ("M62 70 Q76 76 88 88", 1.8, .65), ("M60 78 Q70 84 80 94", 1.2, .45)]:
            body += (f'<path d="{d}" fill="none" stroke="{MID}" stroke-width="{w}" stroke-linecap="round" opacity="{o}" '
                     f'transform="translate({tx * s:.2f},{ty * s:.2f}) scale({s:.4f})"/>')
    return svg(1024, 1024, body + eye_dot(tx, ty, s))


# El momento de la compra, en cuatro cuadros: la herramienta en el suelo, el cuervo baja, la pisa, "Ya sos Pro".
def frame(dy, show_text=False):
    w, h = 200, 220
    tx, ty, s = G.fit(pro_shape, (w, 160), 16)
    crow_part = P(crow_g, INK, tx, ty + dy, s) + eye_dot(tx, ty + dy, s)
    body = f'<rect width="{w}" height="{h}" fill="{GRAY}"/>' + P(pro_tool, INK, tx, ty, s) + crow_part
    if show_text:
        body += f'<text x="{w / 2}" y="196" text-anchor="middle" font-family="Fraunces, Georgia, serif" font-size="20" fill="{INK}">Ya sos Pro</text>'
    return svg(w, h, body)


frames = [frame(-140), frame(-40), frame(0), frame(0, True)]

# Insignia: la herramienta escalonada o el gancho, chicos, al lado del nombre.
def badge(shape_kind):
    if shape_kind == "gancho":
        # Chico, solo el nudo y el gancho: la herramienta entera es demasiado larga para 22 px.
        from shapely.geometry import box
        g = tool.intersection(box(118, 0, 240, 80))
    else:
        g = rotate(G.stepped_tool(), -45, origin=(0, 0))
    tx, ty, s = G.fit(g, (22, 22), 1)
    return svg(22, 22, P(g, INK, tx, ty, s), size=(22, 22))


def profile_row(kind):
    return (f'<div class="row"><div class="avatar">M</div><div><b>Matías {badge(kind)}</b>'
            f'<span>Lumbre Pro · se renueva el 30 de enero</span></div></div>')


cards = [
    ("1. El momento de la compra",
     "Una sola vez, al terminar de pagar: el cuervo baja, deja el gancho bajo la pata y queda parado sobre él. Dura lo mismo que el reveal y cierra con el háptico.",
     '<div class="film">' + "".join(f'<div>{f}</div>' for f in frames) + "</div>"),
    ("2. La marca Pro",
     "El cuervo parado sobre su gancho. Queda fija en el Perfil, en el bloque “ya sos Pro” y en el splash. El ojo rosa es el único rosa; el gancho va en negro.",
     '<div class="pair">' + mark(GRAY, INK) + mark(GRAPH, BONE) +
     '<div class="small">' + mark(GRAY, INK, 58, 52, 4) + mark(GRAY, INK, 29, 26, 2) + "</div></div>"),
    ("3. Íconos de app para elegir",
     "En Pro se puede cambiar el ícono de la pantalla de inicio. Al lado, el de siempre.",
     '<div class="icons">'
     + f'<figure>{icon(GRAY, INK, crow_g)}<figcaption>El de siempre</figcaption></figure>'
     + f'<figure>{icon(GRAY, INK, pro_shape)}<figcaption>Con el gancho</figcaption></figure>'
     + f'<figure>{icon(GRAPH, BONE, crow_g)}<figcaption>Grafito</figcaption></figure>'
     + f'<figure>{icon(GRAY, INK, crow_g, sheen=True)}<figcaption>Brillo en el ala</figcaption></figure>'
     + "</div>"),
    ("4. Insignia junto al nombre",
     "En el Perfil, en negro y del tamaño de la letra. Sin dorado ni estrellas.",
     '<div class="rows">' + profile_row("gancho") + profile_row("escalonada") + "</div>"),
]

css = """
body{margin:0;background:#EDEDE8;color:#0E0E10;font:16px/1.5 -apple-system,system-ui,sans-serif}
main{max-width:980px;margin:0 auto;padding:40px 24px 80px}
h1{font-family:Fraunces,Georgia,serif;font-weight:600;font-size:36px;margin:0 0 6px}
.lead{color:#55554F;margin:0 0 32px}
section{background:#F7F7F3;border:1px solid #D6D6D0;border-radius:20px;padding:24px;margin-bottom:24px}
h2{font-size:20px;margin:0 0 4px}p{margin:0 0 18px;color:#55554F}
.film{display:grid;grid-template-columns:repeat(4,1fr);gap:12px}.film svg{width:100%;height:auto;border-radius:14px;display:block}
.pair{display:flex;gap:16px;align-items:center;flex-wrap:wrap}.pair>svg{width:240px;height:auto;border-radius:14px}
.small{display:flex;gap:16px;align-items:end}.small svg{border-radius:8px}
.small svg:first-child{width:58px;height:52px}.small svg:last-child{width:29px;height:26px}
.icons{display:grid;grid-template-columns:repeat(4,1fr);gap:16px}.icons figure{margin:0;text-align:center}
.icons svg{width:100%;max-width:170px;height:auto;filter:drop-shadow(0 2px 6px rgba(0,0,0,.12))}
figcaption{font-size:14px;color:#55554F;margin-top:6px}
.rows{display:grid;gap:12px;max-width:420px}
.row{display:flex;gap:14px;align-items:center;background:#E3E3DF;border-radius:16px;padding:14px 16px}
.row b{display:flex;gap:8px;align-items:center;font-size:18px}.row span{font-size:14px;color:#55554F}
.avatar{width:48px;height:48px;border-radius:50%;background:#0E0E10;color:#EDEDE8;display:grid;place-items:center;font-weight:600}
"""
html = (f'<!doctype html><html lang="es"><head><meta charset="utf-8"><title>Lumbre · Logo Pro</title><style>{css}</style></head><body><main>'
        '<h1>El logo para Pro</h1><p class="lead">Cuatro alternativas con las formas del sistema: el cuervo de pico de cincel y la herramienta de la horquilla. '
        'Un solo rosa por pantalla, siempre sobre negro. El cuervo guarda la herramienta bajo la pata o en un hueco entre un uso y otro (Klump et al. 2015).</p>'
        + "".join(f'<section><h2>{t}</h2><p>{d}</p>{b}</section>' for t, d, b in cards) + "</main></body></html>")
(HERE / "index.html").write_text(html)
print("escrito", HERE / "index.html")
