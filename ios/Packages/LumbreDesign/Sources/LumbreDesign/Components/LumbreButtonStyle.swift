import SwiftUI

/// Botón en cuatro variantes. `primary` va una sola vez por pantalla; `pro` solo para compras y funciones Pro.
///
/// La estética de la marca (paso 95l): esquinas casi rectas, como una herramienta tallada; el texto
/// en versalitas espaciadas, como los pies editoriales; el secundario con un filete en tinta y el botón sin fondo con un
/// filete corto debajo en vez del subrayado. El rosa nunca va en un botón.
public struct LumbreButtonStyle: ButtonStyle {
    public enum Variant: Sendable {
        case primary
        case secondary
        case ghost
        case pro
    }

    let variant: Variant
    let fullWidth: Bool
    @Environment(\.isEnabled) private var isEnabled

    public init(_ variant: Variant, fullWidth: Bool = false) {
        self.variant = variant
        self.fullWidth = fullWidth
    }

    /// Las esquinas del botón de la marca: casi rectas.
    public static let brandRadius: CGFloat = 3

    public func makeBody(configuration: Configuration) -> some View {
        let shape = RoundedRectangle(cornerRadius: Self.brandRadius, style: .continuous)
        return configuration.label
            .font(.footnote.weight(.semibold))
            .textCase(.uppercase)
            .tracking(1.1)
            .labelStyle(BrandButtonLabelStyle())
            .lineLimit(1)
            // En dos botones lado a lado, "Planificar" y "Compartir" se achican un poco antes de cortarse.
            .minimumScaleFactor(0.8)
            .multilineTextAlignment(.center)
            .foregroundStyle(foreground)
            // Un spinner adentro toma el color del texto: sobre negro, no desaparece.
            .tint(foreground)
            .padding(.horizontal, variant == .ghost ? Space.s2 : Space.s3)
            .padding(.vertical, Space.s3)
            .frame(maxWidth: fullWidth ? .infinity : nil, minHeight: 48)
            .background {
                switch variant {
                case .primary: shape.fill(Palette.accent)
                case .pro: shape.fill(Palette.pro)
                case .secondary: shape.fill(Palette.surfaceAlt)
                case .ghost:
                    // Un filete corto debajo, en vez del subrayado del sistema.
                    VStack {
                        Spacer()
                        Rectangle().fill(Palette.inkMuted.opacity(0.6)).frame(width: 18, height: 1)
                            .padding(.bottom, Space.s2)
                    }
                }
            }
            .contentShape(shape)
            .opacity(isEnabled ? (configuration.isPressed ? 0.7 : 1) : 0.4)
            .scaleEffect(configuration.isPressed ? 0.985 : 1)
            .animation(.snappy(duration: 0.15), value: configuration.isPressed)
    }

    private var foreground: Color {
        switch variant {
        case .primary: return Palette.onAccent
        case .pro: return Palette.onPro
        case .secondary: return Palette.ink
        // El rosa va solo sobre negro: el botón sin fondo es gris.
        case .ghost: return Palette.inkMuted
        }
    }
}

/// En un botón de la marca, el ícono va chico y separado del texto en versalitas.
private struct BrandButtonLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: Space.s2) {
            configuration.icon.imageScale(.small).font(.callout)
            configuration.title
        }
    }
}

public extension ButtonStyle where Self == LumbreButtonStyle {
    static func lumbre(_ variant: LumbreButtonStyle.Variant, fullWidth: Bool = false) -> LumbreButtonStyle {
        LumbreButtonStyle(variant, fullWidth: fullWidth)
    }
}
