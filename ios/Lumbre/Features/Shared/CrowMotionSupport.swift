import LumbreDesign
import SwiftUI

// Apoyo de la app para el catálogo de movimiento (paso 95e, flag `crow_motion`).

extension View {
    /// Tirar para actualizar: con `crow_motion`, una pluma que cae hamacándose en lugar del indicador del sistema
    /// (que `LumbreApp` deja transparente con el flag prendido).
    func crowRefreshable(_ action: @escaping @MainActor () async -> Void) -> some View {
        modifier(CrowRefreshable(action: action))
    }

    /// Filas que entran desde arriba y se van cayendo, como la ramita (un hallazgo nuevo, uno borrado).
    func crowRowTransition(_ enabled: Bool) -> some View {
        transition(enabled
            ? .asymmetric(insertion: .move(edge: .top).combined(with: .opacity),
                          removal: .offset(y: 12).combined(with: .opacity))
            : .identity)
    }
}

private struct CrowRefreshable: ViewModifier {
    let action: @MainActor () async -> Void
    @Environment(\.crowMotion) private var crowMotion
    @Environment(\.crowWorld) private var crowWorld
    @State private var refreshing = false

    func body(content: Content) -> some View {
        content
            .refreshable {
                refreshing = crowMotion && crowWorld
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

/// Espera larga: con `crow_motion`, el cuervo picotea en lugar del indicador del sistema.
/// Los indicadores chicos dentro de botones quedan como están.
struct CrowLoader: View {
    var width: CGFloat = 60
    /// Sobre un botón negro o de Pro: el cuervo en el color del texto del botón.
    var ink: Color? = nil
    @Environment(\.crowMotion) private var crowMotion

    var body: some View {
        if crowMotion {
            ImpulseLoader()
                .frame(width: width)
                .environment(\.crowInk, ink ?? Palette.ink)
        } else {
            ProgressView().tint(ink)
        }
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

/// "Con tus palabras": con `crow_motion`, la pluma traza una línea una vez junto al campo y queda como su ícono.
struct QuillMark: View {
    @Environment(\.crowMotion) private var crowMotion

    var body: some View {
        if crowMotion {
            QuillLine()
                .frame(width: 44, height: 14)
                .accessibilityHidden(true)
        }
    }
}
