#!/usr/bin/env python3
"""Generador de anuncios con ganchos: cada gancho de ganchos.json es un anuncio nuevo, en 4:5 y 9:16.

Uso, desde cualquier carpeta:
  python3 design/anuncios/generar.py                      # español, feed (1080×1350) e historia (1080×1920)
  python3 design/anuncios/generar.py --lang en            # inglés
  python3 design/anuncios/generar.py --lang todos --solo comercios-liquen,posts-con-silencio
  python3 design/anuncios/generar.py --formato historia
  python3 design/anuncios/generar.py --variante textura   # dirección de arte: textura, escala, surreal o todas
  python3 design/anuncios/generar.py --og                 # además, web/assets/img/og-<página>.png (1200×630)
  python3 design/anuncios/generar.py --revisar            # solo revisa los textos, no genera nada

Salida: design/anuncios/salida/<lang>-<nn>-<id>-<formato>[-<variante>].png. Sin --variante, cada gancho usa la de su
campo "variante" en el JSON, o la base (la horquilla entre los dos hallazgos). Necesita Google Chrome (sin ventana), como
design/tiendas/componer.sh. Sin dependencias de Python fuera de la biblioteca estándar.
Reglas de los textos y dirección de arte: docs/marketing/angulos.md.
"""
import argparse
import json
import re
import subprocess
import sys
from pathlib import Path

AQUI = Path(__file__).resolve().parent
RAIZ = AQUI.parents[1]
SALIDA = AQUI / "salida"
CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
TAMANOS = {"feed": (1080, 1350), "historia": (1080, 1920), "og": (1200, 630)}

# Palabras y signos que no van en un anuncio de Lumbre (docs/marketing/angulos.md, "Checklist").
PROHIBIDAS = [
    r"\bgratis por tiempo limitado\b", r"\búltim[oa]s? (horas|días|lugares)\b", r"\bsolo hoy\b", r"\bya mismo\b",
    r"\bdescuento\b", r"\b\d+ ?% off\b", r"\bcomprobado\b", r"\bcientíficamente\b", r"\bdopamina\b",
    r"\bhemisferio\b", r"\bneurona", r"\bchispa", r"\bhook up\b", r"\blimited time\b", r"\bact now\b",
    r"\bscientifically\b", r"\bproven\b",
]
EMOJI = re.compile("[\U0001F300-\U0001FAFF\u2600-\u27BF]")
LARGOS = {"titulo": 48, "idea": 150, "ejemplo": 150}  # caracteres; más largo no entra con aire
LARGO_HALLAZGO = 80


def revisar(datos):
    """Devuelve la lista de problemas de los textos. Vacía si está todo bien."""
    problemas = []
    for i, gancho in enumerate(datos["ganchos"], 1):
        nombre = f"{i:02d} {gancho.get('id', '?')}"
        if gancho.get("angulo") not in datos["angulos"]:
            problemas.append(f"{nombre}: el ángulo «{gancho.get('angulo')}» no está en «angulos»")
        for lang, ejemplo in (("es", "Por ejemplo, "), ("en", "For example, ")):
            g = gancho.get(lang)
            if not g:
                problemas.append(f"{nombre}: falta el idioma {lang}")
                continue
            for campo, tope in LARGOS.items():
                texto = g.get(campo, "")
                if not texto:
                    problemas.append(f"{nombre} [{lang}]: falta «{campo}»")
                elif len(texto) > tope:
                    problemas.append(f"{nombre} [{lang}]: «{campo}» tiene {len(texto)} caracteres (tope {tope})")
            if not g.get("ejemplo", "").startswith(ejemplo):
                problemas.append(f"{nombre} [{lang}]: el ejemplo empieza con «{ejemplo.strip()}»")
            if g.get("idea", "").rstrip(".").count(". ") > 0:
                problemas.append(f"{nombre} [{lang}]: la idea va en una sola oración")
            for lado in ("a", "b"):
                h = g.get(lado) or {}
                if not h.get("titulo") or not h.get("categoria"):
                    problemas.append(f"{nombre} [{lang}]: al hallazgo {lado} le falta título o categoría")
                elif len(h["titulo"]) > LARGO_HALLAZGO:
                    problemas.append(f"{nombre} [{lang}]: el hallazgo {lado} tiene {len(h['titulo'])} caracteres (tope {LARGO_HALLAZGO})")
            textos = json.dumps(g, ensure_ascii=False) + datos["angulos"].get(gancho.get("angulo"), {}).get(lang, "")
            if EMOJI.search(textos):
                problemas.append(f"{nombre} [{lang}]: tiene emoji")
            for patron in PROHIBIDAS:
                if re.search(patron, textos, re.IGNORECASE):
                    problemas.append(f"{nombre} [{lang}]: usa «{patron}» (ver el checklist del manual)")
    return problemas


def escribir_datos(datos):
    """salida/_datos.js: los ganchos más el wordmark en línea, con el punto en tinta (el único rosa es el nudo)."""
    wordmark = (RAIZ / "web/assets/img/lumbre-wordmark.svg").read_text(encoding="utf-8")
    wordmark = wordmark.replace('fill="#FF3EA5"', 'fill="#0E0E10"')
    wordmark = re.sub(r'\s(width|height)="[^"]*"', "", wordmark, count=2)
    SALIDA.mkdir(exist_ok=True)
    js = "window.ANUNCIOS = " + json.dumps({**datos, "wordmark": wordmark}, ensure_ascii=False) + ";\n"
    (SALIDA / "_datos.js").write_text(js, encoding="utf-8")


VARIANTES = ["base", "textura", "escala", "surreal"]


def capturar(indice, formato, lang, destino, variante="base"):
    ancho, alto = TAMANOS[formato]
    url = f"file://{AQUI}/plantilla.html?i={indice}&formato={formato}&lang={lang}&variante={variante}"
    subprocess.run(
        [CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--force-device-scale-factor=1",
         "--allow-file-access-from-files", f"--window-size={ancho},{alto}", "--virtual-time-budget=3000",
         f"--screenshot={destino}", url],
        check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
    )
    print(destino.relative_to(RAIZ))


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("--datos", default=str(AQUI / "ganchos.json"), help="JSON con los ganchos (default: ganchos.json)")
    p.add_argument("--lang", default="es", choices=["es", "en", "todos"])
    p.add_argument("--formato", default="feed,historia", help="feed, historia o los dos separados por coma")
    p.add_argument("--solo", default="", help="ids o números (desde 1) separados por coma")
    p.add_argument("--variante", default="", help="base, textura, escala, surreal o todas (default: la del JSON o base)")
    p.add_argument("--og", action="store_true", help="también las imágenes og de las páginas por ángulo de web/")
    p.add_argument("--revisar", action="store_true", help="solo revisar los textos")
    args = p.parse_args()

    datos = json.loads(Path(args.datos).read_text(encoding="utf-8"))
    problemas = revisar(datos)
    for linea in problemas:
        print("Revisar:", linea, file=sys.stderr)
    if problemas:
        sys.exit(1)
    if args.revisar:
        print(f"{len(datos['ganchos'])} ganchos sin problemas.")
        return
    if not Path(CHROME).exists():
        sys.exit(f"No encuentro Google Chrome en {CHROME}.")

    escribir_datos(datos)
    langs = ["es", "en"] if args.lang == "todos" else [args.lang]
    formatos = [f.strip() for f in args.formato.split(",") if f.strip() in ("feed", "historia")]
    elegidos = {s.strip() for s in args.solo.split(",") if s.strip()}
    for i, gancho in enumerate(datos["ganchos"]):
        if elegidos and gancho["id"] not in elegidos and str(i + 1) not in elegidos:
            continue
        if args.variante == "todas":
            variantes = VARIANTES
        else:
            variantes = [args.variante or gancho.get("variante") or "base"]
            if variantes[0] not in VARIANTES:
                sys.exit(f"Variante desconocida: {variantes[0]} (hay {', '.join(VARIANTES)})")
        for lang in langs:
            for formato in formatos:
                for variante in variantes:
                    sufijo = "" if variante == "base" else f"-{variante}"
                    capturar(i, formato, lang, SALIDA / f"{lang}-{i + 1:02d}-{gancho['id']}-{formato}{sufijo}.png", variante)
        if args.og and gancho.get("pagina"):
            capturar(i, "og", "es", RAIZ / "web/assets/img" / f"og-{gancho['pagina']}.png")


if __name__ == "__main__":
    main()
