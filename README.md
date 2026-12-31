# Lumbre

[![Backend](https://github.com/matiasrodriguezc/Lumbre/actions/workflows/backend.yml/badge.svg)](https://github.com/matiasrodriguezc/Lumbre/actions/workflows/backend.yml) [![iOS](https://github.com/matiasrodriguezc/Lumbre/actions/workflows/ios.yml/badge.svg)](https://github.com/matiasrodriguezc/Lumbre/actions/workflows/ios.yml)

App de creatividad por recombinación (idea stacking) para iOS (SwiftUI) y Android (Jetpack Compose). Cada mañana, dos hallazgos de dominios distintos de tu colección hacen gancho. La interfaz habla de hallazgos, Colección, Proyectos y ganchos (`plan.md` §3).

## Estado (31/12/2026)

| Fase | Dónde está |
|---|---|
| F0 Validar | Landing con fila y referidos y demo web del gancho hechas y probadas en local; falta publicarlas (H1). Kits de entrevistas, trámites y build in public listos. |
| F1 Diseño | Identidad del cuervo de Nueva Caledonia (logo, horquilla, gancho tallado, movimiento), tokens, copy es/en, estados, reveal, tarjeta, widgets y prototipo. Faltan Figma (H5) y el test con 5 personas (H6). |
| F2 Backend e IA | Esquema con RLS, cuotas, auth (invitado y email), captura, conceptualización, links, adjuntos, emparejamiento, planificador v3, resumen semanal, proyectos en la mira, RevenueCat, export y borrado, costos, OpenAPI y attestation. `lumbre-dev` en São Paulo. Faltan Apple y Google (20b), el modelo de embeddings (22), el prompt del gancho (30), las claves reales (H1), un clasificador de moderación y staging/prod. |
| F3 iOS | La app está casi entera, contra `lumbre-dev` o con datos de prueba (`-mock`): Hoy con el reveal de la horquilla, Capturar (la pluma, aparte de la barra) y cola offline, Share Extension, OCR, Colección, Proyectos en la mira con "Estoy trabado", planificador, widgets y App Intents, tarjeta, Perfil y onboarding. Faltan analytics y crashes (44), el cobro real (54), VoiceOver en dispositivo y TestFlight. |
| F6–F7 | Revisión de seguridad (del 16/10: no cubre lo de diciembre), prueba de carga 10x, borradores legales, privacy manifest, fichas de tienda y kit de lanzamiento. Las capturas de tienda siguen con la neurona (94b). |
| F5 Android | Sin empezar (espera H9). |
| Ideas nuevas | El gancho guardado se vuelve hallazgo, importar notas, lentes del planificador, temas puente, swipe en el reveal, volver sin culpa, principios propios, resumen semanal y prueba del planificador en gratis, cada una detrás de su flag. Faltan la perilla de distancia (91) y el gancho híbrido (98). |

El detalle paso por paso está en `plan-ejecucion.md`, y las tareas que dependen de vos en su sección "Te toca a vos". La más bloqueante es **H1** (cuentas de Apple, Anthropic, RevenueCat, PostHog, etc.). La auditoría del 31/12 (`docs/auditoria-2026-12-31.md`) ordena lo que falta antes de lanzar. El CI no corre en GitHub hasta resolver la facturación (H13); en local pasa completo.

## Estructura

| Carpeta | Qué va |
|---|---|
| `ios/` | App de iOS: proyecto de Xcode, Share Extension (`LumbreShare`), widgets (`LumbreWidgets`) y paquetes SPM (`LumbreDesign`, `LumbreCore`). Ver `ios/README.md`. |
| `android/` | App de Android en Jetpack Compose. Por ahora solo el README: se arma en el paso 69. |
| `backend/` | Supabase: migraciones, Edge Functions, tests (pgTAP, Deno, e2e, carga), set de evaluación del gancho y contrato OpenAPI. Ver `backend/README.md`. |
| `web/` | Landing con la fila y la demo web del gancho, sin build. Ver `web/README.md`. |
| `design/` | Design system, identidad, copy, estados, reveal, tarjeta, prototipo, kit de test y capturas de tienda. Ver `design/README.md`. |
| `docs/` | Plan maestro visual, analytics, auditoría y los kits por paso: trámites, entrevistas, build in public, beta, legal, tiendas y lanzamiento. Ver `docs/README.md`. |

## Archivos clave

| Archivo | Qué es |
|---|---|
| `plan.md` | Documento de referencia con todas las decisiones. Si algo contradice a otro archivo, manda este. |
| `plan-ejecucion.md` | Plan de ejecución del backlog de Linear, un paso por sesión, con el estado de cada uno. |
| `CLAUDE.md` | Reglas de trabajo del proyecto para Claude Code. |
| `docs/plan-maestro.html` | Plan visual: flujo de pantallas, mockups iOS/Android, arquitectura, costos, fases y marketing. Abrir en el navegador. |
| `docs/analytics.md` | Métrica norte, métricas de soporte y catálogo de eventos. |
| `docs/auditoria-2026-12-31.md` | Auditoría de punta a punta: bloqueantes, limpieza, producto, marca y crecimiento. El backlog vive en Linear, proyecto Lumbre (equipo MAT, desde MAT-199). |
| `design/system/README.md` | Brand book: principios, voz, color (paleta "Gris neurona"), tipografía, logo, mundo del cuervo, plataformas. |
| `design/system/tokens.json` | Tokens de diseño: fuente única para Swift, Kotlin y CSS (`tokens.css`). |
| `design/copy/copy.json` | Copy es/en de todas las pantallas; `copy.py` lo vuelca a los String Catalogs y a `strings.xml`. |
| `backend/supabase/migrations/` | Esquema de Postgres + pgvector: hallazgos (`concepts`), ganchos (`sparks`), cuotas, auth, dominios, waitlist, costos y RLS. |
| `backend/openapi.yaml` | Contrato de las Edge Functions; los clientes de Swift y Kotlin se generan con `backend/scripts/generate-clients.sh`. |
| `backend/SECURITY-REVIEW.md` · `backend/LOAD-TEST.md` | Revisión de seguridad (paso 62) y prueba de carga del batch (paso 63). |

## Para arrancar

Backend local (con Docker abierto; usa los puertos 555xx):

```bash
cd backend && supabase start
```

App de iOS con datos de prueba: abrir `ios/Lumbre.xcodeproj` y correr el esquema `Lumbre` con el argumento `-mock` (o `-mockPro`). Los comandos de build y tests están en `ios/README.md`.

Mockups de diseño:

```bash
python3 -m http.server 8765 -d design
```

## Versiones publicadas

- Plan maestro: https://claude.ai/artifact/5iV97U3ZbfsQG7YLNhQRrv
- Design system: https://claude.ai/artifact/9WfjY7YYfFwNrd92prTw3D
