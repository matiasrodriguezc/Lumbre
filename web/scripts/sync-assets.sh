#!/usr/bin/env bash
# Copia a web/ lo que sale del design system, para que el sitio se publique solo (sin depender de ../design).
# Correr desde la raíz del repo después de cambiar tokens, logos o el mundo del cuervo: web/scripts/sync-assets.sh
# Requiere Pillow (ícono de Apple y og.png) y fonttools (Fraunces recortada).
set -euo pipefail
root="$(cd "$(dirname "$0")/../.." && pwd)"
web="$root/web"
sys="$root/design/system"

{ echo "/* Copia de design/system/tokens.css (generado desde tokens.json). Para actualizarla: web/scripts/sync-assets.sh */"; cat "$sys/tokens.css"; } > "$web/assets/tokens.css"
cp "$sys/logo/lumbre-mark.svg" "$sys/logo/lumbre-wordmark.svg" "$web/assets/img/"
cp "$sys/logo/lumbre-app-icon.svg" "$web/favicon.svg"

# Las piezas del cuervo salen de identidad.html, que arma design/system/identidad/generar.py con las mismas formas
# que dibuja la app. Se escriben con el <style> de los roles (n-active, n-spark…) adentro, para usarlas en <img>.
python3 - "$sys" "$web" <<'PY'
import re, sys
sys_dir, web = sys.argv[1], sys.argv[2]
html = open(f"{sys_dir}/identidad.html", encoding="utf-8").read()
style = ("<style>.n-dormant{fill:var(--surface-alt,#D5D5D0)}.n-link{fill:var(--border,#C6C6C0)}"
         ".n-active{fill:var(--ink,#0E0E10)}.n-spark{fill:var(--spark,#FF3EA5)}</style>")

def before(marker):
    """El SVG que está justo antes de un texto de la página (la figura de una tarjeta va antes de su título)."""
    i = html.index(marker)
    start = html.rindex("<svg", 0, i)
    return html[start:html.index("</svg>", start) + len("</svg>")]

def inner(svg):
    return svg[svg.index(">") + 1:svg.rindex("</svg>")]

def write(name, w, h, body):
    svg = f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {w} {h}" width="{w}" height="{h}">{style}{body}</svg>'
    open(f"{web}/assets/img/{name}", "w", encoding="utf-8").write(svg + "\n")

crow = inner(before("<h3>El cuervo</h3>"))                                   # 120 × 112, el ojo en rosa
hook = re.sub(r'<circle class="n-spark"[^>]*/>', "", inner(before("<h3>Hecho</h3>")))  # 240 × 80, sin el nudo rosa
# El hero: el gancho tallado y el cuervo que lo mira. Un solo rosa, el ojo.
write("cuervo-gancho.svg", 340, 132, f'<g transform="translate(0,46)">{hook}</g><g transform="translate(200,2) scale(1.15)">{crow}</g>')
# Solo el gancho (lo usa og.py).
write("gancho.svg", 240, 80, hook)
# Junto al wordmark el cuervo va con el ojo calado, para que el punto sea el único rosa (design/system/README.md, Logo).
mark = open(f"{sys_dir}/logo/lumbre-mark.svg", encoding="utf-8").read()
open(f"{web}/assets/img/lumbre-mark-calado.svg", "w", encoding="utf-8").write(re.sub(r'<circle fill="#FF3EA5"[^>]*/>', "", mark))
# Estados vacíos (404 y la fila sin lugar): el cuervo solo en el suelo, ladeando la cabeza.
write("estado-vacio.svg", 240, 150, inner(before("<h3>Colección vacía</h3>")))
PY

python3 - "$sys" "$web" <<'PY'
import sys
from PIL import Image
sys_dir, web = sys.argv[1], sys.argv[2]
icon = Image.open(f"{sys_dir}/logo/exportes/ios/AppIcon-light.png").convert("RGB")
icon.resize((180, 180), Image.LANCZOS).save(f"{web}/apple-touch-icon.png", optimize=True)
PY

# Fraunces para la web: peso 600 y SOFT 100 fijos, opsz y WONK variables, solo latín (~37 KB). Requiere fonttools.
tmp="$(mktemp -d)"
python3 - "$root/ios/Packages/LumbreDesign/Sources/LumbreDesign/Resources/Fraunces.ttf" "$tmp/fr.ttf" <<'PY'
import sys
from fontTools.ttLib import TTFont
from fontTools.varLib import instancer
instancer.instantiateVariableFont(TTFont(sys.argv[1]), {"wght": 600, "SOFT": 100}).save(sys.argv[2])
PY
python3 -m fontTools.subset "$tmp/fr.ttf" --unicodes="U+0020-007E,U+00A0-00FF,U+2013-2014,U+2018-201E,U+2026,U+00D7,U+2022,U+20AC" \
  --layout-features='*' --flavor=woff --output-file="$web/assets/fonts/fraunces-600-soft.woff"
cp "$root/ios/Packages/LumbreDesign/Sources/LumbreDesign/Resources/Fraunces-OFL.txt" "$web/assets/fonts/"
rm -rf "$tmp"

python3 "$web/scripts/og.py" "$root"

# Los escenarios (el monte y los lugares donde aparecen los hallazgos) se dibujan con shapely, como la identidad.
# Sin shapely quedan los SVG ya generados.
if python3 -c "import shapely" 2>/dev/null; then
  python3 "$web/scripts/escenas.py"
else
  echo "Sin shapely: quedan los escenarios ya generados (web/scripts/escenas.py)."
fi
echo "Listo: web/assets actualizado."
