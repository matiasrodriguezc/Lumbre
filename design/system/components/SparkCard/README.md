# SparkCard
La tarjeta del gancho del día: dos hallazgos que se conectan (A × B) y la idea que resulta, con sus acciones.

- El consumidor provee: los dos hallazgos (título + dominio), el título del gancho (`spark-hero`, forma "A × B"), la explicación (2–3 frases, `body`) y las acciones.
- Acciones en este orden: `primary` "Guardar idea", `secondary` "Planificar" (abre el chat Pro o el paywall), `ghost` "No me sirve" (pide motivo en un sheet: alimenta la personalización).
- Entre los dos hallazgos va la horquilla (componente Synapse, en `lit`): dos ramitas que se juntan en un nudo del que sale el gancho, con el rosa en el nudo. Un hallazgo es el mango y el otro se vuelve el gancho. Detrás del flag `neural_identity`; sin él, el signo ×.
- Sin tarjeta: los nombres de los dos hallazgos a los costados, la horquilla completa con el nudo `spark`, y abajo el título, la explicación y las acciones. Una por pantalla.
- Accesibilidad: VoiceOver/TalkBack leen "Gancho: Podcast por ruinas" y luego la explicación; los hallazgos A y B son elementos agrupados.
