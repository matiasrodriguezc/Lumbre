"""Dibuja los escenarios de Lumbre para la web y las capturas de tienda: el monte del cuervo y los lugares donde
aparecen los hallazgos. Usa las mismas formas y el mismo "facetado orgánico" que design/system/identidad/generar.py
(ramas que se afinan, uniones blandas, contorno en tramos rectos, rellenos planos), así que importa sus funciones.

Uso, desde la raíz del repo (requiere shapely 2, como generar.py):
    python3 web/scripts/escenas.py

Escribe en web/assets/img/:
    escena-monte.svg      el monte: una araucaria con sus pisos y una mata de pandano, muy quietos (1200 × 240)
    lugar-lectura.svg     un libro abierto, un lápiz, una pila de libros y una taza a medio tomar; una ramita entre
                          las hojas (280 × 200)
    lugar-calle.svg       una esquina con un farol y un banco con un abrigo encima y un vaso al pie; una pluma en el banco
    lugar-museo.svg       una pared con un solo cuadro (una ramita), un banco con un cuaderno abierto y un bolso al pie
    lugar-cocina.svg      una mesada con un frasco, una taza y un repasador colgando; una ramita en el frasco

Los lugares son vividos, no de catálogo (docs/diseno-app.md, U4): alguien estuvo ahí hace un rato y dejó sus cosas.
Siguen siendo pocos objetos y mucho aire.

Reglas (design/system/README.md): todo en grises, la única pieza en tinta es la señal de marca (la ramita o la
pluma) y ningún rosa, para que el ojo del cuervo siga siendo el único rosa de cada vista. Sin caras ni personas.
La araucaria es paisaje de Nueva Caledonia, no un dato del cuervo (investigacion.md, "Del lugar, no del cuervo").
"""
import math
import sys
from pathlib import Path

REPO = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(REPO / "design/system/identidad"))
import generar as g  # noqa: E402
from shapely.affinity import rotate, scale, translate  # noqa: E402
from shapely.geometry import Point, Polygon, box  # noqa: E402
from shapely.ops import unary_union  # noqa: E402

OUT = REPO / "web/assets/img"
# Roles con los valores del tema gris de fallback: las piezas se usan en <img>, donde no llegan las variables.
STYLE = ("<style>.n-surface{fill:var(--surface,#ECECE9)}.n-dormant{fill:var(--surface-alt,#D5D5D0)}"
         ".n-link{fill:var(--border,#C6C6C0)}.n-strong{fill:var(--border-strong,#76767A)}"
         ".n-active{fill:var(--ink,#0E0E10)}</style>")


def rr(x0, y0, x1, y1, r):
    """Rectángulo de esquinas blandas, facetado como el resto."""
    return box(x0 + r, y0 + r, x1 - r, y1 - r).buffer(r, 4).simplify(0.15)


def curve(d, w0, w1, steps=16):
    return g.taper(g.sample_path(d, steps), w0, w1)


def soft(parts, fillet=1.0, facet=0.2):
    return g.organic(parts if isinstance(parts, list) else [parts], fillet, facet)


def layers(items):
    """[(rol, forma)] → paths, en orden de pintado."""
    return "".join(f'<path class="n-{role}" d="{g.path_d(geom)}"/>' for role, geom in items if not geom.is_empty)


def write(name, w, h, items, title):
    body = f"<title>{title}</title>{STYLE}{layers(items)}"
    svg = f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {w} {h}" width="{w}" height="{h}">{body}</svg>\n'
    (OUT / name).write_text(svg, encoding="utf-8")
    print("escrito", (OUT / name).relative_to(REPO), f"({len(svg.encode()) / 1024:.1f} KB)")


def ground(w, y, x0=20, x1=None):
    return g.taper([(x0, y), (x1 if x1 is not None else w - 20, y)], 2, 2)


def hallazgo(length=64, angle=0.0, x=0.0, y=0.0):
    """La ramita del hallazgo (la misma de las listas de la app), con la base en (x, y)."""
    return g.place(g.twig(length=length, bend=4, fork=True, w0=5.0, w1=2.2), angle, x, y)


def pluma(angle=0.0, x=0.0, y=0.0, k=1.0):
    return g.place(scale(g.feather(), k, k, origin=(0, 0)), angle, x, y)


# ---------- el monte ----------

def araucaria(x, top, bottom, tiers, reach, w0=11, w1=6):
    """Una araucaria vista de cerca: el tronco derecho y los pisos horizontales de ramas. Cada rama cae apenas y
    sube en la punta, cubierta de ramitas cortas y apretadas que suben, como la rama del splash
    (generar.araucaria_branch)."""
    parts = [g.taper([(x, bottom), (x, top)], w0, w1)]
    for y, k in zip(tiers, reach):
        for side in (-1, 1):
            tip = (x + side * k, y - 8)
            parts.append(g.taper(g.sample_path(f"M{x} {y} C{x + side * k * .35} {y + 7} {x + side * k * .8} {y + 6} "
                                               f"{tip[0]} {tip[1]}", 14), 6.5, 2.2))
            n = max(4, int(k / 9))
            for i in range(n):
                t = 0.16 + 0.8 * i / (n - 1)
                bx = x + side * k * t
                by = y + 6.5 * (1 - (2 * t - 1) ** 2) * (1 - t * .3) - 8 * t ** 3
                up = 6 + 5 * (1 - t)
                parts.append(g.taper([(bx, by), (bx + side * 2.5, by - up * .6), (bx + side * 5, by - up)], 3.8, 1.8))
                parts.append(g.taper([(bx, by), (bx + side * 3.5, by + 4.5)], 3.4, 1.8))
    return soft(parts, 1.0, 0.25)


def pandanus(crown, leaves):
    """Una copa de pandano: hojas largas y angostas, casi rectas, que salen en abanico de un punto y se doblan en la
    punta; las de abajo cuelgan."""
    cx, cy = crown
    parts = [Point(crown).buffer(6, 10)]
    for ang, length, droop, w in leaves:
        a = math.radians(ang)
        ex, ey = cx + length * math.cos(a), cy + length * math.sin(a)
        mx, my = cx + length * .62 * math.cos(a), cy + length * .62 * math.sin(a)
        d = f"M{cx} {cy} C{mx} {my} {ex} {ey - droop * .2} {ex + math.copysign(droop * .35, math.cos(a))} {ey + droop}"
        parts.append(g.taper(g.sample_path(d, 24), w * 1.3, 1.4))
    return unary_union(parts)


def monte():
    W, H = 1200, 240
    frame = box(0, 0, W, H)
    tree = araucaria(1020, -20, 260, tiers=[20, 66, 112, 158, 204], reach=[58, 80, 102, 124, 146])
    # (ángulo, largo, cuánto cae la punta, ancho en la base)
    copa = pandanus((172, 96), [(-168, 120, 46, 10), (-146, 112, 34, 10), (-124, 96, 24, 9.5), (-100, 80, 16, 9),
                                (-78, 84, 18, 9), (-56, 100, 26, 9.5), (-34, 114, 36, 10), (-12, 122, 48, 10),
                                (168, 104, 40, 9), (14, 108, 44, 9)])
    copa2 = pandanus((236, 150), [(-160, 70, 24, 7), (-120, 58, 14, 6.5), (-80, 56, 12, 6.5), (-40, 66, 18, 7),
                                  (-8, 74, 28, 7)])
    trunk = [g.taper([(196, 250), (186, 170), (174, 98)], 9, 7), g.taper([(190, 190), (214, 166), (236, 152)], 6, 5)]
    # Las raíces zanco del pandano, que lo distinguen de una palmera.
    roots = [g.taper([(192, 214), (180, 232), (168, 252)], 5, 3.6), g.taper([(194, 212), (206, 230), (220, 252)], 5, 3.6)]
    mata = soft([copa, copa2, *trunk, *roots], 0.8, 0.25)
    return [("dormant", tree.intersection(frame)), ("dormant", mata.intersection(frame))]


# ---------- los lugares ----------

W, H, FLOOR = 280, 200, 176


def taza(x, y, h=24, w=20, role="link"):
    """Una taza de costado con su asa, apoyada en (x, y): el cuerpo y el asa a la derecha."""
    body = rr(x, y - h, x + w, y, 4)
    cx, cy = x + w, y - h * .55
    handle = Point(cx, cy).buffer(6.5, 10).difference(Point(cx, cy).buffer(3.4, 10)).difference(box(cx - 8, cy - 8, cx, cy + 8))
    return [(role, soft([body, handle], 0.8, 0.15))]


def lectura():
    """La mesa de alguien que está leyendo: el libro abierto con la ramita entre las hojas, el lápiz, una pila de
    libros al costado y una taza a medio tomar arriba de la pila."""
    table = ground(W, FLOOR)
    k, dx = 0.8, -22  # el libro abierto, un poco más chico y a la izquierda, para que entre la pila

    def fit(geom):
        return translate(scale(geom, k, k, origin=(140, FLOOR)), dx, 0)

    cover = soft(Polygon([(44, 160), (140, 170), (236, 160), (232, 120), (140, 128), (48, 120)]), 2, 0.2)
    left = soft(Polygon([(52, 156), (138, 164), (138, 118), (92, 108), (56, 112)]), 2, 0.2)
    right = soft(Polygon([(142, 164), (228, 156), (224, 112), (188, 108), (142, 118)]), 2, 0.2)
    lines = unary_union([g.taper([(64, 122 + i * 8), (128, 126 + i * 8)], 1.6, 1.6) for i in range(4)]
                        + [g.taper([(154, 126 + i * 8), (214, 122 + i * 8)], 1.6, 1.6) for i in range(3)])
    pencil_body = g.taper([(40, 171), (150, 171)], 5, 5)
    pencil_tip = soft(Polygon([(150, 168.5), (162, 171), (150, 173.5)]), 0.6, 0.1)
    twig = hallazgo(70, -14, 96, 154)
    # La pila: tres libros cerrados, ninguno bien alineado.
    stack = [rotate(rr(194, FLOOR - 11, 266, FLOOR, 2), 0, origin="center"),
             rotate(rr(200, FLOOR - 21, 258, FLOOR - 11, 2), -3, origin="center"),
             rotate(rr(196, FLOOR - 29, 262, FLOOR - 21, 2), 4, origin="center")]
    cup = taza(218, FLOOR - 29, 22, 19)
    return [("link", table), ("link", fit(cover)), ("surface", fit(left)), ("surface", fit(right)),
            ("dormant", fit(lines)), ("active", twig), ("link", pencil_body), ("strong", pencil_tip),
            ("dormant", stack[0]), ("link", stack[1]), ("dormant", stack[2]), *cup]


def calle():
    """Una esquina con un farol y un banco. Alguien dejó el abrigo doblado sobre el respaldo y un vaso al pie del
    banco; la pluma quedó en el asiento."""
    walk = ground(W, FLOOR)
    post = soft([g.taper([(62, FLOOR), (62, 46)], 6, 4.2),
                 curve("M62 46 C62 30 70 22 84 22 C94 22 100 28 102 36", 4.2, 3.4)], 1, 0.15)
    lamp = soft(Polygon([(94, 36), (110, 36), (106, 46), (98, 46)]), 1.5, 0.1)
    seat = rr(104, 142, 192, 148, 2)
    back = unary_union([rr(106, 120, 190, 125, 2), rr(106, 129, 190, 134, 2)])
    legs = unary_union([g.taper([(112, 148), (112, FLOOR)], 3.2, 3.2), g.taper([(184, 148), (184, FLOOR)], 3.2, 3.2),
                        g.taper([(110, 125), (112, 142)], 3, 3), g.taper([(186, 125), (184, 142)], 3, 3)])
    # El abrigo, doblado sobre el respaldo: cae por delante hasta el asiento y por detrás un poco más abajo.
    coat = soft([Polygon([(160, 117), (184, 116), (190, 122), (188, 140), (182, 146), (166, 146), (162, 136)]),
                 Polygon([(178, 120), (192, 121), (196, 150), (190, 156), (182, 152)])], 2.5, 0.2)
    fold = g.taper([(168, 124), (172, 140)], 1.4, 1.4)
    cup = soft(Polygon([(88, 158), (100, 158), (98, FLOOR), (90, FLOOR)]), 1.2, 0.1)
    lid = rr(87, 155, 101, 159, 1.2)
    feather = pluma(-6, 122, 133, 0.9)
    return [("link", walk), ("link", post),
            ("link", lamp), ("link", legs), ("dormant", back), ("dormant", seat), ("link", coat),
            ("dormant", fold), ("dormant", cup), ("link", lid), ("active", feather)]


def museo():
    """Una sala con un solo cuadro (una ramita). En el banco, el cuaderno abierto de alguien que estaba dibujando,
    con el lápiz; al pie, su bolso."""
    floor = ground(W, FLOOR)
    frame = rr(92, 22, 188, 118, 3)
    mat = rr(102, 32, 178, 108, 2)
    piece = hallazgo(62, -28, 114, 92)
    plaque = rr(196, 74, 212, 84, 1.5)
    bench = rr(76, 146, 204, 156, 3)
    legs = unary_union([rr(84, 156, 92, FLOOR, 1.5), rr(188, 156, 196, FLOOR, 1.5)])
    pad_l = soft(Polygon([(134, 146), (162, 146), (160, 137), (137, 136)]), 0.8, 0.1)
    pad_r = soft(Polygon([(162, 146), (190, 146), (187, 136), (164, 137)]), 0.8, 0.1)
    sketch = unary_union([g.taper([(141, 141), (157, 140)], 1.3, 1.3), g.taper([(167, 140), (183, 141)], 1.3, 1.3)])
    pencil = rotate(g.taper([(104, 143.5), (126, 143.5)], 2.6, 2.6), -5, origin="center")
    bag = soft([rr(44, 150, 70, FLOOR, 4),
                Point(57, 150).buffer(9, 12).difference(Point(57, 150).buffer(6.5, 12)).difference(box(44, 150, 70, 170))],
               1.2, 0.15)
    return [("link", floor), ("link", frame), ("surface", mat), ("active", piece), ("link", plaque),
            ("dormant", legs), ("dormant", bench), ("surface", pad_l), ("surface", pad_r), ("link", sketch),
            ("link", pencil), ("link", bag)]


def cocina():
    """Una mesada en uso: la tabla, el bol, el frasco con la ramita, una taza al lado y un repasador que cuelga del
    borde."""
    top = rr(16, FLOOR - 4, W - 16, FLOOR + 4, 2)
    splash = g.taper([(20, 118), (W - 20, 118)], 2, 2)
    board = soft([rr(178, 88, 226, FLOOR - 4, 10), Point(202, 84).buffer(8, 10)], 2, 0.2).difference(Point(202, 86).buffer(3.5, 10))
    jar = soft([rr(110, 124, 150, FLOOR - 4, 11), rr(115, 116, 145, 128, 3)], 1.5, 0.2)
    rim = rr(113, 114, 147, 120, 2)
    twig = hallazgo(80, -78, 126, 150)
    bowl = soft(Polygon([(44, 152), (88, 152), (82, 164), (72, FLOOR - 4), (60, FLOOR - 4), (50, 164)]), 3, 0.2)
    cup = taza(236, FLOOR - 4, 20, 17, role="dormant")
    towel = soft(Polygon([(150, FLOOR + 2), (172, FLOOR + 2), (174, 196), (166, 198), (152, 195)]), 1.5, 0.2)
    stripe = g.taper([(153, 189), (172, 190)], 1.6, 1.6)
    return [("link", splash), ("dormant", board), ("link", bowl), ("active", twig), ("surface", jar), ("link", rim),
            ("link", top), *cup, ("dormant", towel), ("link", stripe)]


def main():
    write("escena-monte.svg", 1200, 240, monte(), "El monte del cuervo: una araucaria y una mata de pandano")
    write("lugar-lectura.svg", W, H, lectura(), "Un libro abierto con una ramita entre las hojas")
    write("lugar-calle.svg", W, H, calle(), "Una esquina con un farol y un banco, y una pluma en el banco")
    write("lugar-museo.svg", W, H, museo(), "Una pared de museo con un solo cuadro: una ramita")
    write("lugar-cocina.svg", W, H, cocina(), "Una mesada con un frasco y una ramita adentro")


if __name__ == "__main__":
    main()
