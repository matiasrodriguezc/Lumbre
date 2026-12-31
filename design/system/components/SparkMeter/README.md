# SparkMeter
Contador de chispas disponibles hoy y cuándo se recarga.

- El consumidor provee: disponibles / total, texto de estado y hora de recarga (local del usuario).
- Es una línea, no una tarjeta: la cabeza del cuervo (`CrowCounter`: negra con el ojo `spark`, que parpadea una vez, si hay chispa para encender; gris en `border-strong` y con el ojo cerrado si no), el estado en `headline` y la recarga en `ink-muted`, con un separador `border` abajo.
- Free: a la derecha, tres ramitas que se llenan con los hallazgos guardados hoy hacia la próxima extra. Sin chispas, el texto explica cómo ganar una ("Guardá 2 hallazgos para ganar 1 extra").
- Vive arriba en la pestaña Hoy y en el widget. En Pro muestra el uso justo diario, no un infinito.
