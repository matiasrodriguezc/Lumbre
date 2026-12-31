# Synapse
La horquilla: dos ramitas entran desde los costados y se juntan en un nudo, y del nudo se talla el gancho, como hace el cuervo real (Hunt y Gray 2004; Klump et al. 2015). Un hallazgo es el mango, el otro se vuelve el gancho, y el rosa queda en el nudo, sobre negro. Es la ilustración del momento del gancho. El componente conserva el nombre de antes; con el flag `crow_world` dibuja la horquilla (`ForkHook`, antes `TwigCross`) y con el flag apagado, la sinapsis de la identidad neuronal anterior.

- Va entre los dos hallazgos de la SparkCard (56–64pt de ancho), en el reveal (`SynapseReveal`), en la tarjeta para compartir y en el widget. En ningún otro lado.
- Estados: `lit` (juntas en el nudo, con el gancho y el rosa `spark` en el nudo), `reaching` (juntas, sin el rosa) y `apart` (en espera: las ramitas separadas, cada una en su mitad).
- Lienzo de 240 × 80 (3:1), el mismo de antes, así que ocupa el mismo lugar. En el reveal las ramitas se deslizan hasta juntarse en el nudo y a los 650 ms sale el gancho, con el rosa en el nudo, con el mismo háptico (ver `design/reveal/README.md`).
- Sin el rosa en el nudo cuando ya hay otro rosa protagonista en pantalla (por ejemplo, el onboarding con "Empezar").
- Ramitas en `ink`, así funciona en los dos temas. Es decorativo: se oculta a VoiceOver/TalkBack; el par de hallazgos ya se lee como texto.
- iOS: `Synapse(.lit)` en LumbreDesign. Formas generadas desde `identidad/generar.py` (`NeuralArt.roceLeft` y `roceRight`).
