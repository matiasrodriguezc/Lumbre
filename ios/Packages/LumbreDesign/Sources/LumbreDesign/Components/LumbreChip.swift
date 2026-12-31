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
    let systemImage: String?
    let variant: Variant

    public init(_ title: String, systemImage: String? = nil, variant: Variant = .plain) {
        self.title = title
        self.systemImage = systemImage
        self.variant = variant
    }

    @Environment(\.crowWorld) private var crowWorld
    @Environment(\.quietScreens) private var quietScreens

    public var body: some View {
        // Pantallas más simples (paso 95h): la categoría es texto chico en mayúsculas, como en Colección, y los
        // filtros van sin el ícono del sistema.
        if crowWorld && quietScreens {
            if variant == .plain {
                Text(title.uppercased())
                    .font(.caption2.weight(.medium))
                    .tracking(1)
                    .foregroundStyle(Palette.inkMuted)
            } else {
                chip(showsIcon: false)
            }
        } else {
            chip(showsIcon: true)
        }
    }

    private func chip(showsIcon: Bool) -> some View {
        HStack(spacing: Space.s1) {
            if showsIcon, let systemImage {
                Image(systemName: systemImage).imageScale(.small)
            }
            Text(title)
        }
        .font(.footnote.weight(.medium))
        .foregroundStyle(variant == .on ? Palette.onAccent : Palette.ink)
        .padding(.horizontal, Space.s3)
        .padding(.vertical, 6)
        .background {
            let shape = Capsule()
            switch variant {
            case .plain: shape.fill(Palette.surfaceAlt)
            case .select: shape.strokeBorder(Palette.borderStrong, lineWidth: 1)
            case .on: shape.fill(Palette.accent)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(variant == .on ? .isSelected : [])
    }
}
