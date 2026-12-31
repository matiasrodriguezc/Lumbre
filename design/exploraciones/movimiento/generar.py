"""Catálogo de movimiento del mundo del cuervo (propuesta para aprobar, 2026-12-30).

Cada momento de la app con su animación. Las formas salen de design/system/identidad/generar.py.
Reglas: un gesto a la vez, un solo rosa por pantalla (siempre sobre negro), nada se mueve con Reducir movimiento.
"""
import importlib.util
from pathlib import Path

from shapely.affinity import rotate, scale, translate
from shapely.geometry import Point, Polygon, box
from shapely.ops import unary_union

HERE = Path(__file__).parent
spec = importlib.util.spec_from_file_location("G", HERE.parents[1] / "system/identidad/generar.py")
G = importlib.util.module_from_spec(spec)
spec.loader.exec_module(G)
INK, SPARK = "var(--ink)", "var(--spark)"
T = G.taper

head, body = G.crow_parts()
_, body_open = G.crow_parts(True)
folded = G.folded_wing()
EYE, EYE_R, NECK = G.CROW_EYE, G.CROW_EYE_R, G.NECK
stem, other, hook = G.fork_parts()
tool = unary_union([stem, hook])
wing = G.crow_wing()
SHOULDER = G.WING_SHOULDER


def feather():
    """La pluma: cañón que se afina y un vexilo asimétrico con dos hendiduras. Elemento nuestro, como la ramita."""
    top = scale(Point(0, 0).buffer(1, 48), 23, 7.2).intersection(box(-30, -10, 30, 0))
    bot = scale(Point(0, 0).buffer(1, 48), 23, 4.8).intersection(box(-30, 0, 30, 10))
    vane = translate(unary_union([top, bot]), 35, 10)
    notches = unary_union([Polygon([(45, 1), (41.5, 9.6), (43.2, 1)]), Polygon([(25, 15.6), (29.5, 10.4), (27.4, 15.9)])])
    shaft = T([(1, 10.6), (14, 10.2), (36, 9.9), (58.5, 9.6)], 1.9, .7)
    return G.organic([vane.difference(notches), shaft], .5, .04)


FEATHER = feather()
FEATHER_VB = (60, 20)


def d(g):
    return G.path_d(g)


def path(g, cls="", fill=INK, extra=""):
    c = f' class="{cls}"' if cls else ""
    return f'<path{c} d="{d(g)}" fill="{fill}" fill-rule="evenodd"{extra}/>'


def crow(x, y, w, cls="", head_cls="", eye_cls="", asleep=False, with_wing=None):
    """El cuervo en su propio viewBox (120 × 112), para que las animaciones giren sobre el cuello o el ojo."""
    h = w * 112 / 120
    eye_fill = INK if asleep else SPARK
    wing_svg, body_svg = "", path(body)
    if with_wing:
        # con el ala animada: cuerpo con la cola corta y el ala plegada como pieza aparte, que entra o sale
        wing_svg = f'<g class="{with_wing}" style="transform-origin:{SHOULDER[0]}px {SHOULDER[1]}px">{path(wing)}</g>'
        body_svg = path(body_open) + f'<g class="{with_wing}-fold">{path(folded)}</g>'
    return (f'<svg class="{cls}" x="{x}" y="{y}" width="{w}" height="{h:.1f}" viewBox="0 0 120 112" overflow="visible">'
            f'{wing_svg}{body_svg}<g class="{head_cls}" style="transform-origin:{NECK[0]}px {NECK[1]}px">{path(head)}'
            f'<circle class="{eye_cls}" cx="{EYE[0]}" cy="{EYE[1]}" r="{EYE_R}" fill="{eye_fill}" style="transform-origin:{EYE[0]}px {EYE[1]}px"/></g></svg>')


def piece(g, x, y, w, vb, cls="", fill=INK, origin=None):
    """Una forma en su propio viewBox `vb` = (ancho, alto), ubicada en (x, y) con ancho w."""
    h = w * vb[1] / vb[0]
    o = f' style="transform-origin:{origin[0]}px {origin[1]}px"' if origin else ""
    return (f'<svg x="{x}" y="{y}" width="{w}" height="{h:.1f}" viewBox="0 0 {vb[0]} {vb[1]}" overflow="visible">'
            f'<g class="{cls}"{o}>{path(g, fill=fill)}</g></svg>')


def twig_g(length=60, bend=3, fork=True):
    return translate(G.twig(length, bend, fork, 5.0, 2.4), 6, 12)


TWIG_VB = (80, 24)
ground = '<rect x="20" y="132" width="200" height="2" rx="1" fill="var(--border)"/>'


def stage(body, h=150):
    return f'<svg class="st" viewBox="0 0 240 {h}" aria-hidden="true">{body}</svg>'


# ---------- las escenas ----------
S = {}

# Hoy
S["reveal"] = stage(
    piece(stem, 0, 40, 240, (240, 80), "fk-stem") + piece(other, 0, 40, 240, (240, 80), "fk-twig")
    + piece(hook, 0, 40, 240, (240, 80), "fk-hook", origin=G.KNOT)
    + f'<svg x="0" y="40" width="240" height="80" viewBox="0 0 240 80"><circle class="fk-dot" cx="{G.KNOT[0]}" cy="{G.KNOT[1]}" r="3.6" fill="{SPARK}" style="transform-origin:{G.KNOT[0]}px {G.KNOT[1]}px"/></svg>')
S["keep-hook"] = stage(ground + piece(tool, 70, 104, 110, (240, 80)) + crow(78, 20, 100, cls="land"))
S["discard"] = stage(ground + crow(132, 32, 96, head_cls="look-away") + piece(twig_g(56), 36, 100, 80, TWIG_VB, "drop", origin=(40, 12)))
# despertar: cabeza dormida que abre el ojo (dibujada con el contador despierto y un ojo que se abre)
tx, ty, s = G.fit(G.crow_head(True), (40, 40), 3)
awake = G.moved(G.crow_head(True), tx, ty, s)
ex, ey = (EYE[0] + tx) * s, (EYE[1] + ty) * s
S["wake"] = stage(f'<svg x="80" y="30" width="80" height="80" viewBox="0 0 40 40">{path(awake)}'
                  f'<circle class="lid" cx="{ex:.1f}" cy="{ey:.1f}" r="{(EYE_R + .2) * s:.2f}" fill="{INK}"/>'
                  f'<circle class="open" cx="{ex:.1f}" cy="{ey:.1f}" r="{EYE_R * s:.2f}" fill="{SPARK}" style="transform-origin:{ex:.1f}px {ey:.1f}px"/></svg>'
                  '<text x="120" y="132" text-anchor="middle" class="t">8:00</text>')
S["extra"] = stage("".join(piece(twig_g(44, 2, False), 40 + i * 56, 64, 56, TWIG_VB, "fill3" if i == 2 else "", fill=INK if i < 2 else "var(--border-strong)") for i in range(3))
                   + piece(twig_g(44, 2, False), 40 + 2 * 56, 64, 56, TWIG_VB, "fill3-ink"))
leaf = G.pandanus_leaf()
cut = translate(G.leaf_cut(), 0, 0)
cuts = "".join(f'<g class="cut c{i}">{path(translate(cut, 62 + i * 40, G.LEAF_EDGE), fill="var(--stage)")}</g>' for i in range(5))
S["leaf"] = stage(f'<svg x="10" y="30" width="220" height="58.7" viewBox="40 0 240 64">{path(leaf, fill="var(--border)")}{cuts}</svg>'
                  '<text x="120" y="118" text-anchor="middle" class="t">Tu semana</text>')
S["did-it-old"] = stage(f'<svg x="10" y="30" width="220" height="58.7" viewBox="40 0 240 64">{path(leaf, fill="var(--border)")}'
                    + "".join(f'<g>{path(translate(cut, 62 + i * 40, G.LEAF_EDGE), fill="var(--stage)")}</g>' for i in range(3))
                    + f'<g class="newcut">{path(translate(cut, 62 + 3 * 40, G.LEAF_EDGE), fill="var(--stage)")}</g></svg>'
                    '<text x="120" y="118" text-anchor="middle" class="t">Sí, hice algo</text>')

pic_trunk = box(150, 20, 230, 132).buffer(10, 6).intersection(box(140, 10, 240, 134))
pic_hole = Point(182, 82).buffer(15, 20)
S["did-it"] = stage(path(pic_trunk.difference(pic_hole), fill="var(--border-strong)") + '<circle cx="182" cy="82" r="15" fill="var(--ink)" opacity=".85"/>'
                    + f'<svg x="58" y="61" width="160" height="53.3" viewBox="0 0 240 80" overflow="visible"><g class="tug">{path(tool)}</g></svg>'
                    + '<text x="70" y="54" text-anchor="middle" class="t big pico">¡Picó!</text>')

# Captura y Colección
S["keep-twig"] = stage(ground + piece(twig_g(70), 86, 116, 90, TWIG_VB) + crow(86, 22, 100, cls="land"))
S["peck"] = stage(ground + crow(72, 22, 104, head_cls="peck"))
S["new-item"] = stage("".join(
    f'<g class="row r{i}"><svg x="40" y="{24 + i * 38}" width="40" height="12" viewBox="0 0 80 24">{path(twig_g(56))}</svg>'
    f'<rect x="92" y="{24 + i * 38}" width="{110 - i * 18}" height="8" rx="4" fill="var(--border-strong)"/>'
    f'<rect x="92" y="{36 + i * 38}" width="70" height="6" rx="3" fill="var(--border)"/></g>' for i in range(3)))
S["delete"] = stage(f'<g class="row"><svg x="40" y="62" width="40" height="12" viewBox="0 0 80 24" overflow="visible"><g class="drop" style="transform-origin:40px 12px">{path(twig_g(56))}</g></svg>'
                    f'<g class="fadeout"><rect x="92" y="62" width="110" height="8" rx="4" fill="var(--border-strong)"/><rect x="92" y="74" width="70" height="6" rx="3" fill="var(--border)"/></g></g>')
S["empty"] = stage(ground + crow(70, 30, 104, head_cls="tilt"))

# Proyectos
st = G.stepped_tool()
steps = [box(0, 0, 36, 27), box(36, 0, 68, 18), box(68, 0, 100, 9)]
S["new-project"] = stage(f'<svg x="40" y="50" width="160" height="43.2" viewBox="0 0 100 27">'
                         + "".join(f'<g class="step s{i}">{path(st.intersection(b))}</g>' for i, b in enumerate(steps)) + "</svg>")
trunk = unary_union([box(150, 30, 230, 130).buffer(10, 6)])
hole = Point(170, 82).buffer(14, 20)
S["add-project"] = stage(path(trunk.difference(hole), fill="var(--border-strong)")
                         + f'<circle cx="170" cy="82" r="14" fill="var(--ink)" opacity=".85"/>'
                         + f'<svg x="0" y="60" width="160" height="53.3" viewBox="0 0 240 80" overflow="visible"><g class="stash">{path(tool)}</g></svg>'
                         + path(trunk.difference(hole).intersection(box(150, 30, 230, 130)), fill="var(--border-strong)", extra=' class="front"'))

# Planificador
S["think"] = S["peck"]
S["method"] = stage("".join(f'<rect class="ms m{i}" x="{26 + i * 40}" y="{96 - i * 14}" width="36" height="{14 + i * 14}" rx="3" fill="var(--border-strong)"/>' for i in range(5))
                    + '<text x="120" y="134" text-anchor="middle" class="t">Apertura · Soñador · Realista · Tu opinión · Crítico</text>')
S["synth"] = stage(ground + crow(72, 22, 104, eye_cls="blink"))
S["trial-end"] = S["empty"]

# Pro
S["pro"] = stage(ground + crow(60, 18, 110, eye_cls="blink-late", with_wing="wing-open")
                 + piece(rotate(FEATHER, 20, origin=(30, 10)), 150, 30, 30, FEATHER_VB, "fall", origin=(30, 10))
                 + '<text x="120" y="148" text-anchor="middle" class="t big">Ya sos Pro</text>', h=156)

# Onboarding y sistema
S["interests"] = stage(ground + "".join(piece(rotate(twig_g(50, 2, i % 2 == 0), (-1) ** i * (8 + i * 4), origin=(40, 12)), 70 + i * 6, 112 - i * 7, 90, TWIG_VB, f"pile p{i}") for i in range(4)))
S["hour"] = S["wake"]
araucaria = G.organic([T([(-10, 128), (120, 120), (250, 126)], 6, 4)]
                      + [T([(x, 125 - (x - 120) ** 2 / 9000), (x + 9, 113 - (x - 120) ** 2 / 9000), (x + 13, 108 - (x - 120) ** 2 / 9000)], 3.2, 1.6)
                         for x in (0, 34, 160, 196, 228)]
                      + [T([(x, 125), (x + 7, 133), (x + 12, 136)], 2.8, 1.4) for x in (16, 178, 212)], 1, .2)
S["splash"] = stage(path(araucaria, fill="var(--border)")
                    + crow(68, 14, 100, cls="fly-in", head_cls="tilt-last", with_wing="flap"))
# la pluma que escribe: el cañón es la punta
quill = rotate(FEATHER, -35, origin=(1, 10.6))
S["write"] = stage('<path class="ink-line" d="M44 108 C70 102 96 112 122 104 S170 100 196 106" fill="none" stroke="var(--ink)" stroke-width="2.4" stroke-linecap="round" pathLength="100"/>'
                   + f'<g class="quill"><svg x="39.3" y="70.1" width="56" height="46.7" viewBox="-4 -30 60 50" overflow="visible">{path(quill)}</svg></g>'
                   + '<rect x="40" y="118" width="160" height="1.5" fill="var(--border)"/>')
S["refresh"] = stage('<rect x="30" y="96" width="180" height="8" rx="4" fill="var(--border-strong)"/><rect x="30" y="112" width="120" height="6" rx="3" fill="var(--border)"/>'
                     + piece(FEATHER, 96, 30, 48, FEATHER_VB, "sway", origin=(30, 10)))
S["back-online"] = stage(ground + piece(twig_g(46, 3, False), 46, 112, 70, TWIG_VB, "join-l") + piece(rotate(twig_g(40, -2, False), 180, origin=(40, 12)), 116, 112, 70, TWIG_VB, "join-r"))
S["error"] = stage(ground + piece(twig_g(46, 3, False), 30, 112, 70, TWIG_VB) + piece(rotate(twig_g(40, -2, False), 200, origin=(40, 12)), 100, 108, 60, TWIG_VB)
                   + crow(130, 32, 90, head_cls="tilt"))
tabs = G.tab_icons()


def tab(name, cls, x):
    g = tabs[name]
    tx, ty, s = G.fit(g, (100, 100), 6)
    return (f'<svg x="{x}" y="40" width="56" height="56" viewBox="0 0 100 100" overflow="visible">'
            f'<g class="{cls}" style="transform-origin:50px 50px">{path(G.moved(g, tx, ty, s))}</g></svg>')


S["tabs"] = stage(tab("tab-cuervo", "tb tb1", 30) + tab("tab-ramitas", "tb tb2", 92) + tab("tab-escalonada", "tb tb3", 154)
                  + '<text x="58" y="122" text-anchor="middle" class="t">Hoy</text><text x="120" y="122" text-anchor="middle" class="t">Colección</text>'
                    '<text x="182" y="122" text-anchor="middle" class="t">Proyectos</text>')

# ---------- el catálogo ----------
GROUPS = [
    ("Hoy", [
        ("reveal", "Hacé gancho", "Ya está. Las ramitas se juntan en el nudo y se talla el gancho; el rosa aparece en el nudo.", "900 ms", "Éxito, al aparecer el rosa", "Hunt y Gray 2004; Klump et al. 2015"),
        ("keep-hook", "Guardar el gancho", "El cuervo baja y queda parado sobre el gancho.", "450 ms", "Impacto suave al apoyarse", "Guarda la herramienta bajo la pata entre un uso y otro (Klump et al. 2015)"),
        ("discard", "No me sirve", "El cuervo suelta la ramita, que cae y se desvanece. Sin reproche: el cuervo mira para otro lado.", "500 ms", "Ninguno", None),
        ("wake", "Nuevo gancho a la mañana", "El contador estaba dormido: el ojo se abre a las 8:00 cuando hay gancho para hacer.", "400 ms", "Ninguno", None),
        ("extra", "Ganaste un gancho extra", "La tercera ramita pasa de gris a negro y el contador parpadea.", "500 ms", "Selección", None),
        ("leaf", "Tu semana", "En la tarjeta del domingo, los negativos de la semana aparecen uno por uno en la hoja.", "120 ms por negativo", "Ninguno", "Cada herramienta deja su negativo en la hoja (Hunt 2000)"),
        ("did-it", "¿Hiciste algo con esto? Sí", "¡Picó! El gancho tiembla en el hueco del tronco y sale con un tirón: la idea dio algo. No dibujamos la larva.", "500 ms", "Impacto suave en el tirón", "La larva muerde la punta y el cuervo la saca colgada (Bluff et al. 2010)"),
    ]),
    ("Captura y Colección", [
        ("keep-twig", "Guardar un hallazgo", "Ya está: el cuervo pisa la ramita en el aviso de \"Guardado\".", "450 ms", "Impacto suave", "Klump et al. 2015"),
        ("peck", "Conceptualizando y cargas largas", "El picoteo reemplaza a los spinners del sistema donde la espera es del cuervo: conceptualizar, importar notas, generar la tarjeta.", "1,1 s en bucle", "Ninguno", None),
        ("refresh", "Actualizar la lista", "Al tirar para actualizar, una pluma cae hamacándose en lugar del indicador del sistema.", "Mientras carga", "Ninguno", None),
        ("new-item", "Un hallazgo nuevo en la lista", "La fila entra desde arriba y la ramita se asienta.", "300 ms", "Ninguno", None),
        ("delete", "Borrar un hallazgo", "La ramita se cae de la fila y la fila se cierra.", "350 ms", "Ninguno", None),
        ("empty", "Colección vacía", "Ya está: el cuervo ladea la cabeza una vez, para mirar con un ojo.", "600 ms", "Ninguno", "Mira la punta de la herramienta con un ojo, el dominante (Martinho et al. 2014)"),
    ]),
    ("Proyectos", [
        ("new-project", "Crear un proyecto", "La herramienta escalonada se corta escalón por escalón, de la base a la punta.", "3 × 120 ms", "Selección por escalón", "Se hace con cortes sucesivos, cada uno más adentro (Hunt y Gray 2004)"),
        ("add-project", "Guardar un gancho en un proyecto", "El gancho entra en un hueco del tronco.", "450 ms", "Impacto suave", "También guarda la herramienta en un hueco (Klump et al. 2015)"),
    ]),
    ("Planificador", [
        ("think", "Pensando", "El picoteo, en lugar de los tres puntos, mientras llega la respuesta.", "1,1 s en bucle", "Ninguno", None),
        ("method", "Avanzar de paso", "Los cinco pasos del método como una herramienta escalonada: cada paso nuevo sube un escalón.", "250 ms", "Selección", None),
        ("write", "Escribir con tus palabras", "La pluma: al abrir un campo para escribir (¿Qué te gustó?, Tu opinión, tus principios), traza una línea una vez y queda como ícono del campo.", "600 ms", "Ninguno", None),
        ("synth", "Síntesis lista", "El cuervo parpadea una vez.", "300 ms", "Ninguno", None),
        ("trial-end", "Fin de la prueba", "Ya está: el ladeo, mirando con un ojo.", "600 ms", "Ninguno", "Martinho et al. 2014"),
    ]),
    ("Pro", [
        ("pro", "Ya sos Pro", "El cuervo estira el ala una vez y queda así: es el logo Pro. Se le suelta una pluma, que cae hamacándose, y después parpadea.", "700 ms + 1,2 s la pluma", "Éxito, con el ala abierta", None),
    ]),
    ("Onboarding y sistema", [
        ("splash", "Splash", "El cuervo llega volando desde la derecha, aletea, abre el ala para frenar, la pliega al posarse en una rama de araucaria y ladea la cabeza.", "1,2 s", "Ninguno", "Alas anchas, de ave de bosque (Kenward et al. 2004). La araucaria es paisaje de Nueva Caledonia, no un dato del cuervo"),
        ("interests", "Elegir intereses", "Cada interés que elegís suma una ramita a la pila.", "250 ms por ramita", "Selección", None),
        ("hour", "Elegir la hora", "El contador dormido se despierta a la hora que elegiste.", "400 ms", "Ninguno", None),
        ("error", "Error de carga", "Las ramitas partidas y el cuervo que las mira.", "600 ms", "Ninguno", None),
        ("back-online", "Volvió la conexión", "Las dos mitades de la ramita se juntan.", "350 ms", "Ninguno", None),
        ("tabs", "Pestañas", "Sin gesto (decidido el 2026-12-31): la barra de pestañas es del sistema y no se toca. Quedan los íconos del cuervo, quietos.", "—", "Selección (ya está)", None),
    ]),
]

css = (HERE.parent / "logo-pro/index.html").read_text().split("<style>")[1].split("</style>")[0] + """
:root{--ink:#0E0E10;--spark:#FF3EA5;--border:#C9C9C4;--border-strong:#8E8E8A;--card:#F7F7F3;--stage:#E3E3DF}
.grid{display:grid;grid-template-columns:repeat(auto-fill,minmax(280px,1fr));gap:16px}
.card{background:var(--card);border:1px solid #D6D6D0;border-radius:18px;padding:14px}
.card .st{width:100%;height:auto;background:#E3E3DF;border-radius:12px;display:block}
.card h3{font-size:16px;margin:12px 0 4px}.card p{font-size:14px;margin:0 0 8px}
.meta{font-size:12px;color:#55554F;display:grid;grid-template-columns:auto 1fr;gap:2px 8px}.meta b{color:#0E0E10;font-weight:600}
.src{font-size:12px;color:#55554F;margin-top:6px}
h2.g{font-family:Fraunces,Georgia,serif;font-size:26px;margin:36px 0 12px}
.t{font:12px -apple-system,system-ui,sans-serif;fill:#55554F}.t.big{font:600 16px Fraunces,Georgia,serif;fill:#0E0E10}
.bar{display:flex;gap:12px;align-items:center;margin-bottom:8px}
button{font:inherit;border:1px solid #8E8E8A;background:#F7F7F3;border-radius:999px;padding:8px 14px;cursor:pointer}
.rules{background:#F7F7F3;border:1px solid #D6D6D0;border-radius:18px;padding:18px 22px;margin-bottom:8px}
.rules li{margin:4px 0}
svg g,svg circle,svg svg{transform-box:view-box}
/* ciclo de 3,2 s para ver cada animación en loop */
.fk-stem{animation:fkL 3.2s cubic-bezier(.3,.7,.2,1) infinite}.fk-twig{animation:fkR 3.2s cubic-bezier(.3,.7,.2,1) infinite}
.fk-hook{animation:fkH 3.2s infinite}.fk-dot{animation:fkD 3.2s infinite}
@keyframes fkL{0%{transform:translateX(-60px)}20%,100%{transform:none}}
@keyframes fkR{0%{transform:translateX(60px);opacity:1}20%{transform:none;opacity:1}28%,100%{opacity:0}}
@keyframes fkH{0%,20%{opacity:0;transform:scale(.3)}30%,100%{opacity:1;transform:none}}
@keyframes fkD{0%,22%{opacity:0;transform:scale(0)}30%{opacity:1;transform:scale(1.5)}36%,100%{opacity:1;transform:scale(1)}}
.land{animation:land 3.2s cubic-bezier(.2,.8,.3,1) infinite}
@keyframes land{0%{transform:translateY(-70px);opacity:0}8%{opacity:1}22%{transform:translateY(0)}26%{transform:translateY(0) scaleY(.96)}30%,100%{transform:none}}
.drop{animation:drop 3.2s ease-in infinite}
@keyframes drop{0%,15%{transform:none;opacity:1}40%{transform:translateY(34px) rotate(28deg);opacity:0}100%{opacity:0}}
.look-away{animation:look 3.2s infinite}@keyframes look{0%,15%{transform:none}30%,80%{transform:rotate(9deg)}95%,100%{transform:none}}
.lid{animation:lid 3.2s infinite}@keyframes lid{0%,30%{opacity:1}31%,100%{opacity:0}}
.open{animation:open 3.2s infinite}@keyframes open{0%,30%{transform:scaleY(.1);opacity:0}31%{opacity:1}42%,100%{transform:none;opacity:1}}
.fill3-ink{animation:ink 3.2s infinite}@keyframes ink{0%,25%{opacity:0}40%,100%{opacity:1}}
.cut{opacity:0;animation:cut 3.2s infinite}
.c0{animation-delay:.1s}.c1{animation-delay:.22s}.c2{animation-delay:.34s}.c3{animation-delay:.46s}.c4{animation-delay:.58s}
@keyframes cut{0%{opacity:0}6%,85%{opacity:1}100%{opacity:0}}
.newcut{transform-origin:200px 20px;animation:newcut 3.2s infinite}
@keyframes newcut{0%,20%{opacity:0;transform:scaleY(0)}32%{opacity:1;transform:scaleY(1.15)}38%,100%{opacity:1;transform:none}}
.peck{animation:peck 1.1s ease-in-out infinite}@keyframes peck{0%,60%,100%{transform:none}30%{transform:rotate(-26deg)}}
.row{animation:row 3.2s infinite}.r1{animation-delay:.1s}.r2{animation-delay:.2s}
.r0{animation-name:rownew}@keyframes rownew{0%{transform:translateY(-14px);opacity:0}12%,100%{transform:none;opacity:1}}
@keyframes row{0%,100%{transform:none}}
.fadeout{animation:fade 3.2s infinite}@keyframes fade{0%,25%{opacity:1}45%,100%{opacity:0}}
.tilt{animation:tilt 3.2s infinite}@keyframes tilt{0%,10%{transform:none}22%{transform:rotate(-11deg)}36%,100%{transform:none}}
.tilt-late{animation:tilt2 3.2s infinite}@keyframes tilt2{0%,32%{transform:none}44%{transform:rotate(-11deg)}58%,100%{transform:none}}
.step{opacity:0;animation:step 3.2s infinite}.s1{animation-delay:.12s}.s2{animation-delay:.24s}
@keyframes step{0%{opacity:0;transform:translateY(4px)}8%,85%{opacity:1;transform:none}100%{opacity:0}}
.stash{animation:stash 3.2s cubic-bezier(.4,0,.2,1) infinite}
@keyframes stash{0%,10%{transform:none;opacity:1}40%{transform:translateX(150px);opacity:1}46%,100%{transform:translateX(160px);opacity:0}}
.ms{animation:ms 3.2s infinite}.m0{fill:var(--ink)}.m1{animation-delay:.3s}.m2{animation-delay:.6s}.m3{animation-delay:.9s}.m4{animation-delay:1.2s}
@keyframes ms{0%{fill:var(--border-strong)}10%,100%{fill:var(--ink)}}
.blink{animation:blink 3.2s infinite}@keyframes blink{0%,30%,40%,100%{transform:none}35%{transform:scaleY(.12)}}
.blink-late{animation:blink2 3.2s infinite}@keyframes blink2{0%,55%,63%,100%{transform:none}59%{transform:scaleY(.12)}}
.wing-open{animation:wing 3.2s cubic-bezier(.2,.9,.3,1.1) infinite}
@keyframes wing{0%,8%{transform:rotate(58deg) scale(.35);opacity:0}11%{transform:rotate(52deg) scale(.4);opacity:1}
24%{transform:rotate(-5deg) scale(1.04)}30%{transform:rotate(2deg) scale(.99)}35%,92%{transform:none;opacity:1}100%{transform:rotate(58deg) scale(.35);opacity:0}}
.pile{opacity:0;animation:pile 3.2s infinite}.p1{animation-delay:.25s}.p2{animation-delay:.5s}.p3{animation-delay:.75s}
@keyframes pile{0%{opacity:0;transform:translateY(-30px)}8%,85%{opacity:1;transform:none}100%{opacity:0}}
.join-l{animation:jl 3.2s cubic-bezier(.3,.7,.2,1) infinite}.join-r{animation:jr 3.2s cubic-bezier(.3,.7,.2,1) infinite}
@keyframes jl{0%,15%{transform:translateX(-14px) rotate(-8deg)}35%,100%{transform:none}}
@keyframes jr{0%,15%{transform:translateX(14px) rotate(8deg)}35%,100%{transform:none}}
.tb1{animation:tb 3.2s infinite}.tb2{animation:tb 3.2s .4s infinite}.tb3{animation:tb 3.2s .8s infinite}
@keyframes tb{0%,100%{transform:none}6%{transform:scale(.86)}14%{transform:scale(1.06)}20%{transform:none}}
.fly-in{animation:fly 3.2s cubic-bezier(.3,.6,.3,1) infinite}
@keyframes fly{0%{transform:translate(180px,-24px) rotate(-8deg);opacity:0}4%{opacity:1}
14%{transform:translate(120px,-26px) rotate(-6deg)}24%{transform:translate(60px,-20px) rotate(-6deg)}
31%{transform:translate(16px,-8px) rotate(5deg)}35%{transform:translate(0,-2px) rotate(3deg)}38%{transform:translate(0,0) scaleY(.95)}42%,100%{transform:none;opacity:1}}
.flap{animation:flap 3.2s infinite}
.flap-fold{animation:foldin 3.2s infinite}@keyframes foldin{0%,34%{opacity:0}40%,100%{opacity:1}}
.wing-open-fold{animation:foldout 3.2s infinite}@keyframes foldout{0%,9%{opacity:1}13%,92%{opacity:0}100%{opacity:1}}
@keyframes flap{0%{transform:none}4%{transform:scaleY(.22)}8%{transform:none}12%{transform:scaleY(.22)}16%{transform:none}
20%{transform:scaleY(.22)}24%{transform:none}31%{transform:rotate(-6deg) scale(1.03)}36%{transform:rotate(30deg) scale(.6);opacity:1}40%,100%{transform:rotate(58deg) scale(.35);opacity:0}}
.tilt-last{animation:tilt3 3.2s infinite}@keyframes tilt3{0%,50%{transform:none}62%{transform:rotate(-11deg)}76%,100%{transform:none}}
.fall{opacity:0;animation:fall 3.2s ease-in-out infinite}
@keyframes fall{0%,30%{opacity:0;transform:none}34%{opacity:1}48%{transform:translate(-28px,60px) rotate(-30deg)}
62%{transform:translate(12px,116px) rotate(18deg)}76%{transform:translate(-16px,166px) rotate(-26deg)}84%,92%{transform:translate(-8px,184px) rotate(-18deg);opacity:1}100%{opacity:0}}
.ink-line{stroke-dasharray:100;animation:inkl 3.2s cubic-bezier(.4,0,.3,1) infinite}
@keyframes inkl{0%,8%{stroke-dashoffset:100}46%,90%{stroke-dashoffset:0}100%{stroke-dashoffset:0;opacity:0}}
.quill{animation:quill 3.2s cubic-bezier(.4,0,.3,1) infinite}
@keyframes quill{0%,8%{transform:none}16%{transform:translate(38px,-6px)}24%{transform:translate(70px,2px)}32%{transform:translate(104px,-4px)}46%,90%{transform:translate(152px,0)}100%{transform:translate(152px,0);opacity:0}}
.sway{animation:sway 1.6s ease-in-out infinite alternate}
@keyframes sway{0%{transform:translate(-18px,0) rotate(-16deg)}100%{transform:translate(18px,14px) rotate(16deg)}}
.tug{animation:tug 3.2s cubic-bezier(.3,.7,.2,1) infinite}
@keyframes tug{0%,10%{transform:none}18%{transform:translateX(6px)}22%{transform:translateX(-4px)}26%{transform:translateX(5px)}
40%{transform:translate(-110px,-6px) rotate(-4deg)}46%,92%{transform:translate(-100px,0)}100%{transform:none}}
.pico{opacity:0;animation:pico 3.2s infinite}@keyframes pico{0%,36%{opacity:0;transform:translateY(4px)}44%,92%{opacity:1;transform:none}100%{opacity:0}}
.reduced *{animation:none!important;opacity:1}
.reduced .fk-twig,.reduced .lid,.reduced .fall,.reduced .flap,.reduced .wing-open-fold{opacity:0!important}
@media (prefers-reduced-motion:reduce){*{animation:none!important}}
"""
cards = []
for gname, items in GROUPS:
    cards.append(f'<h2 class="g">{gname}</h2><div class="grid">')
    for key, title, desc, dur, hap, src in items:
        cards.append(f'<div class="card">{S[key]}<h3>{title}</h3><p>{desc}</p>'
                     f'<div class="meta"><b>Duración</b><span>{dur}</span><b>Háptico</b><span>{hap}</span></div>'
                     + (f'<div class="src">Del cuervo real: {src}.</div>' if src else "") + '</div>')
    cards.append("</div>")
rules = ("<div class='rules'><b>Reglas</b><ul>"
         "<li>Un gesto a la vez. Si hay dos momentos juntos, gana el último.</li>"
         "<li>Un solo rosa por pantalla, siempre sobre negro: el ojo o el nudo.</li>"
         "<li>Con Reducir movimiento no se mueve nada: cada pantalla aparece en su estado final con un fundido de 200 ms.</li>"
         "<li>Hápticos: éxito solo en hacer gancho y en Pro; impacto suave al guardar; selección en pasos y elecciones. Nada más.</li>"
         "<li>La navegación, los sheets y los controles siguen siendo del sistema. Los fondos no se mueven.</li>"
         "<li>Del cuervo real solo contamos lo que tiene fuente. El ladeo es mirar con un ojo, como mira la punta de la herramienta (Martinho et al. 2014); el picoteo, el parpadeo y el ala estirada son gestos nuestros.</li>"
         "<li>Lado preferido: el cuervo sostiene el gancho siempre del mismo lado del pico, como cada cuervo real (Martinho et al. 2014).</li>"
         "<li>La pluma es el segundo elemento, junto a la ramita: aparece donde hay algo liviano (escribir, esperar una actualización, el ala de Pro). Nunca es rosa.</li>"
         "</ul></div>")
html = (f'<!doctype html><html lang="es"><head><meta charset="utf-8"><title>Lumbre · Movimiento</title><style>{css}</style></head><body><main>'
        '<h1>El movimiento del cuervo</h1><p class="lead">Cada momento de la app con su animación del mundo del cuervo, para que la identidad no viva solo en el reveal. '
        'Las animaciones se repiten para poder verlas; en la app pasan una vez. Propuesta para aprobar.</p>'
        '<div class="bar"><button id="rm" type="button">Reducir movimiento: no</button></div>' + rules + "".join(cards)
        + "</main><script>const b=document.getElementById('rm');b.onclick=()=>{const on=document.body.classList.toggle('reduced');"
          "b.textContent='Reducir movimiento: '+(on?'sí':'no')};</script></body></html>")
(HERE / "index.html").write_text(html)
print("escrito", HERE / "index.html", sum(len(i) for _, i in GROUPS), "momentos")
