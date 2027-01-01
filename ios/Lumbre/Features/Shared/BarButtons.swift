import LumbreDesign
import SwiftUI
import UIKit

// Los botones de la barra de arriba sin el vidrio del sistema, que dibuja un círculo con borde alrededor de cada uno.

extension ToolbarContent {
    /// El botón sin el fondo de vidrio que iOS 26 pone en la barra.
    @ToolbarContentBuilder
    func withoutGlass() -> some ToolbarContent {
        if #available(iOS 26, *) {
            sharedBackgroundVisibility(.hidden)
        } else {
            self
        }
    }
}

extension View {
    /// Volver con una flecha sola, sin el círculo de vidrio del botón del sistema. Deslizar desde el borde sigue
    /// funcionando (ver `UINavigationController` más abajo).
    func brandBackButton() -> some View {
        modifier(BrandBackButton())
    }
}

private struct BrandBackButton: ViewModifier {
    @Environment(\.dismiss) private var dismiss

    func body(content: Content) -> some View {
        content
            .navigationBarBackButtonHidden(true)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button { dismiss() } label: {
                        Image(systemName: "chevron.left")
                            .font(.body.weight(.semibold))
                            .foregroundStyle(Palette.ink)
                            .frame(width: 44, height: 44)
                            .contentShape(Rectangle())
                    }
                    .accessibilityLabel(Text("Atrás"))
                }
                .withoutGlass()
            }
    }
}

/// Con el botón de volver propio, el gesto de deslizar desde el borde izquierdo se apaga: esto lo vuelve a prender.
extension UINavigationController: @retroactive UIGestureRecognizerDelegate {
    override open func viewDidLoad() {
        super.viewDidLoad()
        interactivePopGestureRecognizer?.delegate = self
    }

    public func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        viewControllers.count > 1
    }
}

// MARK: Cerrar una hoja (auditoría E10)

/// Cerrar una hoja sin confirmar nada: la cruz fina de la marca, siempre arriba a la izquierda. "Listo" queda solo
/// para confirmar lo que se hizo. La etiqueta va en el botón (no en el ícono, que VoiceOver no lee).
struct SheetCloseButton: View {
    var label: LocalizedStringKey = "Cerrar"
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            BrandIcon(.cross)
                .foregroundStyle(Palette.ink)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .accessibilityLabel(Text(label))
    }
}

/// La cruz de marca en la barra de una hoja, sin el vidrio del sistema.
struct SheetCloseToolbarItem: ToolbarContent {
    var label: LocalizedStringKey = "Cerrar"
    var isDisabled = false
    let action: () -> Void

    var body: some ToolbarContent {
        ToolbarItem(placement: .cancellationAction) {
            SheetCloseButton(label: label, action: action)
                .disabled(isDisabled)
        }
        .withoutGlass()
    }
}
