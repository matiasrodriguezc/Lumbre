# Tarjeta para compartir y widget

Paso 13 de `plan-ejecucion.md` · MAT-228 (tarjeta) y MAT-229 (widget). Especificación para quien implemente en SwiftUI/WidgetKit y Compose/Glance.

- `index.html` y `tarjeta.html`: desde el 2026-12-31 las piezas que toman de `design/shared/arte.js` (el gancho, la rama de fondo, el cuervo) son las del cuervo; lo que dibujan por su cuenta puede seguir siendo de la identidad neuronal anterior. Lo vigente está en `design/system/identidad.html` y en `design/exploraciones/universo-cuervo/` (la horquilla y el gancho, en `universo-cuervo-2/`).
- `index.html`: todos los mockups a tamaño real (tarjeta, widgets de iOS, accesorios, StandBy, modos de render, Glance), con selector de tema, idioma (es/en), iPhone (393 / 430 pt) y zonas táctiles.
- `tarjeta.html`: la tarjeta sola a 1080 × 1920 px, para revisar al 100% o sacar el PNG.
- Para verlos con el arte: `python3 -m http.server 8765 --bind 127.0.0.1 --directory design` y abrir `http://127.0.0.1:8765/compartir/`.

Lo marcado **Propuesta** cambia algo que ya existe. Lo marcado **Provisorio** es una decisión que no está en `plan.md`: se tomó la opción más conservadora y hay que confirmarla.

---

## 1. Tarjeta para compartir

Plan §4: "imagen vertical con la chispa y la marca, para historias. Es el loop de crecimiento" (la chispa es hoy el gancho). Implementada en `ios/Lumbre/Features/Spark/ShareCard.swift`; esto la documenta tal cual y propone mejoras.

### Parámetros de `tarjeta.html`

| Parámetro | Valores |
|---|---|
| `v` | `corto` (Podcast × ruinas), `largo` (título que prueba las 4 líneas), `cuerpo` (prueba las 7 líneas), `nombres` (hallazgos con nombres largos), `en` |
| `guias` | `medidas`, `ig`, `tiktok`, `wa`, `todas` |
| `formato` | `feed` (1080 × 1350, propuesta) |
| `propuesta` | `1` aplica las mejoras de la sección "Propuestas" |
| `titulo`, `cuerpo`, `a`, `ca`, `b`, `cb`, `lang` | Gancho propio (texto libre; `lang` = `es` o `en`) |
| `limpio` | `1` oculta el panel |
| `zoom` | Achica para revisar (por ejemplo `0.4`); el ajuste se mide siempre a tamaño real |

PNG: abrir sin `zoom`, y en las DevTools del navegador, sobre `#card`, "Capture node screenshot". Sale a 1080 × 1920 si la escala del dispositivo es 1 (en Retina sale a 2×: bajar con la emulación de dispositivo a DPR 1).

### Anatomía (px, escala 1)

| Pieza | Medida |
|---|---|
| Lienzo | 1080 × 1920, fondo `gray` (#E3E3DF), tema gris fijo (`.environment(\.colorScheme, .light)`) |
| Márgenes | 96 a los costados, 250 arriba, 200 abajo. Ancho útil 888 |
| Fondo | `NeuralNetworkBackground(.tall)` de 1000 de alto, recortado al centro (`.fill`); máscara opaca hasta 500 y transparente en 1000. Con `crow_world` dibuja la rama |
| Centrado | `Spacer(minLength: 0)` arriba y `Spacer(minLength: 96)` antes de la firma: el bloque del gancho queda centrado entre el margen de arriba y la firma |
| Hallazgos | `HStack` con 48 de separación, dos columnas de 420. Categoría 34 medium, `neuron` al 65%. 12 abajo. Título 48 semibold, `neuron`, hasta 3 líneas. La B alineada a la derecha. 40 abajo |
| La horquilla | `Synapse(.lit, full: true)` (con `crow_world` dibuja `ForkHook`: dos ramitas que se juntan en un nudo, y del nudo se talla el gancho; un hallazgo es el mango, el otro se vuelve el gancho), 880 de ancho (≈ 293 de alto: el lienzo es 240 × 80), centrado. 96 abajo. El nudo en `spark`, sobre el negro de las ramitas, es el único rosa del gancho |
| Título | Fraunces 104, `spark-hero` (SOFT 100, WONK 1), `neuron`, `lineSpacing(6)`, hasta 4 líneas, `minimumScaleFactor(0.6)` (no baja de 62,4). 48 abajo |
| Cuerpo | Sistema 46 regular, `neuron` al 85%, `lineSpacing(12)`, hasta 7 líneas, `minimumScaleFactor(0.7)` (no baja de 32,2) |
| Firma | `LumbreMark()` (el cuervo, con el ojo calado) de 96 de ancho · 24 · "Lumbre" Fraunces 72 (`title-1`) + punto `spark` de 18 (6 de separación, alineado a la línea de base) · `Spacer` · frase "Donde tus ideas hacen gancho" 32 medium, `neuron` al 65%, alineada a la derecha |
| Accesibilidad | La vista previa en la hoja lleva `accessibilityLabel(spark.accessibilitySummary)`. El PNG no tiene texto alternativo |
| Analytics | `share_card_created` (`mode`) al renderizar; `spark_shared` (`activity_type`) cuando el destino pide la imagen |

Rosa en la tarjeta: el nudo de la horquilla y el punto del wordmark. El punto es la excepción que permite `design/system/README.md` ("La única excepción es el punto del wordmark"), así que se mantiene.

### Variantes medidas en `tarjeta.html`

| Variante | Resultado |
|---|---|
| Título corto ("Podcast × ruinas") | Título a 104 en 1 línea, cuerpo a 46 en 3 líneas |
| Título largo (83 caracteres) | Título baja a ≈ 98 para entrar en 4 líneas. Como el bloque no entra en el alto, el cuerpo baja a ≈ 33 (×0,72) |
| Cuerpo largo (≈ 420 caracteres) | Cuerpo baja a ≈ 34 (×0,74) para entrar en 7 líneas |
| Nombres largos | Los títulos de los hallazgos se cortan en 3 líneas con "…"; las categorías largas ("Arquitectura y urbanismo") ocupan una línea entera |
| Inglés | Igual que el corto; frase "Where your ideas find their hook" (provisoria) |

En SwiftUI qué texto achica primero cuando el bloque no entra depende de la prioridad de layout. El mockup achica primero el cuerpo y después el título. **Propuesta:** dejarlo explícito con `.layoutPriority(1)` en el título.

### Zonas seguras

Ninguna de las tres apps publica una medida oficial para contenido orgánico. Son referencias de la comunidad: validarlas con capturas reales antes de cerrar.

| App | Arriba | Abajo | Costados | Qué tapa |
|---|---|---|---|---|
| Instagram Historias | 250 | 250 (340 para ir a lo seguro) | — | Nombre, progreso, cerrar / responder, enviar |
| TikTok | 160 | 480 | 120 a la derecha | Pestañas / texto, sonido, barra / botones |
| WhatsApp Estados | ≈ 200 | ≈ 200 | — | Progreso y contacto / responder (estimado) |

Con la tarjeta actual, el título y el cuerpo quedan dentro de todas. La firma (y = 1639 a 1720) cae dentro de la franja de responder de Instagram y de la de abajo de TikTok. Con un cuerpo de 7 líneas, la última línea puede entrar en los 480 de abajo de TikTok, y el final de cada renglón roza la columna de botones de la derecha (24 px).

### Propuestas

1. **Margen de abajo de 340 en vez de 200**, para que la firma quede fuera de la barra de responder de Instagram. El bloque del gancho se recentra solo. Se ve en `tarjeta.html?propuesta=1&guias=ig`.
2. **Categoría en una línea** (`.lineLimit(1)`): con categorías largas el título del hallazgo baja y desalinea las dos columnas.
3. **Frase de la marca en dos líneas parejas** (`.frame(maxWidth: 300)`): hoy queda "Donde tus ideas hacen / gancho", con una palabra sola abajo.
4. **`layoutPriority(1)` en el título** (ver arriba).
5. **Formato feed 1080 × 1350** como segunda opción en la hoja de compartir (no por defecto): márgenes 120 arriba, 112 abajo y 96 a los costados; fondo de 700; horquilla de 760; título 88 hasta 4 líneas; cuerpo 40 hasta 5 líneas. Sumar `format` (`story`, `feed`) a `share_card_created`.
6. **Texto que acompaña la imagen** (provisorio): en los destinos que aceptan texto (WhatsApp, Mensajes, X, mail) sumar "Mi gancho de hoy en Lumbre: {title}" y un link a la landing con `utm_source=share_card`. Instagram y TikTok lo ignoran. Espera al dominio definitivo (H3); mientras tanto, solo la imagen. Cuando haya dominio, puede ir también en la firma, en 28 medium al 65%.

---

## 2. Widgets: qué hay y qué muestra

Plan §4: "Widget: chispa del día y captura rápida (WidgetKit y Glance)" (hoy, el gancho del día). El contador (`SparkMeter`) también vive en el widget.

| Widget | iOS | Android |
|---|---|---|
| **Gancho de hoy** | `systemSmall`, `systemMedium`, `systemLarge`, `accessoryCircular`, `accessoryRectangular`, `accessoryInline` | Uno redimensionable con 4 layouts (fila, 2×2, 4×2, 4×3) |
| **Capturar** (provisorio) | `systemSmall` y `accessoryCircular` | 2×1 |
| **Control "Capturar idea"** (propuesta) | `ControlWidgetButton` de iOS 18 para el Centro de control, la pantalla bloqueada y el botón de Acción | — |

### Estados

| Estado | Cuándo | Muestra | Toque principal |
|---|---|---|---|
| Por hacer | Hay gancho de hoy (o extra) sin revelar | Los dos hallazgos (categoría y título), las ramitas separadas **sin** nudo rosa y "Hacé gancho" con el punto rosa. Nunca el título ni el cuerpo | `lumbre://spark/{id}` → abre Hoy y arranca el reveal |
| Revelado | El gancho de hoy ya se vio (guardado o no) | La horquilla con el nudo rosa, título y la primera línea del cuerpo; en el grande, el contador "Gancho de hoy hecho · El próximo, mañana a las 8:00" | `lumbre://spark/{id}` → detalle |
| Sin gancho | Usado, descartado ("No me sirve") o sin buen par | Las ramitas sin nudo rosa, "Ya hiciste el gancho de hoy", cuándo se recarga y cuántos hallazgos faltan para la extra | `lumbre://today` |
| Sin material | Pocos hallazgos para combinar (`few_concepts`) | Una ramita gris (o la escena de la Colección vacía), "Todavía no hay material para combinar" y "Capturar hallazgos" | `lumbre://capture` |
| Sin sesión | Antes del onboarding o después de cerrar sesión | Marca y "Abrí Lumbre para empezar" | `lumbre://today` |
| Invitado sin gancho (provisorio) | Sesión anónima sin gancho diario (plan §6: invitado sin IA, a definir en el paso 14) | "Creá tu cuenta para recibir tu gancho diario" y Capturar | `lumbre://account` |
| Cargando | Placeholder de la galería y primera carga | Formas `surface-alt` (`.redacted(reason: .placeholder)` en iOS) | `lumbre://today` |
| Sin datos | Pasó la hora de recarga y la app todavía no escribió el gancho nuevo | Las ramitas sin nudo rosa, "Tu gancho nuevo te espera · Abrí Lumbre para traerlo" | `lumbre://today` |

Según la propuesta del paso 14 (`design/prototipo/invitado.md`, a confirmar), el invitado **sí** recibe el gancho diario, así que ve los mismos estados que una cuenta. El estado "Invitado sin gancho" queda solo como respaldo si esa propuesta no se confirma.

### Un solo rosa por pieza

- Por hacer: el rosa es el punto del botón. La horquilla va sin nudo rosa y la cabeza del cuervo del contador del grande, sin el ojo rosa.
- Revelado: el rosa es el nudo de la horquilla. No hay botón con punto.
- Sin gancho, sin material, cargando y sin datos: sin rosa.
- Sin sesión (grande): el punto del wordmark.
- Nunca texto rosa ni relleno rosa sobre gris. En grafito, el botón es hueso con el punto rosa, igual que en la app.

---

## 3. iOS (WidgetKit)

### Medidas

Tabla de Apple, en puntos, para los dos iPhone de referencia:

| Pantalla (pt) | Chico | Mediano | Grande | Circular | Rectangular | Inline |
|---|---|---|---|---|---|---|
| 393 × 852 (también 390 × 844) | 158 × 158 | 338 × 158 | 338 × 354 | 72 × 72 | 160 × 72 | 234 × 26 |
| 430 × 932 (también 428 × 926) | 170 × 170 | 364 × 170 | 364 × 382 | 76 × 76 | 172 × 76 | 257 × 26 |

- Margen interno: el `contentMargins` del sistema (16 pt en la pantalla de inicio; más chico en la bloqueada y StandBy). No usar `.contentMarginsDisabled()`.
- Radio: el del contenedor. Para formas internas, `ContainerRelativeShape`. No fijar el radio a mano (en la maqueta: 22 pt el chico y el mediano, 24 pt el grande).
- Fondo: `.containerBackground(for: .widget) { Palette.bg }`. En el grande, por hacer y revelado, las ramitas caídas (`NeuralNetworkBackground(.quiet)`) en una franja de 120 arriba, desvanecida, solo en `.fullColor`.
- Letra mínima 11 pt (HIG).

### Tipografía

Fraunces solo en el título del gancho y solo a 20 pt o más. Lo demás, fuente del sistema con estilos que escalan.

| Pieza | Chico | Mediano | Grande |
|---|---|---|---|
| Categoría del hallazgo | — | 11 medium, `ink-muted`, 1 línea | 12 medium, `ink-muted`, 1 línea |
| Título del hallazgo | 14 semibold, 1 línea | 14 semibold, 1 línea | 15 semibold, hasta 2 líneas (14 en revelado) |
| Título del gancho | Fraunces 20/23, hasta 3 líneas | Fraunces 22/26 (`title-2`), hasta 2 | Fraunces 28/32 (`title-1`), hasta 2 |
| Cuerpo | 12 regular, `ink-muted`, hasta 2 líneas | 13 regular, hasta 2 | 15 regular, hasta 3 |
| Título de estado | 14–15 semibold | 15 semibold | 17 semibold, o Fraunces 22 en "Tu gancho de hoy está listo" e invitado |
| Detalle | 12 regular | 13 regular | 13 regular |
| Contador | — | — | 15 semibold + 12 regular, cabeza del cuervo de 26 |
| Botones | 14 semibold, alto 30 | 15 semibold, alto 36; Capturar circular de 36 | 15 semibold, alto 40; Capturar de 40 |

Si el título del gancho no entra en Fraunces 20 en el chico (o 22 en el mediano), usar `ViewThatFits` y pasar a la fuente del sistema 17 semibold: nunca achicar Fraunces por debajo de 20. Fraunces vive en `LumbreDesign`: la extensión del widget tiene que registrarla (igual que la app) o el título sale en la fuente de respaldo.

### Anatomía por tamaño

- **Chico**: por hacer = hallazgo A arriba a la izquierda, las ramitas separadas de 110 al centro, hallazgo B a la derecha, botón "Hacé gancho". Revelado = la horquilla chica con el nudo rosa (52), título, cuerpo. Una sola zona táctil (`widgetURL`): el botón es visual.
- **Mediano**: por hacer = par de hallazgos arriba, las ramitas separadas de 150, "Hacé gancho" a la izquierda y Capturar (+) a la derecha. Revelado = la horquilla chica + "Tu gancho de hoy" + Capturar arriba, título y cuerpo debajo.
- **Grande**: contador arriba (con línea `border` debajo, como en Hoy). Por hacer = "Tu gancho de hoy está listo" en Fraunces 22, la frase "Dos hallazgos tuyos…", el par, las ramitas separadas de 190 y la fila de botones. Revelado = par, la horquilla de 160, título, cuerpo y "Capturar una idea" a lo ancho.
- **Capturar (chico)**: círculo `accent` de 44 con +, "Capturar" 17 semibold y "Una frase, un link o una nota de voz" 12. Todo el widget abre Capturar.

### Zonas táctiles

| Tamaño | Zona | Destino |
|---|---|---|
| Chico | Todo (`widgetURL`) | Según el estado (tabla de estados) |
| Mediano y grande | Fondo (`widgetURL`) | Según el estado |
| Mediano y grande | "Hacé gancho" (`Link`) | `lumbre://spark/{id}?entry=widget&size=…` |
| Mediano y grande | Capturar (`Link`) | `lumbre://capture?entry=widget&size=…` |
| Circular | Todo | Gancho: `spark/{id}` o `today`. Capturar: `capture` |
| Rectangular e inline | Todo | Igual que el circular |

Cada `Link` ocupa al menos 44 × 44 pt: si el dibujo es más chico (el + de 36), agrandar el área con `contentShape` y padding.

### Modos de render

| Modo | Dónde | Qué cambia |
|---|---|---|
| `.fullColor` | Pantalla de inicio en claro u oscuro | Tal cual: gris (`light`) o grafito (`dark`), según el sistema. El widget no sigue el ajuste de tema de la app |
| `.accented` | Tintado (iOS 18) y transparente (Liquid Glass, iOS 26) | El sistema saca el fondo y pinta todo de un color. Sin rosa. El nudo de la horquilla y el botón van con `.widgetAccentable()`. El botón relleno pasa a contorno de 1,5 con el símbolo `sparkle` en lugar del punto (un relleno se tiñe y tapa el texto). Sin fondo de ramitas. Las ramitas y el cuervo quedan en el grupo primario |
| `.vibrant` | Pantalla bloqueada y StandBy con poca luz | Monocromo. Ver accesorios |
| StandBy | iPhone cargando de costado | El chico aparece agrandado, sin fondo (`showsWidgetContainerBackground == false`), sobre negro. El nudo rosa queda sobre negro: se mantiene. Con poca luz el sistema lo pinta en rojo: no hay que hacer nada |

Leer `@Environment(\.widgetRenderingMode)` y `\.showsWidgetContainerBackground` para decidir el botón y el fondo.

### Pantalla bloqueada

- Circular: fondo `AccessoryWidgetBackground()`. Por hacer = la cabeza del cuervo; revelado = la estrella (`sparkle`); sin gancho = una ramita + "8:00"; Capturar = "+".
- Rectangular: 15 semibold + 13 regular (hasta 2 líneas). Por hacer = "✦ Tu gancho está listo" + "{a} y {b}"; revelado = título + cuerpo; sin gancho = "Próximo gancho" + "Mañana a las 8:00".
- Inline: símbolo + texto, una línea: "Tu gancho está listo", el título, "Próximo gancho: mañana 8:00" o "Capturar una idea".
- Sin Fraunces (todo queda por debajo de 20 pt) y sin rosa.
- Privacidad (provisorio): `.privacySensitive()` en títulos de hallazgos, título y cuerpo del gancho, en todos los tamaños. Así el sistema los oculta con el teléfono bloqueado cuando la persona apagó el acceso con bloqueo.
- Always-On: el sistema baja el brillo; con `ink`/`ink-muted` alcanza el contraste.

### Captura rápida y App Intents

- En el widget, `Link(destination: lumbre://capture?entry=widget)` alcanza y funciona desde iOS 17.
- `CaptureIdeaIntent: AppIntent` con `openAppWhenRun = true` (o `supportedModes = .foreground` en iOS 26) para Atajos, Siri, el botón de Acción y el Control de iOS 18. Desde ahí `capture_opened` lleva `entry = app_intent` (ya existe en `docs/analytics.md`).

---

## 4. Android (Jetpack Glance)

### Medidas

Tabla de Android para una grilla típica de 5 × 4 (Pixel 4), en dp, en vertical: ancho 73n − 16, alto 118m − 16.

| Celdas | Tamaño (dp) | Layout |
|---|---|---|
| 2×1 | 130 × 102 | Fila compacta (sin Capturar ni descripción). También el widget Capturar |
| 4×1 | 276 × 102 | Fila |
| 2×2 | 130 × 220 | Chico (una sola acción, como en iOS) |
| 4×2 | 276 × 220 | Mediano (por defecto) |
| 4×3 | 276 × 337 | Grande |

```kotlin
override val sizeMode = SizeMode.Responsive(setOf(
    DpSize(120.dp, 80.dp),   // fila: 2×1, 3×1, 4×1 y apaisado
    DpSize(120.dp, 180.dp),  // chico: 2×2, 3×2, 2×3
    DpSize(250.dp, 180.dp),  // mediano: 4×2
    DpSize(250.dp, 300.dp),  // grande: 4×3 y más
))
```

`appwidget-provider`: `targetCellWidth="4" targetCellHeight="2"`, `minWidth="250dp" minHeight="180dp"`, `minResizeWidth="120dp" minResizeHeight="80dp"`, `maxResizeWidth="530dp" maxResizeHeight="450dp"`, `resizeMode="horizontal|vertical"`, `widgetCategory="home_screen"`, `description="@string/widget_spark_description"`, `previewLayout` y `previewImage`. Capturar: `targetCellWidth="2" targetCellHeight="1"`. Cada launcher tiene su grilla: los layouts se eligen por tamaño, no por cantidad de celdas. En apaisado las alturas bajan (66m − 15) y casi todo cae en la fila.

### Forma, color y letra

- Radio: `android.R.dimen.system_app_widget_background_radius` en Android 12 o más (nunca pasa de 28 dp; en la maqueta, 24), con 16 dp de respaldo. Elementos internos: `system_app_widget_inner_radius`. `GlanceModifier.appWidgetBackground()` no pone el radio solo: hay que ponerlo.
- Margen interno 16 dp (12 en el 2×2).
- Color: `GlanceTheme` con un `ColorProviders` propio generado de los tokens: día = gris, noche = grafito (`ColorProvider(day, night)`). **Dynamic color apagado** (la marca es la noche). Provisorio: aunque la persona prenda el dynamic color en la app, el widget sigue con los colores de la marca en la v1, porque con fondos de color el rosa deja de ir sobre negro.
- Letra (provisorio): Glance solo acepta familias del sistema, así que **no hay Fraunces** en Android: el título del gancho va en la fuente del sistema 600 (19 sp en el 2×2, 22 en el 4×2, 28 en el 4×3). Renderizarlo como imagen se descartó: no escala con la letra del sistema y pesa. Todo en `sp`.
- Rosa: el punto del botón y el nudo de la horquilla, como drawables vectoriales tintados con `spark`. Mismas reglas que iOS.
- Áreas táctiles de 48 dp como mínimo (botones de 40 con margen).

### Toques

`actionStartActivity(Intent(Intent.ACTION_VIEW, Uri.parse("lumbre://…")))` con el mismo esquema que iOS y un `intent-filter` para `lumbre` en la actividad principal. El 2×2 y las filas tienen una sola acción (todo el widget); el 4×2 y el 4×3 tienen fondo + "Hacé gancho" + Capturar, como el mediano y el grande de iOS.

### Vista previa en el selector

- Android 15 o más: vistas previas generadas (`AppWidgetManager.setWidgetPreview`, limitado a unas dos llamadas por hora; en Glance, `providePreview` + `GlanceAppWidgetManager.setWidgetPreviews` desde Glance 1.2, verificar la versión). Se llama al primer inicio y después de iniciar sesión.
- Android 12 a 14: `previewLayout` con el mismo layout y datos de ejemplo.
- Android 11 o menos y respaldo: `previewImage` (PNG del 4×2 revelado en gris).
- Contenido de la vista previa: siempre el gancho de ejemplo "Podcast × ruinas" revelado, nunca datos de la persona. En iOS lo mismo con `placeholder(in:)` y `getSnapshot` cuando `context.isPreview`.

### Actualización

La app llama a `updateAll()` cuando cambia algo (igual que iOS, ver abajo) y agenda un `OneTimeWorkRequest` para la hora de recarga, que pasa el widget a "Sin datos" hasta que la app traiga el gancho nuevo.

---

## 5. Datos, links y analytics

### Lo que el widget necesita (provisorio)

Hoy la app guarda `LumbreShared.TodaySnapshot` (id, título, cuerpo, los dos hallazgos, estado y fecha). Le faltan el contador y el estado de la sesión. Propuesta, en el mismo App Group (`today.json` → `widget.json`):

```swift
struct WidgetState: Codable {
    enum Session: String, Codable { case signedOut, guest, account }
    enum Empty: String, Codable { case fewConcepts, noCandidates, usedToday }
    var session: Session
    var today: TodaySnapshot?        // nil si no hay gancho hoy
    var isExtra: Bool                // "Tu gancho extra está listo"
    var available: Int, total: Int   // contador
    var refillsAt: Date              // "Se recarga mañana a las 8:00"
    var conceptsUntilExtra: Int?     // "Guardá 3 hallazgos para ganar 1 extra"
    var empty: Empty?
    var updatedAt: Date
}
```

- La app lo escribe al cargar Hoy, después del reveal, al guardar o descartar el gancho, al capturar, al pedir una extra y al iniciar o cerrar sesión, y llama a `WidgetCenter.shared.reloadAllTimelines()`.
- Línea de tiempo: una entrada ahora y otra en `refillsAt`, que pasa a "Sin datos". El widget no llama al backend en la v1 (decisión conservadora: sin red ni sesión en la extensión).
- Archivo con `completeFileProtectionUntilFirstUserAuthentication` (como hoy) para que se lea con el teléfono bloqueado después del primer desbloqueo.
- Logs sin contenido de las notas (ya es así en `LumbreShared`).
- Por hacer: el snapshot trae título y cuerpo, pero el widget no los muestra hasta que el estado sea revelado.

### Deep links (provisorio)

El esquema `lumbre://` ya existe (`lumbre://auth-callback`, `Account.swift`) y `AppRoute` ya tiene `.today`, `.spark(id)` y `.capture(entry:)`. Falta el parser de URL.

| Link | Ruta | Efecto |
|---|---|---|
| `lumbre://spark/{sparkID}?entry=widget&size={size}` | `.spark(id)` | Por hacer: Hoy y arranca el reveal (`spark_revealed` con `entry = widget`). Revelado: detalle |
| `lumbre://today?entry=widget&size={size}` | `.today` | Hoy |
| `lumbre://capture?entry=widget&size={size}` | `.capture(entry: "widget")` | Sheet de Capturar (`capture_opened` con `entry = widget`) |
| `lumbre://account?entry=widget&size={size}` | nueva | Crear cuenta desde invitado (provisorio, depende del paso 14) |

`size`: `small`, `medium`, `large`, `circular`, `rectangular`, `inline`, `row`, `2x2`, `4x2`, `4x3`, `capture`.

### Analytics

- `widget_tapped` (`action`, `size`) lo manda la app al abrir el link. `action` hoy acepta `open_spark` y `capture`. Provisorio: sumar `open_app` para `today` y `account` (requiere tocar `docs/analytics.md`).
- `spark_revealed` con `entry = widget`, `capture_opened` con `entry = widget`: ya existen.
- `has_widget` (propiedad de persona): `WidgetCenter.getCurrentConfigurations` en iOS y `GlanceAppWidgetManager.getGlanceIds` en Android, al abrir la app.

### Feature flags (provisorio)

- `widget`: la extensión no puede consultar PostHog. La app escribe el valor del flag en el App Group; apagado, el widget muestra "Abrí Lumbre para empezar" sin contenido. El widget existe en el binario igual (no se puede sacar de la galería en caliente).
- `share_card_feed` y `share_card_text`: para el formato feed y el texto que acompaña la imagen.

---

## 6. Accesibilidad

- **VoiceOver / TalkBack:** el área del gancho es un solo elemento con la etiqueta de `widget.a11y.pending` o `widget.a11y.revealed` (la segunda es la misma que `accessibilitySummary`). Los botones van aparte: "Hacé gancho" y "Capturar una idea". Ilustraciones, la horquilla, el fondo, las ramitas y el cuervo: ocultos (`accessibilityHidden` / sin `contentDescription`). En Glance, `GlanceModifier.semantics { contentDescription = … }`.
- **Por hacer no adelanta el gancho** tampoco para el lector de pantalla: la etiqueta nombra los hallazgos, no el título.
- **Texto grande (iOS: de Large a AX5 en widgets; Android: escala de fuente hasta 200%):**
  - Chico: desde `.accessibility1`, sin la horquilla; por hacer queda "Tu gancho está listo" + "Hacé gancho"; revelado, solo el título (en la fuente del sistema si Fraunces no entra).
  - Mediano: sin categorías y sin cuerpo; el título hasta 3 líneas.
  - Grande: sin contador y sin par de hallazgos.
  - Accesorios: el sistema limita el tamaño; usar `ViewThatFits` en el rectangular.
  - Android: mismas reducciones con `LocalSize` + `fontScale` > 1,3.
- **Contraste:** todo el texto en `ink` o `ink-muted` (≥ 4,4:1 en gris y grafito). En la tarjeta, el 65% de `neuron` sobre `gray` da ≈ 5,5:1.
- **Estados nunca solo por color:** ramita gris o cuervo con el ojo cerrado + texto en todos los vacíos.
- **Movimiento:** el widget no anima nada propio; las transiciones de contenido son las del sistema.

---

## 7. Copy es/en

La fuente del copy es `design/copy/copy.json`: los textos nuevos de esta tabla están ahí en la pantalla `widget` (ids `widget.*`, con `%@` en lugar de `{a}`, `{time}`), y los que ya existen se reusan con su clave de siempre. Esta tabla es la referencia de dónde va cada uno.

Los marcados "ya existe" se reusan tal cual del código actual. La hora sale con el formato del sistema (`8:00` / `8:00 AM`).

| Id | es | en | Dónde |
|---|---|---|---|
| `widget.spark.name` | Gancho de hoy | Today's hook | Galería de widgets |
| `widget.spark.description` | Tu gancho del día y un atajo para capturar. | Your daily hook and a shortcut to capture. | Galería de widgets |
| `widget.capture.name` | Capturar | Capture | Galería de widgets · ya existe |
| `widget.capture.description` | Abrí Capturar directo desde la pantalla de inicio. | Open Capture straight from your Home Screen. | Galería de widgets |
| `widget.pending.title` | Tu gancho de hoy está listo | Your hook for today is ready | Por hacer (grande, mediano) · ya existe |
| `widget.pending.extra.title` | Tu gancho extra está listo | Your extra hook is ready | Por hacer, gancho extra · ya existe |
| `widget.pending.body` | Dos hallazgos tuyos de mundos distintos están por conectarse. | Two of your discoveries from different worlds are about to connect. | Por hacer (grande) · ya existe |
| `widget.pending.cta` | Hacé gancho | Make the hook | Botón principal (mediano, grande) · ya existe |
| `widget.pending.cta.short` | Hacé gancho | Make the hook | Botón del chico y del 2×2 |
| `widget.pending.lock` | Tu gancho está listo | Your hook is ready | Accesorios rectangular e inline |
| `widget.pending.pair` | {a} y {b} | {a} and {b} | Rectangular y fila 4×1 |
| `widget.revealed.label` | Tu gancho de hoy | Today's hook | Revelado (mediano) · ya existe |
| `widget.meter.available` | 1 gancho para hacer | 1 hook to make | Contador (grande) · ya existe |
| `widget.meter.lit` | Gancho de hoy hecho | Today's hook is made | Contador (grande) · ya existe |
| `widget.meter.used` | Usaste los ganchos de hoy | You've used today's hooks | Contador (grande) · ya existe |
| `widget.refill.tomorrow` | Se recarga mañana a las {time} | Refills tomorrow at {time} | Contador · ya existe |
| `widget.next.tomorrow` | El próximo, mañana a las {time} | Next one tomorrow at {time} | Revelado y sin gancho · ya existe |
| `widget.next.lock` | Próximo gancho: mañana {time} | Next hook: tomorrow {time} | Inline |
| `widget.next.lock.title` | Próximo gancho | Next hook | Rectangular, sin gancho |
| `widget.next.lock.when` | Mañana a las {time} | Tomorrow at {time} | Rectangular, sin gancho |
| `widget.used.title` | Ya hiciste el gancho de hoy | You've made today's hook | Sin gancho · ya existe |
| `widget.used.earn` | Guardá {n} hallazgos para ganar 1 extra | Save {n} discoveries to earn 1 extra | Sin gancho (grande, mediano) · ya existe |
| `widget.noMaterial.title` | Todavía no hay material para combinar | Nothing to connect yet | Sin material · ya existe |
| `widget.noMaterial.body` | Guardá hallazgos de temas distintos. | Save discoveries from different topics. | Sin material (mediano) |
| `widget.noMaterial.body.long` | Guardá algunos hallazgos de temas distintos: una frase, un link o una nota de voz. Con eso Lumbre hace tu primer gancho. | Save a few discoveries from different topics: a quote, a link or a voice note. That gives Lumbre what it needs to make your first hook. | Sin material (grande) · ya existe |
| `widget.capture.cta` | Capturar | Capture | Botón de captura · ya existe |
| `widget.capture.cta.long` | Capturar una idea | Capture an idea | Botón de captura (grande) · ya existe |
| `widget.capture.cta.neurons` | Capturar hallazgos | Capture discoveries | Sin material, sin gancho · ya existe |
| `widget.capture.hint` | Una frase, un link o una nota de voz | A quote, a link or a voice note | Widget Capturar |
| `widget.signedOut.title` | Abrí Lumbre para empezar | Open Lumbre to get started | Sin sesión |
| `widget.signedOut.body` | Guardá lo que te inspira. Cada mañana, dos de tus hallazgos de mundos distintos hacen gancho. | Save what inspires you. Every morning, two of your discoveries from different worlds make a hook. | Sin sesión (mediano, grande) · ya existe |
| `widget.guest.title` | Creá tu cuenta para recibir tu gancho diario | Create your account to get your daily hook | Invitado sin gancho (provisorio) |
| `widget.guest.body` | Mientras tanto, podés capturar hallazgos como invitado. | Meanwhile, you can capture discoveries as a guest. | Invitado sin gancho (provisorio) |
| `widget.noData.title` | Tu gancho nuevo te espera | Your new hook is waiting | Sin datos (después de la recarga) |
| `widget.noData.body` | Abrí Lumbre para traerlo. | Open Lumbre to load it. | Sin datos |
| `widget.open` | Abrir | Open | Sin datos |
| `widget.a11y.pending` | Gancho por hacer: {a}, de {catA}, con {b}, de {catB}. Tocá para hacerlo. | Hook to make: {a}, from {catA}, with {b}, from {catB}. Tap to make it. | VoiceOver y TalkBack |
| `widget.a11y.revealed` | Gancho: {title}. {body} Combina {a}, de {catA}, con {b}, de {catB}. | Hook: {title}. {body} Combines {a}, from {catA}, with {b}, from {catB}. | VoiceOver y TalkBack · ya existe |
| `widget.a11y.capture` | Capturar una idea | Capture an idea | Botón de captura · ya existe |
| `control.capture.title` | Capturar idea | Capture idea | Control de iOS 18 (propuesta) |
| `share.tagline` | Donde tus ideas hacen gancho | Where your ideas find their hook | Firma de la tarjeta · ya existe |
| `share.text` | Mi gancho de hoy en Lumbre: {title} | Today's hook from Lumbre: {title} | Texto que acompaña la imagen (provisorio) |
| `share.button` | Compartir imagen | Share image | Hoja de la tarjeta · ya existe |
| `share.sheet.title` | Tarjeta para compartir | Share card | Hoja de la tarjeta · ya existe |
| `share.format.story` | Para historias | For stories | Selector de formato (propuesta) |
| `share.format.feed` | Para publicaciones | For posts | Selector de formato (propuesta) |

---

## Fuentes

- Apple, Human Interface Guidelines, Widgets: tabla de tamaños por dispositivo, márgenes (16 pt, 11 pt ajustado), letra mínima 11 pt, Dynamic Type de Large a AX5, modos full color / accented / vibrant, StandBy, Always-On y placeholders. <https://developer.apple.com/design/human-interface-guidelines/widgets>
- Android, Provide flexible widget layouts: tabla de tamaños por celdas y fórmula 73n − 16 × 118m − 16. <https://developer.android.com/develop/ui/views/appwidgets/layouts>
- Android, Glance, Build UI: `SizeMode.Responsive`. <https://developer.android.com/develop/ui/compose/glance/build-ui>
- Android, Add previews to your widget picker: `setWidgetPreview` (Android 15), `previewLayout` (12+), `previewImage`. <https://developer.android.com/develop/ui/views/appwidgets/previews>
- Android 12, Widgets: esquinas (`system_app_widget_background_radius`, máximo 28 dp) y dynamic color. <https://developer.android.com/about/versions/12/features/widgets>
- Zonas seguras: no hay medidas oficiales para contenido orgánico. Instagram 250/250 y 340 abajo para ir a lo seguro: <https://www.moonb.io/blog/instagram-story-specs>, <https://argil.ai/blog/instagram-story-dimensions>. TikTok 160/480/120: <https://www.houseofmarketers.com/guide-to-safe-zones-tiktok-facebook-instagram-stories>, <https://blog.adnabu.com/tiktok/tiktok-ad-specs/>. WhatsApp: estimado.
