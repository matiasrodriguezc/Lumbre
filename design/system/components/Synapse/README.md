# Synapse
El roce: dos ramitas que entran desde los costados y se cruzan, con la estrella de la chispa en el cruce. Es la ilustración del momento chispa. El componente conserva el nombre de antes; con el flag `crow_world` dibuja el roce (`TwigCross`) y con el flag apagado, la sinapsis de la identidad neuronal anterior.

- Va entre los dos hallazgos de la SparkCard (56–64pt de ancho), en el reveal (`SynapseReveal`), en la tarjeta para compartir y en el widget. En ningún otro lado.
- Estados: `lit` (cruzadas, con la estrella `spark`), `reaching` (cruzadas, sin estrella) y `apart` (en espera: las ramitas separadas, cada una en su mitad).
- Lienzo de 240 × 80 (3:1), el mismo de antes, así que ocupa el mismo lugar. En el reveal las ramitas se deslizan hasta cruzarse y a los 650 ms salta la estrella, con el mismo háptico (ver `design/reveal/README.md`).
- Sin estrella cuando ya hay otro rosa protagonista en pantalla (por ejemplo, el onboarding con "Empezar").
- Ramitas en `ink`, así funciona en los dos temas. Es decorativo: se oculta a VoiceOver/TalkBack; el par de hallazgos ya se lee como texto.
- iOS: `Synapse(.lit)` en LumbreDesign. Formas generadas desde `identidad/generar.py` (`NeuralArt.roceLeft` y `roceRight`).
