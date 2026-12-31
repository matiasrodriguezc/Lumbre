# NeuralIllustration
Ilustraciones de estados vacíos: escenas del cuervo que dicen en qué punto está el usuario. Con el flag `crow_world` apagado dibuja las de la identidad neuronal anterior.

- `emptyVault`: el cuervo solo en el suelo, que ladea la cabeza al aparecer. Colección vacía o pocos hallazgos para conectar.
- `emptyCircuits`: el cuervo con tres ramitas sueltas, todavía sin juntar. Todavía no hay proyectos.
- `beforeSpark`: el cuervo dormido, con dos ramitas lejos. Hoy no hubo un buen par.
- `offline`: el cuervo junto a unas ramitas partidas. Sin conexión.
- Van arriba del título del estado vacío, en lugar del símbolo del sistema, a unos 180pt de ancho. El consumidor provee título, mensaje (con dirección, no disculpas) y acción.
- Colores por rol: el cuervo y las ramitas en `ink`, el suelo en `border`, las ramitas partidas en `border-strong`. El ladeo es una vez y nunca con Reducir movimiento. Decorativas: ocultas a lectores de pantalla.
- iOS: `NeuralIllustration(.emptyVault)`; en la app, `EmptyStateLabel` la usa cuando el flag `neural_identity` está activo. Referencia visual en `design/exploraciones/universo-cuervo/` (`vacio-*.svg`).
