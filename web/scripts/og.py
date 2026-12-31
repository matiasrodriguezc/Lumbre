# Genera web/assets/img/og.png (1200x630): el cuervo junto al wordmark, la frase y el gancho tallado de fondo.
# Uso: python3 web/scripts/og.py <raíz del repo>. Lo llama sync-assets.sh, después de escribir gancho.svg. Requiere Pillow.
# La frase es la provisoria de la web ("Donde tus ideas hacen gancho"), hasta elegir el posicionamiento (auditoría, G13).
import os, re, sys
from PIL import Image, ImageDraw, ImageFont
root = sys.argv[1]
W, H, S = 1200, 630, 2
BG, INK, MUTED, DORMANT, SPARK = '#E3E3DF', '#0E0E10', '#5A5A5E', '#D5D5D0', '#FF3EA5'
img = Image.new('RGB', (W*S, H*S), BG); d = ImageDraw.Draw(img)

def subpaths(dstr):
    """Los tramos de un path hecho solo de M, L y Z (así los escribe generar.py)."""
    for sub in re.split(r'(?=M)', dstr):
        pts = [(float(x), float(y)) for x, y in re.findall(r'(-?[\d.]+)[ ,](-?[\d.]+)', sub)]
        if len(pts) > 2:
            yield pts

def fill(dstr, ox, oy, k, color, hole=None):
    """El primer tramo es la forma; con `hole`, los siguientes son huecos (fill-rule evenodd) y van en ese color."""
    for i, pts in enumerate(subpaths(dstr)):
        d.polygon([((ox + x*k)*S, (oy + y*k)*S) for x, y in pts], fill=color if i == 0 or hole is None else hole)

# El gancho tallado, grande y apagado, abajo a la derecha.
hook = open(f'{root}/web/assets/img/gancho.svg').read()
for m in re.finditer(r'<path class="n-active" d="([^"]+)"', hook):
    fill(m.group(1), 640, 400, 2.2, DORMANT)

# El cuervo como en el lockup: junto al wordmark va en tinta con el ojo calado, para que el punto sea el único rosa.
mark = open(f'{root}/web/assets/img/lumbre-mark.svg').read()
fill(re.search(r'<path d="([^"]+)"', mark).group(1), 80, 120, 1.5, INK, hole=BG)

font = f'{root}/ios/Packages/LumbreDesign/Sources/LumbreDesign/Resources/Fraunces.ttf'
def fr(size):
    f = ImageFont.truetype(font, size*S); f.set_variation_by_axes([144, 600, 100, 0]); return f
big = fr(120); x0, y0 = 290, 118
d.text((x0*S, y0*S), 'Lumbre', font=big, fill=INK)
box = d.textbbox((x0*S, y0*S), 'Lumbre', font=big)
r = 9*S
d.ellipse([box[2]+5*S, box[3]-2*r, box[2]+5*S+2*r, box[3]], fill=SPARK)
t = fr(58)
d.text((80*S, 352*S), 'Donde tus ideas', font=t, fill=INK)
d.text((80*S, 422*S), 'hacen gancho.', font=t, fill=INK)
sys_font = '/System/Library/Fonts/SFNS.ttf'
sf = ImageFont.truetype(sys_font, 26*S) if os.path.exists(sys_font) else ImageFont.load_default()
d.text((80*S, 540*S), 'Anotate en la fila y probá la demo', font=sf, fill=MUTED)
img.resize((W, H), Image.LANCZOS).save(f'{root}/web/assets/img/og.png', optimize=True)
