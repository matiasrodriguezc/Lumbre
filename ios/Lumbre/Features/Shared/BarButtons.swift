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
