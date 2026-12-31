import SwiftUI

// Las piezas de dibujo de la marca y los componentes que dibujan el mundo del cuervo (CrowWorld.swift).
// Las formas salen de design/system/identidad/generar.py, en NeuralArt.generated.swift. Los nombres con "Neural",
// "Synapse" o "Axon" vienen de la identidad neuronal anterior; hoy todos dibujan ramitas, horquillas y al cuervo.

// MARK: Datos

/// Rol de una capa de ilustración. El color sale de los tokens, así que funciona igual en los dos temas.
public enum NeuralRole: Sendable {
    case dormant, link, active, impulse, spark, trace

    public var color: Color {
        switch self {
        case .dormant: Palette.surfaceAlt
        case .link: Palette.border
        case .active: Palette.ink
        case .impulse: Palette.infoText
        case .spark: Palette.spark
        case .trace: Palette.borderStrong
        }
    }
}

/// Una capa: anillos de polígonos como pares x, y planos. Los anillos interiores son huecos (relleno par-impar).
public struct NeuralLayer: Sendable {
    public let role: NeuralRole
    let rings: [[Double]]

    init(_ role: NeuralRole, _ rings: [[Double]]) {
        self.role = role
        self.rings = rings
    }
}

/// Una ilustración en el espacio de su lienzo original.
public struct NeuralArt: Sendable {
    public let size: CGSize
    public let layers: [NeuralLayer]

    init(width: Double, height: Double, layers: [NeuralLayer]) {
        self.size = CGSize(width: width, height: height)
        self.layers = layers
    }
}

/// Encaja un lienzo en un rect sin deformarlo: `.fit` lo muestra entero, `.fill` lo recorta.
struct NeuralFrame {
    let scale: CGFloat
    let origin: CGPoint

    init(canvas: CGSize, in rect: CGRect, mode: ContentMode = .fit) {
        let sx = rect.width / canvas.width, sy = rect.height / canvas.height
        scale = mode == .fit ? min(sx, sy) : max(sx, sy)
        origin = CGPoint(x: rect.midX - canvas.width * scale / 2, y: rect.midY - canvas.height * scale / 2)
    }

    func point(_ x: Double, _ y: Double) -> CGPoint {
        CGPoint(x: origin.x + x * scale, y: origin.y + y * scale)
    }
}

/// Los anillos de una capa como `Shape`.
public struct NeuralShape: Shape {
    let rings: [[Double]]
    let canvas: CGSize
    var mode: ContentMode = .fit

    public func path(in rect: CGRect) -> Path {
        let frame = NeuralFrame(canvas: canvas, in: rect, mode: mode)
        var path = Path()
        for ring in rings where ring.count >= 6 {
            path.move(to: frame.point(ring[0], ring[1]))
            for i in stride(from: 2, to: ring.count - 1, by: 2) {
                path.addLine(to: frame.point(ring[i], ring[i + 1]))
            }
            path.closeSubpath()
        }
        return path
    }
}

/// Un círculo en coordenadas del lienzo (el núcleo del símbolo, el impulso).
struct NeuralDot: Shape {
    let center: CGPoint
    let radius: CGFloat
    let canvas: CGSize

    func path(in rect: CGRect) -> Path {
        let frame = NeuralFrame(canvas: canvas, in: rect)
        let c = frame.point(center.x, center.y), r = radius * frame.scale
        return Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2))
    }
}

struct NeuralLayers: View {
    let art: NeuralArt
    var mode: ContentMode = .fit

    var body: some View {
        ZStack {
            ForEach(art.layers.indices, id: \.self) { i in
                let layer = art.layers[i]
                NeuralShape(rings: layer.rings, canvas: art.size, mode: mode)
                    .fill(layer.role.color, style: FillStyle(eoFill: true))
            }
        }
    }
}

// MARK: Símbolo

/// El símbolo de marca: el cuervo de Nueva Caledonia, con el ojo calado (plan.md §3, decidido el 2026-12-30).
/// Para el splash, el wordmark y compartir. No es un ícono de interfaz.
public struct LumbreMark: View {
    let showsEye: Bool

    /// `showsEye` pinta el ojo en `spark`. Solo si no hay otro magenta protagonista cerca (con el wordmark, no).
    public init(showsEye: Bool = false) {
        self.showsEye = showsEye
    }

    /// El ojo del cuervo dibujado a `width` de ancho: centro (desde la esquina de arriba a la izquierda),
    /// radio y alto del símbolo. Para animar el punto rosa que sale de ahí (el splash).
    public static func eye(width: CGFloat) -> (center: CGPoint, radius: CGFloat, height: CGFloat) {
        let art = NeuralArt.markCrow
        let scale = width / art.size.width
        let c = NeuralAnchors.markCrowEye
        return (CGPoint(x: c.x * scale, y: c.y * scale), NeuralAnchors.markCrowEyeRadius * scale, art.size.height * scale)
    }

    public var body: some View {
        let art = NeuralArt.markCrow
        ZStack {
            NeuralLayers(art: art)
            if showsEye {
                NeuralDot(center: NeuralAnchors.markCrowEye, radius: NeuralAnchors.markCrowEyeRadius, canvas: art.size)
                    .fill(Palette.spark)
            }
        }
        .aspectRatio(art.size, contentMode: .fit)
        .accessibilityHidden(true)
    }
}

/// El nodo chico de las listas y del contador: el gancho listo es la cabeza del cuervo con el ojo rosa; lo demás, una
/// ramita (un hallazgo). `isDim` la deja apagada.
public struct MiniNeuron: View {
    let isLit: Bool
    let isDim: Bool

    public init(isLit: Bool = false, isDim: Bool = false) {
        self.isLit = isLit
        self.isDim = isDim
    }

    public var body: some View {
        if isLit && !isDim { CrowCounter(isAwake: true) } else { Twig(isDim: isDim) }
    }
}

/// Fila colgada de un axón: una línea vertical `border` une los nodos de una lista (Anteriores, la Red).
struct AxonRow<Node: View>: ViewModifier {
    let spacing: CGFloat
    let node: Node

    func body(content: Content) -> some View {
        // El nodo se centra en la primera línea del texto, aunque la fila tenga padding arriba.
        HStack(alignment: .firstTextBaseline, spacing: Space.s3) {
            node.frame(width: 28, height: 28)
                .alignmentGuide(.firstTextBaseline) { d in d[VerticalAlignment.center] + 6 }
            content.frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(alignment: .topLeading) {
            Rectangle()
                .fill(Palette.border)
                .frame(width: 2)
                .frame(maxHeight: .infinity)
                .padding(.leading, 13)
                .padding(.vertical, -spacing / 2)
                .accessibilityHidden(true)
        }
    }
}

extension View {
    /// Cuelga la fila de un axón con `node` como nodo. `spacing` es el espacio entre filas, para que la línea no se corte.
    public func axonRow<Node: View>(spacing: CGFloat = Space.s3, @ViewBuilder node: () -> Node) -> some View {
        modifier(AxonRow(spacing: spacing, node: node()))
    }
}

// MARK: Sinapsis

/// Las dos ramitas de un gancho, juntas en la horquilla. Va entre los dos hallazgos de una chispa.
/// `apart`: todavía no se tocaron; `reaching`: se acercan; `lit`: se talla el gancho y prende el rosa.
public struct Synapse: View {
    public enum Stage: Sendable { case apart, reaching, lit }

    let stage: Stage

    public init(_ stage: Stage = .lit) {
        self.stage = stage
    }

    public var body: some View {
        TwigCross(approach: stage == .apart ? 0.15 : 1, star: stage == .lit ? 1 : 0.1, starOpacity: stage == .lit ? 1 : 0)
    }
}

/// Un instante del reveal de la sinapsis (design/reveal/README.md, §2). Cada valor va de 0 a 1, salvo `star`,
/// que es la escala de la estrella (0,1 → 1, con el rebote del resorte). `.end` es la sinapsis encendida y quieta.
public struct SynapseProgress: Sendable, Equatable {
    /// Entrada de las neuronas desde los costados: x ∓22 u → 0 y opacidad.
    public var enter: Double
    /// Terminales: la máscara de cada neurona crece del 43 % al 100 % de su ancho, desde el soma hacia el centro.
    public var reach: Double
    /// Posición del impulso en su terminal: x 46 → 106 en la izquierda, 194 → 134 en la derecha.
    public var impulse: Double
    public var impulseOpacity: Double
    public var star: Double
    public var starOpacity: Double

    public init(enter: Double, reach: Double, impulse: Double, impulseOpacity: Double, star: Double, starOpacity: Double) {
        self.enter = enter
        self.reach = reach
        self.impulse = impulse
        self.impulseOpacity = impulseOpacity
        self.star = star
        self.starOpacity = starOpacity
    }

    public static let start = SynapseProgress(enter: 0, reach: 0, impulse: 0, impulseOpacity: 0, star: 0.1, starOpacity: 0)
    public static let end = SynapseProgress(enter: 1, reach: 1, impulse: 1, impulseOpacity: 0, star: 1, starOpacity: 1)
}

/// La horquilla en un instante del reveal: las ramitas entran con `enter`, se juntan con `reach` y en el nudo salta el rosa.
public struct SynapseReveal: View {
    let progress: SynapseProgress

    public init(_ progress: SynapseProgress) {
        self.progress = progress
    }

    public var body: some View {
        TwigCross(approach: progress.reach, enter: progress.enter, star: progress.star, starOpacity: progress.starOpacity)
    }
}

// MARK: Pulso

/// Indicador de carga propio para conceptualizar y encender: el cuervo picotea. Para cualquier otra carga, el
/// `ProgressView` del sistema.
public struct ImpulseLoader: View {
    public init() {}

    public var body: some View {
        PeckLoader()
    }
}

// MARK: Ilustraciones

/// Las escenas del cuervo de los estados vacíos. Siempre decorativas: el texto va aparte.
public struct NeuralIllustration: View {
    public enum Kind: Sendable {
        /// Colección vacía.
        case emptyVault
        /// Antes del gancho.
        case beforeSpark
        /// Sin conexión.
        case offline
        /// Proyectos vacío.
        case emptyCircuits
    }

    let kind: Kind

    public init(_ kind: Kind) {
        self.kind = kind
    }

    public var body: some View {
        switch kind {
        case .emptyVault: CrowScene(kind: .collection)
        case .beforeSpark: CrowScene(kind: .beforeSpark)
        case .offline: CrowScene(kind: .offline)
        case .emptyCircuits: CrowScene(kind: .projects)
        }
    }
}

/// El fondo de marca: la rama (splash, onboarding) o las ramitas caídas (encabezados).
/// Nunca detrás de listas ni texto corrido, y nunca animado.
public struct NeuralNetworkBackground: View {
    public enum Density: Sendable {
        /// Lienzo vertical, neuronas grandes: splash y onboarding.
        case tall
        /// Lienzo apaisado, neuronas chicas: encabezados.
        case quiet
    }

    let density: Density

    public init(_ density: Density = .tall) {
        self.density = density
    }

    public var body: some View {
        let art: NeuralArt = switch density {
        case .tall: .branchTall
        case .quiet: .twigsQuiet
        }
        NeuralLayers(art: art, mode: .fill)
            .clipped()
            .accessibilityHidden(true)
    }
}

/// Fondo de pantalla de marca: `bg` con las ramitas caídas arriba, que se desvanecen hacia el contenido.
struct NeuralScreenBackground: ViewModifier {
    var height: CGFloat

    func body(content: Content) -> some View {
        content.background {
            ZStack(alignment: .top) {
                Palette.bg
                NeuralNetworkBackground(.quiet)
                    .frame(height: height)
                    .mask(LinearGradient(stops: [.init(color: .black, location: 0), .init(color: .black, location: 0.45),
                                                 .init(color: .clear, location: 1)],
                                         startPoint: .top, endPoint: .bottom))
            }
            .ignoresSafeArea()
        }
    }
}

extension View {
    /// Fondo de las pantallas principales: las ramitas caídas en la franja de arriba.
    public func neuralBackground(height: CGFloat = 320) -> some View {
        modifier(NeuralScreenBackground(height: height))
    }
}

#Preview("Piezas de marca") {
    ScrollView {
        VStack(spacing: Space.s6) {
            LumbreMark(showsEye: true).frame(width: 140)
            LumbreMark().frame(width: 96)
            HStack(spacing: Space.s4) {
                Synapse(.apart)
                Synapse(.reaching)
                Synapse(.lit)
            }
            .frame(height: 30)
            ImpulseLoader()
            NeuralIllustration(.emptyVault)
            NeuralIllustration(.beforeSpark)
            NeuralIllustration(.offline)
            NeuralNetworkBackground(.quiet).frame(height: 140)
        }
        .padding()
    }
    .background(Palette.bg)
    .preferredColorScheme(.light)
}
