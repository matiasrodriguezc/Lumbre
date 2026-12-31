"""Hoy antes de hacer gancho: alternativas a "el cuervo arriba y dos ramitas sueltas" (2026-12-31).

Sin adelantar el par (paso 95n). Un solo rosa: el ojo del cuervo. Formas de design/exploraciones/movimiento/generar.py.
"""
import importlib.util
from pathlib import Path

from shapely.geometry import Point, box
from shapely.ops import unary_union
from shapely.affinity import scale as sc, translate

HERE = Path(__file__).parent
spec = importlib.util.spec_from_file_location("M", HERE.parent / "movimiento/generar.py")
M = importlib.util.module_from_spec(spec)
spec.loader.exec_module(M)
G = M.G
crow, piece, path, twig_g = M.crow, M.piece, M.path, M.twig_g
stem, other, hook = M.stem, M.other, M.hook
FV = (240, 80)

def stage(body):
    return f'<svg class="st" viewBox="0 0 240 170" aria-hidden="true">{body}</svg>'

ground = '<rect x="30" y="150" width="180" height="1.5" rx=".75" fill="var(--border)"/>'

# A. Posado en la horquilla: las dos ramitas ya unidas en el nudo, el cuervo parado en el mango mirando el nudo.
# La horquilla espejada: el nudo a la izquierda, así el cuervo (que mira a la izquierda) mira el nudo.
fork = (piece(stem, 0, 0, 240, FV) + piece(other, 0, 0, 240, FV, fill="none")
        .replace('fill="none"', 'fill="var(--bg)" stroke="var(--ink)" stroke-width="2.2"'))
A = stage(f'<g transform="translate(240 82) scale(-1 1)">{fork}</g>' + crow(118, 58, 84, head_cls="tilt"))

# B. Juntó las dos: una ramita en el pico y la otra bajo la pata, sobre el suelo.
tw = twig_g(58)
B = stage(ground + piece(tw, 118, 136, 90, M.TWIG_VB) + crow(70, 60, 100, head_cls="tilt")
          + piece(twig_g(46, fork=False), 52, 83, 66, M.TWIG_VB, origin=(40, 12)))

# C. El tronco con un hueco: el cuervo arriba, mirando adentro. El gancho sale de ahí en el reveal.
log = G.organic([box(20, 0, 220, 34)], 8, .2)
bark = unary_union([G.taper([(40, 10), (90, 12)], 1.6, .8), G.taper([(120, 24), (178, 22)], 1.6, .8),
                    G.taper([(60, 26), (95, 27)], 1.4, .7)])
hole = sc(Point(0, 0).buffer(1, 32), 13, 8.5)
C = stage(f'<svg x="0" y="112" width="240" height="40" viewBox="0 0 240 40">'
          f'<path d="{M.d(log)}" fill="var(--bg)" stroke="var(--ink)" stroke-width="2.2"/>'
          f'{path(bark, fill="var(--ink)")}{path(translate(hole, 84, 17), fill="var(--ink)")}</svg>'
          + crow(104, 38, 80, head_cls="peek"))

# D. Solo el cuervo, grande y quieto, sobre la rama de araucaria; el par llega en el reveal.
D = stage(piece(G.araucaria_branch(), 0, 118, 240, (240, 40)) + crow(72, 30, 104, head_cls="tilt"))

# E. Como en la vida real: el cuervo llega volando a un arbusto, elige una horquilla viva (dos ramitas que salen de un
# nudo, todavía en la planta) y se inclina con el pico en el nudo, a punto de cortarla (Hunt y Gray 2004; Klump et al.
# 2015). El gancho se arma recién en el reveal.
perch = G.taper([(-6, 128), (120, 121), (246, 126)], 7, 5)
NODE = (88, 99)
fork_live = G.organic([perch,
                       G.taper([(66, 124), (78, 112), NODE], 3.6, 3.0),
                       G.taper([NODE, (74, 82), (58, 66)], 3.0, 1.6),
                       G.taper([NODE, (96, 80), (100, 62)], 2.6, 1.4),
                       G.taper([(170, 124), (186, 112), (194, 104)], 2.6, 1.3),
                       G.taper([(20, 126), (12, 114), (8, 106)], 2.6, 1.3)], 1, .2)
E = stage(path(fork_live)
          + '<g class="fly-in"><g class="lean" style="transform-origin:133px 122px">'
          + crow(96, 53, 80, head_cls="peck", with_wing="flap") + '</g></g>')

OPTS = [
    ("E · Llega y elige la horquilla", "Como en la vida real: el cuervo llega volando a un arbusto, mira la horquilla con un ojo y se inclina con el pico en el nudo, a punto de cortarla. El gancho se talla en el reveal, al tocar el botón.", E),
    ("A · Posado en la horquilla", "Las dos ramitas ya están unidas en el nudo y el cuervo, parado en el mango, mira dónde va a tallar. Una sola pieza en vez de dos cosas flotando.", A),
    ("B · Ya juntó las dos", "Una ramita en el pico y la otra bajo la pata: tiene el material y falta hacer el gancho. Es el gesto real de pisar la herramienta (Klump et al. 2015).", B),
    ("C · Algo en el tronco", "El cuervo arriba de un tronco, mirando el hueco. No muestra nada del par: el gancho sale del hueco en el reveal, como en «¡Picó!».", C),
    ("D · Solo el cuervo", "Lo más quieto: el cuervo en la rama de araucaria, que ya es la escena del inicio, y nada más. Las ramitas aparecen recién en el reveal.", D),
]

cards = "".join(
    f'<figure class="card"><div class="phone">{s}<p class="ready">Tenés un gancho para hacer</p>'
    f'<div class="btn">HACÉ GANCHO</div></div><figcaption><b>{t}</b><span>{c}</span></figcaption></figure>'
    for t, c, s in OPTS)

html = f'''<!DOCTYPE html><html lang="es"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Hoy antes de hacer gancho</title><style>
:root{{--ink:#0E0E10;--spark:#FF3EA5;--border:#C9C9C4;--bg:#E3E3DF}}
body{{margin:0;background:#F2F2EE;font:15px/1.45 -apple-system,system-ui,sans-serif;color:var(--ink)}}
main{{max-width:1180px;margin:0 auto;padding:40px 24px 64px}}
h1{{font:600 30px/1.1 Georgia,serif;margin:0 0 8px}} .lead{{color:#5b5b58;max-width:720px;margin:0 0 28px}}
.grid{{display:grid;grid-template-columns:repeat(auto-fill,minmax(260px,1fr));gap:22px}}
.card{{margin:0}} .phone{{background:var(--bg);border-radius:26px;padding:22px 18px 20px;border:1px solid var(--border)}}
.st{{width:100%;display:block}} .ready{{text-align:center;font-weight:600;margin:14px 0 12px}}
.btn{{background:var(--ink);color:#fff;text-align:center;border-radius:3px;padding:13px;font:600 12px/1 -apple-system,sans-serif;letter-spacing:.12em}}
figcaption{{padding:12px 4px 0;display:flex;flex-direction:column;gap:4px}} figcaption span{{color:#5b5b58;font-size:14px}}
.tilt{{animation:tilt 4s ease-in-out infinite}}
.fly-in{{animation:fly 5s cubic-bezier(.3,.6,.3,1) infinite}}
@keyframes fly{{0%{{transform:translate(180px,-40px) rotate(-8deg);opacity:0}}4%{{opacity:1}}14%{{transform:translate(120px,-40px) rotate(-6deg)}}24%{{transform:translate(60px,-30px) rotate(-6deg)}}31%{{transform:translate(16px,-10px) rotate(5deg)}}35%{{transform:translate(0,-2px) rotate(3deg)}}38%{{transform:translate(0,0) scaleY(.95)}}42%,100%{{transform:none;opacity:1}}}}
.flap{{animation:flap 5s infinite}}.flap-fold{{animation:foldin 5s infinite}}
@keyframes foldin{{0%,34%{{opacity:0}}40%,100%{{opacity:1}}}}
@keyframes flap{{0%{{transform:none}}4%{{transform:scaleY(.22)}}8%{{transform:none}}12%{{transform:scaleY(.22)}}16%{{transform:none}}20%{{transform:scaleY(.22)}}24%{{transform:none}}31%{{transform:rotate(-6deg) scale(1.03)}}36%{{transform:rotate(30deg) scale(.6);opacity:1}}40%,100%{{transform:rotate(58deg) scale(.35);opacity:0}}}}
.lean{{animation:lean 5s ease-in-out infinite}}
@keyframes lean{{0%,62%{{transform:none}}74%,94%{{transform:rotate(-26deg)}}100%{{transform:none}}}}
.peck{{animation:peck 5s ease-in-out infinite}}
@keyframes peck{{0%,44%{{transform:none}}50%,58%{{transform:rotate(-12deg)}}62%,78%{{transform:none}}81%{{transform:rotate(-8deg)}}84%,87%{{transform:none}}90%{{transform:rotate(-8deg)}}93%,100%{{transform:none}}}}
.still .fly-in,.still .flap,.still .flap-fold,.still .lean,.still .peck{{animation-play-state:paused}} .peek{{animation:peek 3s ease-in-out infinite}}
@keyframes tilt{{0%,70%,100%{{transform:rotate(0)}}78%,92%{{transform:rotate(-14deg)}}}}
@keyframes peek{{0%,55%,100%{{transform:rotate(0)}}65%,85%{{transform:rotate(-28deg)}}}}
@media (prefers-reduced-motion:reduce){{.tilt,.peek,.fly-in,.flap,.lean,.peck{{animation:none}}.flap{{opacity:0}}.flap-fold{{opacity:1}}}}
</style></head><body><main><h1>Hoy, antes de hacer gancho</h1>
<p class="lead">Alternativas a «el cuervo arriba y dos ramitas sueltas». La E es la de la vida real; las otras cuatro quedan para comparar. El texto pasa a «Tenés un gancho para hacer». Ninguna adelanta qué dos hallazgos se unen, y el único rosa es el ojo del cuervo. El cuervo de cada escena reemplaza al contador de arriba.</p>
<div class="grid">{cards}</div></main></body></html>'''
(HERE / "index.html").write_text(html)
print("ok")
