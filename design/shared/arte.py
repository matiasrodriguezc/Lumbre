#!/usr/bin/env python3
"""Junta los SVG del mundo del cuervo en un solo archivo JS para los mockups de design/.

Los mockups son HTML sueltos que se abren con file://, donde no se puede hacer fetch de los SVG.
Este script los lee de su fuente (design/system/logo, identidad.html y los íconos de pestaña de iOS),
les saca el <style> embebido y el tamaño fijo, y los escribe en arte.js. Las claves viejas ("sinapsis",
"red-*", "estado-sin-chispa", "tab-hoy"…) se mantienen para no romper los mockups, pero desde el
2026-12-31 dibujan las piezas del cuervo; las nuevas tienen nombres del cuervo.
En el HTML: <span data-art="sinapsis-completa"></span>. Los colores salen de las clases de rol
(n-dormant, n-link, n-active, n-impulse, n-spark) que define components/bundle.css, así que
siguen al tema gris o grafito.

No dibuja nada: para cambiar una forma, editá design/system/identidad/generar.py, regenerá y
volvé a correr este script.

    python3 design/shared/arte.py
"""
from __future__ import annotations

import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SYSTEM = ROOT / "design" / "system"
OUT = Path(__file__).with_name("arte.js")


def clean(svg: str, role_fill: dict | None = None) -> str:
    svg = re.sub(r"<style>.*?</style>", "", svg, flags=re.S)
    svg = re.sub(r"<\?xml.*?\?>", "", svg)
    head = re.match(r"<svg[^>]*>", svg).group(0)
    new_head = re.sub(r'\s(width|height)="[^"]*"', "", head)
    if "aria-hidden" not in new_head:
        new_head = new_head.replace("<svg", '<svg aria-hidden="true" focusable="false"', 1)
    svg = svg.replace(head, new_head, 1)
    for color, cls in (role_fill or {}).items():
        svg = svg.replace(f'fill="{color}"', f'class="{cls}"')
    if role_fill:
        # Trazos sin color propio: son la neurona (tinta del tema).
        svg = re.sub(r"<path (?![^>]*\b(?:class|fill)=)", '<path class="n-active" ', svg)
    return svg.strip()


def svg_before(html: str, marker: str, skip: int = 0) -> str:
    """El SVG justo antes de un texto: en identidad.html la figura de cada tarjeta va antes de su título.
    Con `skip`, saltea esa cantidad de SVG hacia atrás (para tarjetas con más de una figura)."""
    i = html.index(marker)
    for _ in range(skip + 1):
        i = html.rindex("<svg", 0, i)
    return html[i:html.index("</svg>", i) + len("</svg>")]


def first_svg_after(html: str, marker: str) -> str:
    i = html.index(marker)
    start = html.index("<svg", i)
    end = html.index("</svg>", start) + len("</svg>")
    return html[start:end]


def main() -> None:
    ident = (SYSTEM / "identidad.html").read_text(encoding="utf-8")
    spark_card = (SYSTEM / "components" / "SparkCard" / "preview.html").read_text(encoding="utf-8")
    tabs = ROOT / "ios" / "Lumbre" / "Resources" / "Assets.xcassets"
    ink = {"#0E0E10": "n-active", "#FF3EA5": "n-spark", "#000": "n-active"}

    def tab(name: str) -> str:
        return clean((tabs / f"{name}.imageset" / f"{name}.svg").read_text()).replace('fill="#000"', 'fill="currentColor"')

    gancho = clean(svg_before(ident, "<h3>Hecho</h3>"))
    ramitas = clean(first_svg_after(ident, 'class="today__head"'))
    rama = clean(first_svg_after(ident, 'class="splash"'))
    escenas = {
        "coleccion": clean(svg_before(ident, "<h3>Colección vacía</h3>")),
        "antes": clean(svg_before(ident, "<h3>Antes del gancho</h3>")),
        "proyectos": clean(svg_before(ident, "<h3>Sin proyectos</h3>")),
        "sin-conexion": clean(svg_before(ident, "<h3>Sin conexión</h3>")),
    }

    art = {
        # Símbolo y marca
        "marca": clean((SYSTEM / "logo" / "lumbre-mark.svg").read_text(), {"#0E0E10": "n-active"}),
        "marca-nucleo": clean(first_svg_after(ident, 'class="hero__mark"')),
        "marca-compacta": clean((SYSTEM / "logo" / "lumbre-mark-compacto.svg").read_text(), {"#0E0E10": "n-active"}),
        "icono-app": clean((SYSTEM / "logo" / "lumbre-app-icon.svg").read_text()),
        "wordmark": clean((SYSTEM / "logo" / "lumbre-wordmark.svg").read_text(), ink),
        # El cuervo y sus piezas
        "cuervo": clean(svg_before(ident, "<h3>El cuervo</h3>")),
        "cuervo-cabeza": clean(svg_before(ident, "<h3>El contador</h3>", skip=1)),  # ojo rosa: hay gancho
        "cuervo-cabeza-dormida": clean(svg_before(ident, "<h3>El contador</h3>")),
        "ramita": clean(svg_before(ident, "<h3>La ramita</h3>")),
        "hoja-pandano": clean(svg_before(ident, "<h3>La hoja de pandano</h3>")),
        "horquilla": clean(first_svg_after(ident, 'class="reveal__syn"')),
        "horquilla-espera": clean(svg_before(ident, "<h3>En espera</h3>")),
        "gancho": gancho,
        "rama": rama,
        "ramitas-caidas": ramitas,
        **{f"escena-{k}": v for k, v in escenas.items()},
        # Claves de antes, con las piezas del cuervo (los mockups las siguen usando)
        "sinapsis": gancho,
        "sinapsis-completa": clean(first_svg_after(spark_card, 'class="ch-pair"')),
        "red-horizontal": ramitas,
        "red-vertical": rama,
        "red-encabezado": ramitas,
        "red-historia": clean(first_svg_after(ident, 'class="share"')),
        "red-splash": rama,
        "axon": clean(first_svg_after(ident, 'class="loader"')),
        "estado-red-vacia": escenas["coleccion"],
        "estado-sin-chispa": escenas["antes"],
        "estado-sin-circuitos": escenas["proyectos"],
        "estado-sin-conexion": escenas["sin-conexion"],
        # Pestañas (plantillas de iOS: se pintan con currentColor). Las claves viejas dibujan las de hoy.
        "tab-gancho": tab("tab-gancho"),
        "tab-ramitas": tab("tab-ramitas"),
        "tab-escalonada": tab("tab-escalonada"),
        "tab-cuervo": tab("tab-cuervo"),
        "tab-pluma": tab("tab-pluma"),
        "tab-hoy": tab("tab-gancho"),
        "tab-red": tab("tab-ramitas"),
        "tab-circuitos": tab("tab-escalonada"),
    }

    js = [
        "/* Generado por design/shared/arte.py desde design/system. No editar a mano. */",
        "window.LUMBRE_ARTE = " + json.dumps(art, ensure_ascii=False, indent=0) + ";",
        "window.arte = function (name) { return window.LUMBRE_ARTE[name] || ''; };",
        "window.pintarArte = function (root) {",
        "  (root || document).querySelectorAll('[data-art]').forEach(function (el) {",
        "    if (!el.firstElementChild) el.innerHTML = window.arte(el.dataset.art);",
        "  });",
        "};",
        "document.addEventListener('DOMContentLoaded', function () { window.pintarArte(); });",
    ]
    OUT.write_text("\n".join(js) + "\n", encoding="utf-8")
    print(f"{OUT.relative_to(ROOT)}: {len(art)} piezas, {OUT.stat().st_size // 1024} KB")


if __name__ == "__main__":
    main()
