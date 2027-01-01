import LumbreCore
import LumbreDesign
import SwiftUI

// Las piezas del modal del reveal: el reconocedor del swipe y los botones redondos de abajo.

/// El swipe del reveal: un `UIPanGestureRecognizer` que se instala en el `UIScrollView` que contiene al panel.
/// Empieza solo si el toque cae sobre el panel y el movimiento está a menos de 30° de la horizontal; el pan del scroll
/// espera a que falle, así un arrastre vertical scrollea como siempre (con texto grande el panel scrollea).
struct ScrollSwipeRecognizer: UIViewRepresentable {
    var isEnabled: Bool
    /// También hacia arriba (compartir), pero solo si el scroll no tiene para dónde ir: si no, le ganaría al scroll.
    var allowsUp: Bool
    /// El eje (se decide al empezar) y cuánto se movió.
    var onChanged: (Axis, CGSize) -> Void
    /// Velocidad al soltar y si el sistema lo canceló.
    var onEnded: (CGPoint, Bool) -> Void

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> AnchorView {
        let view = AnchorView()
        view.isUserInteractionEnabled = false
        view.coordinator = context.coordinator
        context.coordinator.anchor = view
        return view
    }

    func updateUIView(_ view: AnchorView, context: Context) {
        context.coordinator.onChanged = onChanged
        context.coordinator.onEnded = onEnded
        context.coordinator.allowsUp = allowsUp
        context.coordinator.pan.isEnabled = isEnabled
    }

    static func dismantleUIView(_ view: AnchorView, coordinator: Coordinator) {
        coordinator.pan.view?.removeGestureRecognizer(coordinator.pan)
    }

    /// Ocupa el lugar del panel y, al entrar en la ventana, busca el scroll que lo contiene.
    final class AnchorView: UIView {
        weak var coordinator: Coordinator?

        override func didMoveToWindow() {
            super.didMoveToWindow()
            guard window != nil, let coordinator, coordinator.pan.view == nil else { return }
            var ancestor = superview
            while let view = ancestor, !(view is UIScrollView) { ancestor = view.superview }
            guard let scrollView = ancestor as? UIScrollView else { return }
            scrollView.addGestureRecognizer(coordinator.pan)
            scrollView.panGestureRecognizer.require(toFail: coordinator.pan)
        }
    }

    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        let pan = UIPanGestureRecognizer()
        weak var anchor: UIView?
        var allowsUp = false
        var axis: Axis = .horizontal
        var onChanged: (Axis, CGSize) -> Void = { _, _ in }
        var onEnded: (CGPoint, Bool) -> Void = { _, _ in }

        override init() {
            super.init()
            pan.delegate = self
            pan.addTarget(self, action: #selector(handle(_:)))
        }

        @objc private func handle(_ pan: UIPanGestureRecognizer) {
            switch pan.state {
            case .began, .changed:
                let t = pan.translation(in: pan.view)
                onChanged(axis, CGSize(width: t.x, height: t.y))
            case .ended:
                onEnded(pan.velocity(in: pan.view), false)
            case .cancelled, .failed:
                onEnded(.zero, true)
            default:
                break
            }
        }

        func gestureRecognizerShouldBegin(_ recognizer: UIGestureRecognizer) -> Bool {
            guard recognizer === pan, let anchor else { return true }
            guard anchor.bounds.contains(pan.location(in: anchor)) else { return false }
            let translation = pan.translation(in: pan.view)
            if abs(translation.y) <= 0.58 * abs(translation.x) {
                axis = .horizontal
                return true
            }
            // Hacia arriba, solo si el contenido entra entero: con texto grande el panel scrollea y el gesto es del scroll.
            guard allowsUp, translation.y < 0, abs(translation.x) <= 0.58 * abs(translation.y),
                  let scrollView = pan.view as? UIScrollView else { return false }
            let visible = scrollView.bounds.height - scrollView.adjustedContentInset.top - scrollView.adjustedContentInset.bottom
            guard scrollView.contentSize.height <= visible + 1 else { return false }
            axis = .vertical
            return true
        }
    }
}

/// Botón redondo de abajo del reveal. Guardar va lleno (negro con el tick rosa, como el botón principal con su punto);
/// los otros, de contorno.
struct RevealRoundButton: View {
    /// La pieza del cuervo del botón.
    let brand: BrandIcon.Kind
    let size: CGFloat
    let isFilled: Bool
    let action: () -> Void

    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        Button(action: action) {
            icon
                .frame(width: size, height: size)
                .background {
                    // Sin borde: el botón claro se separa del fondo por la sombra.
                    Circle().fill(isFilled ? Palette.ink : Palette.surface)
                        .shadow(color: Palette.neuron.opacity(0.14), radius: 10, y: 4)
                }
                .opacity(isEnabled ? 1 : 0.4)
                .contentShape(Circle())
        }
        .buttonStyle(RevealRoundButtonStyle())
    }

    @ViewBuilder
    private var icon: some View {
        BrandIcon(brand, scale: size * 0.36 / 18)
            // En el botón negro, el gancho en claro: el rosa de la pantalla ya está en el nudo del gancho (uno por pantalla).
            .foregroundStyle(isFilled ? Palette.surface : Palette.ink)
    }
}

private struct RevealRoundButtonStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.92 : 1)
            .animation(reduceMotion ? nil : .spring(duration: 0.2, bounce: 0.4), value: configuration.isPressed)
    }
}
