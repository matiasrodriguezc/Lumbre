import SwiftUI

extension EnvironmentValues {
    /// Pantallas más simples (paso 95h, flag `quiet_screens`): los íconos del sistema pasan a piezas del cuervo.
    @Entry public var quietScreens: Bool = false
}

/// Un ícono del universo del cuervo en lugar de un símbolo del sistema. Toma el color del texto que lo rodea, así sirve
/// en filas, botones claros y botones negros. Con el mundo del cuervo o las pantallas simples apagados, dibuja el
/// símbolo del sistema de antes.
public struct BrandIcon: View {
    public enum Kind: Sendable {
        /// El gancho: guardar, el gancho de origen.
        case hook
        /// La ramita: un hallazgo, combinar, temas.
        case twig
        /// La pluma: escribir, planificar.
        case feather
        /// La cabeza del cuervo: lo que hace Lumbre por vos.
        case crow
        /// La hoja de pandano: la semana, lo que ya hiciste.
        case leaf
    }

    let kind: Kind
    let system: String
    @Environment(\.crowWorld) private var crowWorld
    @Environment(\.quietScreens) private var quietScreens
    @ScaledMetric(relativeTo: .body) private var size: CGFloat = 18

    /// `system`: el símbolo que se usa si el universo del cuervo está apagado.
    public init(_ kind: Kind, system: String) {
        self.kind = kind
        self.system = system
    }

    public var body: some View {
        if crowWorld && quietScreens {
            let art = Self.art(kind)
            // Las piezas largas (gancho, pluma, hoja) van en diagonal, como en las pestañas, para llenar el cuadrado.
            let diagonal = kind == .hook || kind == .feather || kind == .leaf
            NeuralShape(rings: art.layers[0].rings, canvas: art.size)
                .fill(.foreground)
                .aspectRatio(art.size, contentMode: .fit)
                .frame(width: diagonal ? size * 1.35 : size)
                .rotationEffect(.degrees(diagonal ? -45 : 0))
                .frame(width: size, height: size)
                .accessibilityHidden(true)
        } else {
            Image(systemName: system)
        }
    }

    private static func art(_ kind: Kind) -> NeuralArt {
        switch kind {
        case .hook: NeuralArt.forkTool
        case .twig: NeuralArt.twig
        case .feather: NeuralArt.feather
        case .crow: NeuralArt.crowHead
        case .leaf: NeuralArt.pandanusLeaf
        }
    }
}

#Preview {
    HStack(spacing: 20) {
        BrandIcon(.hook, system: "bookmark")
        BrandIcon(.twig, system: "plus.circle")
        BrandIcon(.feather, system: "text.bubble")
        BrandIcon(.crow, system: "wand.and.sparkles")
        BrandIcon(.leaf, system: "calendar")
    }
    .environment(\.quietScreens, true)
    .padding()
    .background(Palette.bg)
}

/// Un `Label` que con las pantallas más simples pierde el símbolo del sistema y queda solo el texto. Para los íconos que
/// no tienen pieza del cuervo que los reemplace (el tipo de fuente, el link).
public struct QuietIconLabelStyle: LabelStyle {
    public init() {}

    public func makeBody(configuration: Configuration) -> some View {
        QuietIconLabel(configuration: configuration)
    }

    private struct QuietIconLabel: View {
        let configuration: LabelStyleConfiguration
        @Environment(\.crowWorld) private var crowWorld
        @Environment(\.quietScreens) private var quietScreens

        var body: some View {
            if crowWorld && quietScreens {
                configuration.title
            } else {
                Label(configuration)
            }
        }
    }
}

extension LabelStyle where Self == QuietIconLabelStyle {
    public static var quietIcon: QuietIconLabelStyle { QuietIconLabelStyle() }
}

/// La marca de elegido (planes, notas a importar): con las pantallas más simples, un círculo negro con el gancho
/// adentro o un aro vacío, en vez del tilde del sistema.
public struct SelectionMark: View {
    let isSelected: Bool
    @Environment(\.crowWorld) private var crowWorld
    @Environment(\.quietScreens) private var quietScreens
    @ScaledMetric(relativeTo: .title2) private var size: CGFloat = 26

    public init(isSelected: Bool) {
        self.isSelected = isSelected
    }

    public var body: some View {
        if crowWorld && quietScreens {
            ZStack {
                if isSelected {
                    Circle().fill(Palette.ink)
                    HookGlyph()
                        .frame(width: size * 0.62)
                        .rotationEffect(.degrees(-45))
                        .foregroundStyle(Palette.onAccent)
                } else {
                    Circle().strokeBorder(Palette.borderStrong, lineWidth: 1.5)
                }
            }
            .frame(width: size, height: size)
            .accessibilityHidden(true)
        } else {
            Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
        }
    }
}
