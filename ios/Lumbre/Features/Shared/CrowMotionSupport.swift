import LumbreDesign
import SwiftUI

// Apoyo de la app para el catálogo de movimiento (paso 95e).

extension View {
    /// Tirar para actualizar: una pluma que cae hamacándose en lugar del indicador del sistema (que `LumbreApp` deja
    /// transparente).
    func crowRefreshable(_ action: @escaping @MainActor () async -> Void) -> some View {
        modifier(CrowRefreshable(action: action))
    }

    /// Filas que entran desde arriba y se van cayendo, como la ramita (un hallazgo nuevo, uno borrado).
    func crowRowTransition() -> some View {
        transition(.asymmetric(insertion: .move(edge: .top).combined(with: .opacity),
                               removal: .offset(y: 12).combined(with: .opacity)))
    }
}

private struct CrowRefreshable: ViewModifier {
    let action: @MainActor () async -> Void
    @State private var refreshing = false

    func body(content: Content) -> some View {
        content
            .refreshable {
                refreshing = true
                await action()
                withAnimation(.easeOut(duration: 0.2)) { refreshing = false }
            }
            .overlay(alignment: .top) {
                if refreshing {
                    FeatherSway()
                        .padding(.top, Space.s2)
                        .transition(.opacity)
                        .allowsHitTesting(false)
                }
            }
    }
}

/// Espera larga: el cuervo picotea en lugar del indicador del sistema.
struct CrowLoader: View {
    var width: CGFloat = 60
    /// Sobre un botón negro o de Pro: el cuervo en el color del texto del botón.
    var ink: Color? = nil

    var body: some View {
        ImpulseLoader()
            .frame(width: width)
            .environment(\.crowInk, ink ?? Palette.ink)
    }
}

/// Una pantalla entera que carga: el cuervo picoteando en el medio. Cuando carga solo un pedazo de texto dentro de
/// una pantalla que ya se ve (un encabezado, una lista debajo, un precio), va el esqueleto gris de ese texto.
struct CrowLoadingScreen: View {
    var body: some View {
        CrowLoader(width: 72)
            .frame(maxWidth: .infinity, minHeight: 360)
            .accessibilityElement()
            .accessibilityLabel(Text("Cargando"))
    }
}

/// "Con tus palabras": la pluma traza una línea una vez junto al campo y queda como su ícono.
struct QuillMark: View {
    var body: some View {
        QuillLine()
            .frame(width: 44, height: 14)
            .accessibilityHidden(true)
    }
}
