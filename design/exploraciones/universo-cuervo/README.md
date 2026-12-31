# Universo del cuervo (paso 95b)

Propuesta aprobada el 2026-12-30: "el cuervo y sus ramitas". Las decisiones están en `plan.md` §3; la implementación es el paso 95c.

- `index.html`: la propuesta visual, con los datos del cuervo y sus fuentes, el reveal (el roce, elegido), los gestos animados, las pestañas, los fondos y los estados vacíos.
- `generar.py`: dibuja los SVG con las mismas formas de `design/system/identidad/generar.py` (requiere shapely). Se corre desde `design/system/identidad/`.
- `pagina.py` y `pagina.css`: arman `index.html` a partir de los SVG.

Elegido: el roce para el reveal, todas las piezas como están, el cuervo sin nombre por ahora y ramitas caídas en los encabezados. El encastre (`reveal-*.svg`) queda como alternativa descartada.
