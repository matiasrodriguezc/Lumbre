import SwiftUI

/// Pill para dominios y filtros. Los dominios no llevan un color cada uno: se distinguen por texto e ícono.
public struct LumbreChip: View {
    public enum Variant: Sendable {
        /// Dominio de una neurona.
        case plain
        /// Filtro sin elegir.
        case select
        /// Filtro elegido.
        case on
    }

    let title: String
    let variant: Variant

    public init(_ title: String, variant: Variant = .plain) {
        self.title = title
        self.variant = variant
    }

    public var body: some View {
        // Pantallas más simples (paso 95h): la categoría es texto chico en mayúsculas, como en Colección, y las
        // opciones van sin ícono.
        if variant == .plain {
            // Versalitas con el estilo, no con el texto (auditoría E24): VoiceOver y la traducción leen la palabra normal.
            Text(title)
                .font(.caption2.weight(.medium))
                .textCase(.uppercase)
                .tracking(1)
                .foregroundStyle(Palette.inkMuted)
        } else {
            chip
        }
    }

    private var chip: some View {
        Text(title)
        .font(.footnote.weight(.medium))
        .foregroundStyle(variant == .on ? Palette.onAccent : Palette.ink)
        .padding(.horizontal, Space.s3)
        .padding(.vertical, 6)
        .background {
            let shape = Capsule()
            switch variant {
            case .plain: shape.fill(Palette.surfaceAlt)
            case .select: shape.fill(Palette.surfaceAlt)
            case .on: shape.fill(Palette.accent)
            }
        }
        // El chip se ve chico, pero se toca en 44 pt de alto (auditoría E22).
        .frame(minHeight: 44)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(variant == .on ? .isSelected : [])
    }
}
