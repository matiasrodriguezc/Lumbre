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
        /// Pasar la ramita: compartir (paso 95k).
        case pass
        /// Una ramita con brotes: más acciones, en vez de los tres puntos (paso 95k).
        case sprig
        /// Una flecha de línea fina, como en los pies editoriales: ir a otra pantalla, en vez del chevron (paso 95l).
        case forward
        /// La misma flecha hacia abajo: abrir un menú de opciones, en vez del chevron hacia abajo (paso 95l).
        case down
        /// Una cruz de línea fina: no me sirve, cerrar (paso 95l).
        case cross
    }

    let kind: Kind
    let system: String
    @Environment(\.crowWorld) private var crowWorld
    @Environment(\.quietScreens) private var quietScreens
    @ScaledMetric(relativeTo: .body) private var baseSize: CGFloat = 18
    private let scale: CGFloat
    private var size: CGFloat { baseSize * scale }

    /// `system`: el símbolo que se usa si el universo del cuervo está apagado. `scale`: para los íconos que acompañan
    /// texto chico, como las flechas de las filas.
    public init(_ kind: Kind, system: String, scale: CGFloat = 1) {
        self.kind = kind
        self.system = system
        self.scale = scale
    }

    public var body: some View {
        if crowWorld && quietScreens, kind.isStroke {
            Self.strokes(kind)
                .stroke(.foreground, style: StrokeStyle(lineWidth: size * 0.1, lineCap: .round, lineJoin: .round))
                .frame(width: size, height: size)
                .accessibilityHidden(true)
        } else if crowWorld && quietScreens {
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
        case .twig, .pass, .sprig, .forward, .down, .cross: NeuralArt.twig
        case .feather: NeuralArt.feather
        case .crow: NeuralArt.crowHead
        case .leaf: NeuralArt.pandanusLeaf
        }
    }

    /// Las dos piezas de línea, en un lienzo de 24: la ramita que se pasa (con la flecha hacia adelante) y la ramita
    /// con dos brotes.
    private static func strokes(_ kind: Kind) -> some Shape {
        switch kind {
        case .pass:
            UnitStrokes(segments: [[(3, 18), (17, 11)], [(8, 15.5), (9.2, 12.4)], [(14.5, 6.5), (20.5, 9.6), (17.4, 15.2)]])
        case .forward:
            UnitStrokes(segments: [[(4, 12), (20, 12)], [(15, 7.5), (20, 12), (15, 16.5)]])
        case .down:
            UnitStrokes(segments: [[(12, 4), (12, 20)], [(7.5, 15), (12, 20), (16.5, 15)]])
        case .cross:
            UnitStrokes(segments: [[(6, 6), (18, 18)], [(18, 6), (6, 18)]])
        default:
            UnitStrokes(segments: [[(2, 14), (22, 11)], [(8, 13.1), (10, 8.4)], [(15, 12.05), (17.6, 16.6)], [(19.2, 11.4), (21, 8.2)]])
        }
    }
}

extension BrandIcon.Kind {
    /// Las piezas que se dibujan con trazos y no con la silueta generada.
    var isStroke: Bool {
        switch self {
        case .pass, .sprig, .forward, .down, .cross: true
        default: false
        }
    }
}

/// Trazos en un lienzo de 24 × 24 que se escalan al tamaño del ícono.
private struct UnitStrokes: Shape {
    let segments: [[(Double, Double)]]

    func path(in rect: CGRect) -> Path {
        let k = min(rect.width, rect.height) / 24
        return Path { path in
            for segment in segments {
                guard let first = segment.first else { continue }
                path.move(to: CGPoint(x: rect.minX + first.0 * k, y: rect.minY + first.1 * k))
                for point in segment.dropFirst() {
                    path.addLine(to: CGPoint(x: rect.minX + point.0 * k, y: rect.minY + point.1 * k))
                }
            }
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
        BrandIcon(.pass, system: "square.and.arrow.up")
        BrandIcon(.sprig, system: "ellipsis")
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
