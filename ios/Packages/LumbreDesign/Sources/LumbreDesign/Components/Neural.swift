import SwiftUI

// Identidad neuronal (design/system/README.md, "Mundo neuronal"; guía visual en design/system/identidad.html).
// Las formas salen de design/system/identidad/generar.py, en NeuralArt.generated.swift.

extension EnvironmentValues {
    /// Activa la identidad neuronal en los componentes (sinapsis en vez de "×"). La app lo ata al flag `neural_identity`.
    @Entry public var neuralIdentity: Bool = true
}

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

/// Neurona chica: el estado del gancho (la chispa en el código) en el contador y el nodo de una neurona en las listas.
/// `isLit` le pone el núcleo `spark` (el rosa siempre va sobre la neurona negra); `isDim` la deja dormida.
public struct MiniNeuron: View {
    let isLit: Bool
    let isDim: Bool

    public init(isLit: Bool = false, isDim: Bool = false) {
        self.isLit = isLit
        self.isDim = isDim
    }

    @Environment(\.crowWorld) private var crowWorld

    public var body: some View {
        if crowWorld {
            // Mundo del cuervo: el gancho listo es la cabeza con el ojo rosa; lo demás, una ramita (un hallazgo).
            if isLit && !isDim { CrowCounter(isAwake: true) } else { Twig(isDim: isDim) }
        } else {
            neuron
        }
    }

    private var neuron: some View {
        let art = NeuralArt.markCompact
        return ZStack {
            NeuralShape(rings: art.layers[0].rings, canvas: art.size)
                .fill(isDim ? Palette.border : Palette.ink)
            if isLit && !isDim {
                NeuralDot(center: NeuralAnchors.markCompactNucleus, radius: 7, canvas: art.size)
                    .fill(Palette.spark)
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityHidden(true)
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

/// Dos terminales enfrentadas y, en el hueco, la chispa. Va entre las dos neuronas de una chispa.
/// `apart`: todavía no se tocaron; `reaching`: las terminales salen y viaja el impulso; `lit`: salta la chispa.
/// `full` dibuja las dos neuronas enteras (la chispa, el reveal, compartir); sin él, solo las terminales (conectores chicos).
public struct Synapse: View {
    public enum Stage: Sendable { case apart, reaching, lit }

    let stage: Stage
    let full: Bool
    let live: Bool
    @Environment(\.growthCones) private var growthCones
    @Environment(\.crowWorld) private var crowWorld

    /// `live`: con los conos de crecimiento, los filopodios tantean solos (para el estado previo de Hoy).
    public init(_ stage: Stage = .lit, full: Bool = false, live: Bool = false) {
        self.stage = stage
        self.full = full
        self.live = live
    }

    public var body: some View {
        if crowWorld {
            // El roce: dos ramitas que se cruzan. Mismo lienzo de 3:1 que la sinapsis.
            TwigCross(approach: stage == .apart ? 0.15 : 1, star: stage == .lit ? 1 : 0.1,
                      starOpacity: stage == .lit ? 1 : 0)
        } else if full && growthCones {
            GrowthConeSynapse(approach: stage == .apart ? 0.12 : 1, grip: stage == .lit ? 1 : 0,
                              starOpacity: stage == .lit ? 1 : 0, live: live)
        } else {
            terminals
        }
    }

    @ViewBuilder private var terminals: some View {
        let left = full ? NeuralArt.synapseFullLeft : NeuralArt.synapseLeft
        let right = full ? NeuralArt.synapseFullRight : NeuralArt.synapseRight
        let canvas = left.size
        let mid = canvas.width / 2
        // Dónde arranca el impulso y dónde llega, en coordenadas del lienzo.
        let (from, to): (Double, Double) = full ? (40, mid - 12) : (10, mid - 10)
        let starSize: Double = full ? 22 : 17
        GeometryReader { proxy in
            let frame = NeuralFrame(canvas: canvas, in: CGRect(origin: .zero, size: proxy.size))
            let apartShift = full && stage == .apart ? 10 * frame.scale : 0
            ZStack {
                NeuralShape(rings: left.layers[0].rings, canvas: canvas)
                    .fill(Palette.ink)
                    .scaleEffect(x: !full && stage == .apart ? 0.7 : 1, anchor: .leading)
                    .offset(x: -apartShift)
                NeuralShape(rings: right.layers[0].rings, canvas: canvas)
                    .fill(Palette.ink)
                    .scaleEffect(x: !full && stage == .apart ? 0.7 : 1, anchor: .trailing)
                    .offset(x: apartShift)
                ForEach(0..<2, id: \.self) { side in
                    let x = stage == .lit ? to : from
                    Circle()
                        .fill(Palette.infoText)
                        .frame(width: 5 * frame.scale, height: 5 * frame.scale)
                        .position(frame.point(side == 0 ? x : canvas.width - x, canvas.height / 2))
                        .opacity(stage == .reaching ? 1 : 0)
                }
                SparkStar()
                    .fill(Palette.spark)
                    .frame(width: starSize * frame.scale, height: starSize * frame.scale)
                    .position(frame.point(mid, canvas.height / 2))
                    .scaleEffect(stage == .lit ? 1 : 0.1)
                    .opacity(stage == .lit ? 1 : 0)
            }
        }
        .aspectRatio(canvas, contentMode: .fit)
        .accessibilityHidden(true)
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
    /// Con los conos de crecimiento: los filopodios de adelante se entrelazan después de tocarse.
    public var grip: Double

    public init(enter: Double, reach: Double, impulse: Double, impulseOpacity: Double, star: Double, starOpacity: Double, grip: Double = 0) {
        self.enter = enter
        self.reach = reach
        self.impulse = impulse
        self.impulseOpacity = impulseOpacity
        self.star = star
        self.starOpacity = starOpacity
        self.grip = grip
    }

    public static let start = SynapseProgress(enter: 0, reach: 0, impulse: 0, impulseOpacity: 0, star: 0.1, starOpacity: 0)
    public static let end = SynapseProgress(enter: 1, reach: 1, impulse: 1, impulseOpacity: 0, star: 1, starOpacity: 1, grip: 1)
}

/// La sinapsis completa en un instante del reveal: las neuronas entran, estiran sus terminales, cruza un impulso
/// por cada una y salta la chispa. Sin escala del conjunto: el rebote es solo de la estrella.
public struct SynapseReveal: View {
    let progress: SynapseProgress
    @Environment(\.growthCones) private var growthCones
    @Environment(\.crowWorld) private var crowWorld

    public init(_ progress: SynapseProgress) {
        self.progress = progress
    }

    public var body: some View {
        if crowWorld {
            // El roce: las ramitas entran con `enter`, se cruzan con `reach` y en el cruce salta la estrella.
            TwigCross(approach: progress.reach, enter: progress.enter, star: progress.star, starOpacity: progress.starOpacity)
        } else if growthCones {
            // Los conos avanzan con `reach`, se tocan cuando salta la estrella y se agarran con `grip`. Sin impulso.
            GrowthConeSynapse(approach: progress.reach, grip: progress.grip, enter: progress.enter,
                              star: progress.star, starOpacity: progress.starOpacity, live: true)
        } else {
            terminals
        }
    }

    @ViewBuilder private var terminals: some View {
        let left = NeuralArt.synapseFullLeft, right = NeuralArt.synapseFullRight
        let canvas = left.size
        let mid = canvas.width / 2
        let axonY = 37.6
        GeometryReader { proxy in
            let frame = NeuralFrame(canvas: canvas, in: CGRect(origin: .zero, size: proxy.size))
            let shift = 22 * (1 - progress.enter) * frame.scale
            let visible = 0.43 + 0.57 * progress.reach
            ZStack {
                terminal(left, visible: visible, fromLeading: true, frame: frame, size: proxy.size)
                    .offset(x: -shift)
                    .opacity(progress.enter)
                terminal(right, visible: visible, fromLeading: false, frame: frame, size: proxy.size)
                    .offset(x: shift)
                    .opacity(progress.enter)
                ForEach(0..<2, id: \.self) { side in
                    let x = 46 + 60 * progress.impulse
                    Circle()
                        .fill(Palette.infoText)
                        .overlay(Circle().strokeBorder(Palette.surface, lineWidth: 1.8 * frame.scale))
                        .frame(width: 8 * frame.scale, height: 8 * frame.scale)
                        .position(frame.point(side == 0 ? x : canvas.width - x, axonY))
                        .opacity(progress.impulseOpacity)
                }
                SparkStar()
                    .fill(Palette.spark)
                    .frame(width: 22 * frame.scale, height: 22 * frame.scale)
                    .scaleEffect(progress.star)
                    .position(frame.point(mid, canvas.height / 2))
                    .opacity(progress.starOpacity)
            }
        }
        .aspectRatio(canvas, contentMode: .fit)
        .accessibilityHidden(true)
    }

    /// La neurona recortada a la fracción `visible` de su ancho, empezando por el soma.
    private func terminal(_ art: NeuralArt, visible: Double, fromLeading: Bool, frame: NeuralFrame, size: CGSize) -> some View {
        let xs = art.layers[0].rings.flatMap { ring in stride(from: 0, to: ring.count, by: 2).map { ring[$0] } }
        let minX = xs.min() ?? 0, maxX = xs.max() ?? art.size.width
        let width = (maxX - minX) * visible * frame.scale
        let originX = fromLeading ? frame.point(minX, 0).x : frame.point(maxX, 0).x - width
        return NeuralShape(rings: art.layers[0].rings, canvas: art.size)
            .fill(Palette.ink)
            .mask(alignment: .topLeading) {
                Rectangle()
                    .frame(width: max(width, 0), height: size.height)
                    .offset(x: originX)
            }
    }
}

// MARK: Pulso

/// Indicador de carga propio para conceptualizar y encender: un impulso recorre un axón en 1,2 s.
/// Para cualquier otra carga, el `ProgressView` del sistema. Con Reducir movimiento, el impulso queda quieto.
public struct ImpulseLoader: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @Environment(\.crowWorld) private var crowWorld

    public init() {}

    public var body: some View {
        if crowWorld { PeckLoader() } else { impulse }
    }

    private var impulse: some View {
        let art = NeuralArt.axon
        return TimelineView(.animation(paused: reduceMotion)) { context in
            let t = reduceMotion ? 0.5 : context.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 1.2) / 1.2
            let eased = t < 0.5 ? 2 * t * t : 1 - pow(-2 * t + 2, 2) / 2
            ZStack {
                NeuralLayers(art: art)
                NeuralDot(center: Self.point(at: eased), radius: 3.4, canvas: art.size)
                    .fill(Palette.infoText)
            }
        }
        .aspectRatio(art.size, contentMode: .fit)
        .frame(maxWidth: 120)
        .accessibilityHidden(true)
    }

    /// Punto a la fracción `t` del largo del axón.
    static func point(at t: Double) -> CGPoint {
        let path = NeuralAnchors.axonPath
        let lengths = zip(path, path.dropFirst()).map { hypot($1.x - $0.x, $1.y - $0.y) }
        var remaining = t * lengths.reduce(0, +)
        for (i, length) in lengths.enumerated() {
            if remaining <= length || i == lengths.count - 1 {
                let f = length > 0 ? min(remaining / length, 1) : 0
                return CGPoint(x: path[i].x + (path[i + 1].x - path[i].x) * f, y: path[i].y + (path[i + 1].y - path[i].y) * f)
            }
            remaining -= length
        }
        return path[0]
    }
}

// MARK: Ilustraciones

/// Ilustraciones de estados vacíos y fondos de red. Siempre decorativas: el texto va aparte.
public struct NeuralIllustration: View {
    public enum Kind: Sendable {
        /// Bóveda vacía: una neurona sola.
        case emptyVault
        /// Antes de la chispa: dos neuronas que se buscan.
        case beforeSpark
        /// Sin conexión: un axón cortado.
        case offline
        /// Sin circuitos: tres neuronas con una conexión todavía abierta.
        case emptyCircuits
    }

    let kind: Kind

    public init(_ kind: Kind) {
        self.kind = kind
    }

    @Environment(\.crowWorld) private var crowWorld

    public var body: some View {
        if crowWorld {
            switch kind {
            case .emptyVault: CrowScene(kind: .collection)
            case .beforeSpark: CrowScene(kind: .beforeSpark)
            case .offline: CrowScene(kind: .offline)
            case .emptyCircuits: CrowScene(kind: .projects)
            }
        } else {
            network
        }
    }

    private var network: some View {
        let art: NeuralArt = switch kind {
        case .emptyVault: .emptyVault
        case .beforeSpark: .beforeSpark
        case .offline: .offline
        case .emptyCircuits: .emptyCircuits
        }
        return NeuralLayers(art: art)
            .aspectRatio(art.size, contentMode: .fit)
            .frame(maxWidth: 220)
            .accessibilityHidden(true)
    }
}

/// La red de fondo: neuronas dormidas unidas a sus vecinas. Para splash, onboarding y encabezados;
/// nunca detrás de listas ni texto corrido, y nunca animada.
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

    @Environment(\.crowWorld) private var crowWorld

    public var body: some View {
        // Mundo del cuervo: la rama (splash, onboarding) o las ramitas caídas (encabezados).
        let art: NeuralArt = switch (crowWorld, density) {
        case (true, .tall): .branchTall
        case (true, .quiet): .twigsQuiet
        case (false, .tall): .networkTall
        case (false, .quiet): .networkQuiet
        }
        NeuralLayers(art: art, mode: .fill)
            .clipped()
            .accessibilityHidden(true)
    }
}

/// Fondo de pantalla de marca: `bg` con la red dormida arriba, que se desvanece hacia el contenido.
/// Con la identidad neuronal apagada queda solo `bg`.
struct NeuralScreenBackground: ViewModifier {
    var height: CGFloat
    @Environment(\.neuralIdentity) private var neuralIdentity

    func body(content: Content) -> some View {
        content.background {
            ZStack(alignment: .top) {
                Palette.bg
                if neuralIdentity {
                    NeuralNetworkBackground(.quiet)
                        .frame(height: height)
                        .mask(LinearGradient(stops: [.init(color: .black, location: 0), .init(color: .black, location: 0.45),
                                                     .init(color: .clear, location: 1)],
                                             startPoint: .top, endPoint: .bottom))
                }
            }
            .ignoresSafeArea()
        }
    }
}

extension View {
    /// Fondo de las pantallas principales: la noche con la red de neuronas dormidas en la franja de arriba.
    public func neuralBackground(height: CGFloat = 320) -> some View {
        modifier(NeuralScreenBackground(height: height))
    }
}

#Preview("Identidad neuronal") {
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
