# Anuncios con ganchos

Cada gancho es una pieza nueva: Meta premia lo visual fresco, y a Lumbre un anuncio nuevo le cuesta escribir un gancho. El manual de ángulos, las reglas del texto y la dirección de arte están en `docs/marketing/angulos.md`.

| Archivo | Qué es |
|---|---|
| `ganchos.json` | Los ganchos (dos hallazgos con su categoría, el título, la idea en una oración y el ejemplo), en español e inglés, cada uno con su ángulo. 8 de ejemplo |
| `plantilla.html` | Compone un anuncio: la línea del ángulo arriba, los dos hallazgos con la horquilla, el gancho en Fraunces y el cuervo con el wordmark abajo. Gris, tinta y un solo rosa (el nudo) |
| Variantes | `--variante textura` (el gancho de cerca: corteza y madera pelada), `escala` (el gancho enorme junto a una taza y un teléfono) y `surreal` (la ramita que crece del cuaderno y se talla en gancho). La ilustración manda y el gancho va abajo. Reglas en el manual, "ADN visual" |
| `generar.py` | Revisa los textos y genera los PNG con Chrome sin ventana, como `design/tiendas/componer.sh` |
| `salida/` | Los PNG. Se versionan solo seis muestras (ver `.gitignore`) |

```bash
python3 design/anuncios/generar.py --revisar          # solo revisa largos, ejemplo, emoji y palabras prohibidas
python3 design/anuncios/generar.py                    # español: feed 1080×1350 e historia 1080×1920
python3 design/anuncios/generar.py --lang todos --solo comercios-liquen
python3 design/anuncios/generar.py --variante todas     # la base y las tres variantes
python3 design/anuncios/generar.py --og               # además, web/assets/img/og-<página>.png para las páginas por ángulo
```

Para sumar uno: copiá un gancho en `ganchos.json`, cambiá el `id`, elegí un `angulo` de la lista y corré `--revisar`. Si el texto no entra, la plantilla achica ese bloque hasta el 70 %; si aun así no entra, acortalo (los topes están en `generar.py`).

Zonas seguras de la historia: arriba quedan 260 px y abajo 380 px sin texto, que es lo que tapan la barra y los botones de Instagram y TikTok.
