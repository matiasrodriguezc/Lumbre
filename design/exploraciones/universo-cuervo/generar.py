"""Exploración del universo del cuervo (paso 95b). Reusa las formas de generar.py."""
import math, random, sys
from pathlib import Path
sys.path.insert(0, "/Users/matiasrodriguezc/Desktop/GitHub/Lumbre/design/system/identidad")
import generar as G
from shapely.geometry import Point, Polygon, box
from shapely.affinity import rotate, translate, scale
from shapely.ops import unary_union

OUT = Path("/Users/matiasrodriguezc/Desktop/GitHub/Lumbre/design/exploraciones/universo-cuervo")
INK, GRAY, DORM, LINK, SPARK, GRAPH = "#0E0E10", "#E3E3DF", "#D5D5D0", "#C6C6C0", "#FF3EA5", "#2A2A2C"

body = Polygon(G.sample_path(G.CROW)).buffer(0)
legs = [G.taper([(59.5, 97.5), (59.5, 108.5)], 3, 3), G.taper([(66.5, 97), (66.5, 108.5)], 3, 3)]
CROW_SOLID = G.organic([body, *legs], 1.0, 0.04)
EYE, EYE_R = G.CROW_EYE, G.CROW_EYE_R

def d(g, tx=0, ty=0, s=1): return G.path_d(g, tx, ty, s)
def svg(w, h, body, bg=None):
    b = f'<rect width="{w}" height="{h}" fill="{bg}"/>' if bg else ""
    return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {w} {h}">{b}{body}</svg>'
def P(g, fill=INK, extra=""): return f'<path d="{d(g)}" fill="{fill}" fill-rule="evenodd" {extra}/>'

def twig(length=60, bend=4, fork=True, seed=1, w0=5.0, w1=2.2):
    """Ramita: un palito que se afina, con un leve codo y, a veces, una horquilla corta."""
    pts = [(0, 0), (length * .38, -bend * .7), (length * .72, -bend), (length, -bend * .5)]
    parts = [G.taper(pts, w0, w1)]
    if fork:
        a = pts[1]
        parts.append(G.taper([a, (a[0] + length * .2, a[1] - length * .13)], w0 * .6, w1 * .8))
    return G.organic(parts, 1.0, .3)

def hook_tool(seed=3):
    """La herramienta: dos ramitas encastradas y un gancho en la punta."""
    a = twig(64, 3, fork=False, seed=seed, w0=7, w1=4)
    b = translate(twig(60, -3, fork=False, seed=seed + 1, w0=7, w1=4), 56, 0)
    hook = G.taper([(115, 1), (122, 0), (126, -6), (121, -12)], 4.2, 2.6)
    collar = Point(60, 0).buffer(5.2, 8)
    return G.organic([a, b, hook, collar], .8, .25), (60, 0)

NECK = (50, 47)
def crow(eye="hole", tilt=0):
    """tilt: grados de ladeo de la cabeza sola, sobre el cuello."""
    g = CROW_SOLID
    if tilt:
        headpart = g.intersection(box(0, 0, 76, 47))
        rest = g.difference(box(0, 0, 76, 47))
        headpart = rotate(headpart, tilt, origin=NECK)
        g = G.organic([headpart, rest, Point(NECK).buffer(8, 10), Point((64, 46)).buffer(7.5, 10), Point((58, 50)).buffer(8, 10)], 1.4, .05)
    c = rotate(Point(EYE), tilt, origin=NECK) if tilt else Point(EYE)
    if eye == "hole": g = g.difference(c.buffer(EYE_R, 16))
    if eye == "closed":
        g = g.difference(G.taper([(c.x - 3.6, c.y + .6), (c.x + 3.6, c.y + .6)], 1.6, 1.6))
    return g

def eye_dot(tilt=0, r=EYE_R + .2):
    c = Point(EYE)
    if tilt: c = rotate(c, tilt, origin=(56, 104))
    return f'<circle cx="{c.x:.1f}" cy="{c.y:.1f}" r="{r:.1f}" fill="{SPARK}"/>'

def head():
    """Recorte de cabeza y pico, para íconos chicos."""
    h = CROW_SOLID.intersection(box(0, 0, 74, 60))
    return G.organic([h], .6, .1)

files = {}
# ---------- 1. Hallazgo = ramita ----------
tw = [twig(70, b, seed=i, fork=f) for i, (b, f) in enumerate([(5, True), (-4, True), (3, False)])]
body1 = ""
for i, t in enumerate(tw):
    body1 += f'<g transform="translate({20 + i * 4},{30 + i * 34}) rotate({[-8, 6, -3][i]})">{P(t)}</g>'
files["ramitas"] = svg(120, 130, body1)

# ---------- 2. Reveal: dos ramitas → herramienta ----------
tool, joint = hook_tool()
left, right = twig(64, 3, fork=False, seed=3, w0=7, w1=4), translate(twig(60, -3, fork=False, seed=4, w0=7, w1=4), 56, 0)
frames = []
for k, (dx, lit) in enumerate([(26, False), (10, False), (0, True), (0, True)]):
    if k < 3:
        g = unary_union([translate(left, -dx, 0), translate(right, dx, 0)])
        art = P(g)
    else:
        art = P(tool)
    star = ""
    if lit:
        s = 0.9 if k == 2 else 0.62
        star = (f'<g transform="translate({joint[0] - 12 * s},{joint[1] - 12 * s - 13}) scale({s})">'
                f'<path d="{G.STAR}" fill="{SPARK}"/></g>')
    frames.append(svg(150, 40, f'<g transform="translate(12,24)">{art}{star}</g>'))
for i, f in enumerate(frames): files[f"reveal-{i+1}"] = f

# ---------- 3. Fondo: el monte (ramitas caídas, quietas) ----------
rng = random.Random(7)
items, placed = [], []
W, H = 390, 300
tries = 0
while len(items) < 18 and tries < 4000:
    tries += 1
    x, y = rng.uniform(-10, W), rng.uniform(-10, H)
    if any(math.dist((x, y), p) < 70 for p in placed): continue
    placed.append((x, y))
    t = twig(rng.uniform(40, 70), rng.uniform(-6, 6), fork=rng.random() < .6, seed=rng.randint(0, 999), w0=4.6, w1=2.0)
    t = rotate(t, rng.uniform(0, 180), origin=(0, 0))
    items.append(translate(t, x, y))
monte = unary_union(items)
files["fondo-monte"] = svg(W, H, P(monte, DORM), bg=GRAY)

# Variante: el cuervo posado en una rama, la rama cruza el lienzo (para splash/onboarding)
branch = G.organic([G.taper([(-10, 250), (120, 232), (260, 238), (400, 222)], 9, 5),
                    G.taper([(120, 232), (170, 200), (205, 192)], 5, 2.4),
                    G.taper([(260, 238), (300, 262), (330, 268)], 4.5, 2.2)], 1.2, .3)
c = scale(crow("hole"), .55, .55, origin=(0, 0)); c = translate(c, 70, 172)
e = Point(EYE[0] * .55 + 70, EYE[1] * .55 + 172)
files["fondo-rama"] = svg(W, H, P(branch, DORM) + P(c) + f'<circle cx="{e.x:.1f}" cy="{e.y:.1f}" r="{(EYE_R+.2)*.55:.1f}" fill="{SPARK}"/>', bg=GRAY)

# ---------- 4. Contador de chispas ----------
hd = head()
hd_hole = hd.difference(Point(EYE).buffer(EYE_R, 16))
hd_closed = hd.difference(G.taper([(EYE[0] - 3.6, EYE[1] + .6), (EYE[0] + 3.6, EYE[1] + .6)], 1.6, 1.6))
def hd_svg(g, fill=INK, dot=True):
    tx, ty, s = G.fit(g, (40, 40), 3)
    body = f'<path d="{d(g, tx, ty, s)}" fill="{fill}" fill-rule="evenodd"/>'
    if dot: body += f'<circle cx="{(EYE[0]+tx)*s:.1f}" cy="{(EYE[1]+ty)*s:.1f}" r="{(EYE_R+.2)*s:.1f}" fill="{SPARK}"/>'
    return svg(40, 40, body)
files["meter-despierto"] = hd_svg(hd_hole)
files["meter-dormido"] = svg(40, 40, "") .replace("</svg>", "") + hd_svg(hd_closed, fill="#B9B9B3", dot=False)[hd_svg(hd_closed, fill="#B9B9B3", dot=False).index('>')+1:]
small = twig(26, 2, fork=True, seed=11, w0=3.4, w1=1.6)
def twig_icon(fill):
    tx, ty, s = G.fit(small, (30, 30), 3)
    return svg(30, 30, f'<g transform="rotate(-35 15 15)"><path d="{d(small, tx, ty, s)}" fill="{fill}"/></g>')
files["meter-ramita-llena"] = twig_icon(INK)
files["meter-ramita-vacia"] = twig_icon("#C6C6C0")

# ---------- 5. Íconos de pestaña ----------
def icon(g, dot=False, rot=0):
    tx, ty, s = G.fit(g, (100, 100), 8)
    b = f'<g transform="rotate({rot} 50 50)"><path d="{d(g, tx, ty, s)}" fill="{INK}" fill-rule="evenodd"/></g>'
    return svg(100, 100, b)
files["tab-hoy"] = icon(G.organic([hd], .6, .1).difference(Point(EYE).buffer(EYE_R * .95, 16)))
sticks = [translate(G.taper([(0, 0), (L * .5, -1.5), (L, 0)], 9, 6), dx, dy)
          for L, dx, dy in [(64, 6, -22), (84, 0, 0), (58, 14, 22)]]
bundle = G.organic(sticks, 1.0, .4)
files["tab-coleccion"] = icon(bundle, rot=-40)
tool_big = G.organic([G.taper([(0, 0), (60, -2), (100, 0)], 10, 7), Point(52, -1).buffer(8, 8),
                      G.taper([(100, 0), (110, -1), (114, -10), (108, -19)], 7, 5)], 1.5, .4)
files["tab-proyectos"] = icon(tool_big, rot=-45)

# ---------- 6. Estados vacíos ----------
def scene(parts_svg, w=240, h=150): return svg(w, h, parts_svg)
def placed_crow(x, y, s, tilt=0, eye="hole", dot=True, fill=INK):
    g = translate(scale(crow(eye, tilt), s, s, origin=(0, 0)), x, y)
    out = P(g, fill)
    if dot:
        c = rotate(Point(EYE), tilt, origin=NECK) if tilt else Point(EYE)
        out += f'<circle cx="{c.x*s+x:.1f}" cy="{c.y*s+y:.1f}" r="{(EYE_R+.2)*s:.1f}" fill="{SPARK}"/>'
    return out
ground = G.taper([(20, 136), (220, 136)], 2, 2)
files["vacio-coleccion"] = scene(P(ground, LINK) + placed_crow(80, 30, .95, tilt=-9))
t1 = translate(rotate(twig(56, 3, seed=31), -4, origin=(0, 0)), 18, 120)
t2 = translate(rotate(twig(52, -3, seed=32), 184, origin=(0, 0)), 222, 112)
files["vacio-antes"] = scene(P(ground, LINK) + P(t1) + P(t2) + placed_crow(98, 34, .8, eye="closed", dot=False))
brk1 = translate(twig(46, 3, fork=False, seed=41), 40, 118)
brk2 = translate(rotate(twig(40, -2, fork=False, seed=42), 18, origin=(0, 0)), 100, 112)
files["vacio-sin-conexion"] = scene(P(ground, LINK) + P(brk1, "#9A9A95") + P(brk2, "#9A9A95") + placed_crow(140, 30, .8, tilt=6))
loose = "".join(P(translate(rotate(twig(44, (-1) ** i * 3, seed=50 + i), a, origin=(0, 0)), x, y))
                for i, (x, y, a) in enumerate([(26, 126, -6), (84, 130, 4), (150, 124, -10)]))
files["vacio-proyectos"] = scene(P(ground, LINK) + loose + placed_crow(176, 52, .62, tilt=-12))

# ---------- 7. Cargando: picoteo (3 cuadros) ----------
for i, t in enumerate([0, 22, 0]):
    g = translate(scale(crow("hole", t), .5, .5, origin=(0, 0)), 30, 6)
    c = rotate(Point(EYE), t, origin=NECK) if t else Point(EYE)
    files[f"cargando-{i+1}"] = svg(120, 70, P(G.taper([(10, 62), (110, 62)], 1.6, 1.6), LINK) + P(g) +
                                   f'<circle cx="{c.x*.5+30:.1f}" cy="{c.y*.5+6:.1f}" r="{(EYE_R+.2)*.5:.1f}" fill="{SPARK}"/>')

# ---------- 8. Cabeza ladeada (curiosidad), tres ángulos ----------
for t in (0, -9, -16):
    files[f"ladeo{t}"] = svg(130, 120, placed_crow(4, 4, 1.0, tilt=t))

for name, s in files.items(): (OUT / f"{name}.svg").write_text(s)
print(len(files), "archivos")

# ---------- 2b. Reveal "roce": dos ramitas se cruzan y salta la chispa ----------
ta = twig(80, 3, fork=True, seed=61, w0=7, w1=3.6)
tb = twig(80, -3, fork=True, seed=62, w0=7, w1=3.6)
def crossed(angle_gap, dx):
    a = rotate(ta, 18 - angle_gap, origin=(40, 0)); a = translate(a, 30 - dx, 30)
    b = rotate(tb, 162 + angle_gap, origin=(40, 0)); b = translate(b, 40 + dx, 30)
    return a, b
for k, (gap, dx, lit) in enumerate([(14, 38, False), (4, 12, False), (0, 0, True), (0, 0, True)]):
    a, b = crossed(gap, dx)
    star = ""
    if lit:
        s = 1.0 if k == 2 else 0.7
        star = f'<g transform="translate({70 - 12 * s},{30 - 12 * s - (8 if k == 3 else 2)}) scale({s})"><path d="{G.STAR}" fill="{SPARK}"/></g>'
    glow = ""
    (OUT / f"roce-{k+1}.svg").write_text(svg(140, 60, glow + P(a) + P(b) + star))
print("roce ok")


# ---------- Cuervo animable: cabeza y cuerpo por separado ----------
def crow_parts():
    hp = CROW_SOLID.intersection(box(0, 0, 76, 47))
    hp = G.organic([hp, Point(NECK).buffer(8, 10), Point((64, 46)).buffer(7.5, 10)], 1.2, .05)
    rest = G.organic([CROW_SOLID.difference(box(0, 0, 76, 47)), Point((58, 50)).buffer(8, 10), Point(NECK).buffer(8, 10)], 1.2, .05)
    return hp.difference(Point(EYE).buffer(EYE_R, 16)), rest
hp, rest = crow_parts()
anim = (f'<g class="cuerpo"><path d="{d(rest)}" fill="{INK}"/></g>'
        f'<g class="cabeza" style="transform-origin:{NECK[0]}px {NECK[1]}px"><path d="{d(hp)}" fill="{INK}" fill-rule="evenodd"/>'
        f'<circle class="ojo" cx="{EYE[0]}" cy="{EYE[1]}" r="{EYE_R + .2}" fill="{SPARK}" style="transform-origin:{EYE[0]}px {EYE[1]}px"/></g>')
(OUT / "cuervo-animable.svg").write_text(svg(120, 112, anim))
# ramitas sueltas para animar el roce
(OUT / "roce-a.svg").write_text(P(rotate(ta, 18, origin=(40, 0))))
(OUT / "roce-b.svg").write_text(P(rotate(tb, 162, origin=(40, 0))))
print("anim ok")
