import SwiftUI

/// Un ícono del universo del cuervo en lugar de un símbolo del sistema (paso 95h). Toma el color del texto que lo
/// rodea, así sirve en filas, botones claros y botones negros.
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
        /// La ramita partida: algo salió mal (auditoría E7). Es el cuadro final de `SnappedTwig`, quieto.
        case snapped
    }

    let kind: Kind
    @ScaledMetric(relativeTo: .body) private var baseSize: CGFloat = 18
    private let scale: CGFloat
    private var size: CGFloat { baseSize * scale }

    /// `scale`: para los íconos que acompañan texto chico, como las flechas de las filas.
    public init(_ kind: Kind, scale: CGFloat = 1) {
        self.kind = kind
        self.scale = scale
    }

    public var body: some View {
        if kind == .snapped {
            snapped
        } else if kind.isStroke {
            Self.strokes(kind)
                .stroke(.foreground, style: StrokeStyle(lineWidth: size * 0.1, lineCap: .round, lineJoin: .round))
                .frame(width: size, height: size)
                .accessibilityHidden(true)
        } else {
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
        }
    }

    /// La ramita acostada, quebrada hacia arriba (Λ) y con las mitades un poco separadas, como queda `SnappedTwig`.
    private var snapped: some View {
        ZStack {
            snappedHalf(leading: true)
            snappedHalf(leading: false)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }

    private func snappedHalf(leading: Bool) -> some View {
        let art = NeuralArt.twig
        return NeuralShape(rings: art.layers[0].rings, canvas: art.size)
            .fill(.foreground)
            .aspectRatio(1, contentMode: .fit)
            .rotationEffect(.degrees(38))
            .mask {
                HStack(spacing: 0) {
                    if leading { Rectangle(); Color.clear } else { Color.clear; Rectangle() }
                }
            }
            .rotationEffect(.degrees(leading ? -18 : 18), anchor: leading ? .leading : .trailing)
            .offset(x: (leading ? -1 : 1) * size * 0.07)
    }

    private static func art(_ kind: Kind) -> NeuralArt {
        switch kind {
        case .hook: NeuralArt.forkTool
        case .twig, .pass, .sprig, .forward, .down, .cross, .snapped: NeuralArt.twig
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
        BrandIcon(.hook)
        BrandIcon(.twig)
        BrandIcon(.feather)
        BrandIcon(.crow)
        BrandIcon(.leaf)
        BrandIcon(.pass)
        BrandIcon(.sprig)
        BrandIcon(.snapped)
    }
    .padding()
    .background(Palette.bg)
}

/// Un `Label` sin el símbolo del sistema: queda solo el texto (paso 95h). Para los íconos que no tienen pieza del
/// cuervo que los reemplace (el tipo de fuente, el link).
public struct QuietIconLabelStyle: LabelStyle {
    public init() {}

    public func makeBody(configuration: Configuration) -> some View {
        QuietIconLabel(configuration: configuration)
    }

    private struct QuietIconLabel: View {
        let configuration: LabelStyleConfiguration

        var body: some View {
            configuration.title
        }
    }
}

extension LabelStyle where Self == QuietIconLabelStyle {
    public static var quietIcon: QuietIconLabelStyle { QuietIconLabelStyle() }
}

/// La marca de elegido (planes, notas a importar): un círculo negro con el gancho adentro o un aro vacío, en vez del
/// tilde del sistema.
public struct SelectionMark: View {
    let isSelected: Bool
    @ScaledMetric(relativeTo: .title2) private var size: CGFloat = 26

    public init(isSelected: Bool) {
        self.isSelected = isSelected
    }

    public var body: some View {
        ZStack {
            if isSelected {
                Circle().fill(Palette.ink)
                HookGlyph()
                    .frame(width: size * 0.62)
                    .rotationEffect(.degrees(-45))
                    .foregroundStyle(Palette.onAccent)
            } else {
                Circle().fill(Palette.border)
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}
