import SwiftUI

// El movimiento del cuervo (plan.md §3, "Logo Pro y movimiento"; paso 95e). El catálogo aprobado está en
// design/exploraciones/movimiento/index.html y las formas salen de design/system/identidad/generar.py.
// Reglas: un gesto a la vez, un solo rosa por pantalla (siempre sobre negro) y nada se mueve con Reducir
// movimiento: cada pieza aparece directo en su estado final. Del cuervo real solo contamos lo que tiene fuente.

extension EnvironmentValues {
    /// Las animaciones del catálogo de movimiento. La app lo ata al flag `crow_motion`.
    @Entry public var crowMotion: Bool = true
}

// MARK: Curvas

/// Una pista de cuadros clave `(segundo, valor)` con suavizado entre cada par. Fuera del rango queda en los extremos.
struct MotionTrack {
    let keys: [(Double, Double)]

    init(_ keys: [(Double, Double)]) {
        self.keys = keys
    }

    func callAsFunction(_ t: Double) -> Double {
        guard let first = keys.first, let last = keys.last else { return 0 }
        if t <= first.0 { return first.1 }
        if t >= last.0 { return last.1 }
        for (a, b) in zip(keys, keys.dropFirst()) where t <= b.0 {
            let u = (t - a.0) / max(b.0 - a.0, 0.0001)
            let e = u * u * (3 - 2 * u)
            return a.1 + (b.1 - a.1) * e
        }
        return last.1
    }
}

/// Corre un reloj desde que aparece la vista hasta `duration` y después lo congela en el final.
/// Con Reducir movimiento, arranca directo en el final.
struct MotionClock<Content: View>: View {
    let duration: Double
    let delay: Double
    @ViewBuilder let content: (Double) -> Content
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var start: Date?
    @State private var finished = false

    var body: some View {
        if reduceMotion || finished {
            content(duration)
        } else {
            TimelineView(.animation) { context in
                let t = start.map { context.date.timeIntervalSince($0) - delay } ?? 0
                content(min(max(t, 0), duration))
            }
            .task {
                start = .now
                try? await Task.sleep(for: .seconds(duration + delay + 0.05))
                finished = true
            }
        }
    }
}

// MARK: El cuervo con el ala

/// El cuervo con el ala como pieza aparte. `wing` va de 0 (plegada sobre el lomo) a 1 (abierta, el logo Pro);
/// `flap` achica el ala en el aleteo (1 arriba, 0,22 abajo). Con el ala abierta, la diagonal larga del lomo,
/// que es el ala plegada, desaparece y queda la cola corta.
struct WingedCrow: View {
    var wing: Double
    var flap: Double = 1
    var head: Double = 0
    var eyeOpen: Double = 1
    var showsEye = true

    var body: some View {
        let canvas = NeuralArt.crowBody.size
        let unit = { (p: CGPoint) in UnitPoint(x: p.x / canvas.width, y: p.y / canvas.height) }
        let shoulder = unit(NeuralAnchors.crowShoulder)
        let neck = unit(NeuralAnchors.crowNeck)
        let eye = unit(NeuralAnchors.crowEye)
        let w = min(max(wing, 0), 1.1)
        let size = 0.35 + 0.65 * w
        ZStack {
            NeuralShape(rings: NeuralArt.crowWing.layers[0].rings, canvas: canvas)
                .fill(Palette.ink)
                .scaleEffect(x: size, y: size * flap, anchor: shoulder)
                .rotationEffect(.degrees(58 * (1 - min(w, 1))), anchor: shoulder)
                .opacity(w < 0.04 ? 0 : 1)
            NeuralShape(rings: NeuralArt.crowBodyOpen.layers[0].rings, canvas: canvas)
                .fill(Palette.ink)
            NeuralShape(rings: NeuralArt.crowFolded.layers[0].rings, canvas: canvas)
                .fill(Palette.ink)
                .opacity(w < 0.15 ? 1 - w / 0.15 : 0)
            ZStack {
                NeuralShape(rings: NeuralArt.crowHead.layers[0].rings, canvas: canvas)
                    .fill(Palette.ink, style: FillStyle(eoFill: true))
                if showsEye {
                    NeuralDot(center: NeuralAnchors.crowEye, radius: NeuralAnchors.crowEyeRadius, canvas: canvas)
                        .fill(Palette.spark)
                        .scaleEffect(x: 1, y: max(eyeOpen, 0.12), anchor: eye)
                }
            }
            .rotationEffect(.degrees(head), anchor: neck)
        }
        .aspectRatio(canvas, contentMode: .fit)
        .accessibilityHidden(true)
    }

    /// El centro del ojo y su radio en una vista de `width` de ancho (para el punto del splash).
    static func eye(width: CGFloat) -> (center: CGPoint, radius: CGFloat, height: CGFloat) {
        let canvas = NeuralArt.crowBody.size
        let s = width / canvas.width
        return (CGPoint(x: NeuralAnchors.crowEye.x * s, y: NeuralAnchors.crowEye.y * s), NeuralAnchors.crowEyeRadius * s,
                canvas.height * s)
    }
}

// MARK: Logo Pro

/// El logo Pro: el cuervo estirando el ala (un gesto nuestro, no un dato del cuervo; el ojo sigue siendo el único
/// rosa). Fijo en el Perfil y en "ya sos Pro". Con `animated`, al aparecer el ala se despliega desde el lomo, con
/// el háptico de éxito, se suelta una pluma que cae hamacándose y el cuervo parpadea: el momento de la compra.
public struct CrowProMark: View {
    let animated: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var opened = false

    public init(animated: Bool = false) {
        self.animated = animated
    }

    static let duration = 2.3
    static let wing = MotionTrack([(0, 0), (0.1, 0.06), (0.42, 1.05), (0.55, 0.98), (0.65, 1)])
    static let eye = MotionTrack([(0, 1), (1.85, 1), (1.93, 0.12), (2.05, 1)])
    // La pluma se suelta del ala y cae hamacándose hacia adelante, lejos de la cola, para que no se lea como cola.
    static let featherY = MotionTrack([(0.6, 4), (1.0, 34), (1.35, 62), (1.7, 90), (1.95, 104)])
    static let featherX = MotionTrack([(0.6, 108), (1.0, 88), (1.35, 66), (1.7, 40), (1.95, 26)])
    static let featherTurn = MotionTrack([(0.6, 20), (1.0, -14), (1.35, 30), (1.7, -10), (1.95, 0)])

    public var body: some View {
        if animated {
            MotionClock(duration: Self.duration, delay: 0.15) { t in
                ZStack(alignment: .topLeading) {
                    WingedCrow(wing: Self.wing(t), eyeOpen: Self.eye(t))
                    if t > 0.6 && !reduceMotion {
                        GeometryReader { proxy in
                            let s = proxy.size.width / NeuralArt.crowBody.size.width
                            Feather()
                                .frame(width: 30 * s)
                                .rotationEffect(.degrees(Self.featherTurn(t)))
                                .position(x: Self.featherX(t) * s, y: Self.featherY(t) * s)
                        }
                    }
                }
                .aspectRatio(NeuralArt.crowBody.size, contentMode: .fit)
            }
            .sensoryFeedback(.success, trigger: opened)
            .task {
                guard !reduceMotion else { return }
                try? await Task.sleep(for: .milliseconds(560))
                opened = true
            }
        } else {
            WingedCrow(wing: 1)
        }
    }
}

/// El logo Pro que llega volando (panel de Lumbre Pro): entra desde fuera de la pantalla por la derecha, aletea, frena
/// con el ala y se posa dejándola abierta, como el logo Pro. Posado, sigue aleteando lento para llamar la atención.
/// Con Reducir movimiento, ya posado y quieto.
public struct CrowProArrival: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var start = Date.now

    public init() {}

    /// Espera a que suba el panel para empezar el vuelo.
    static let delay = 0.35
    /// Un aleteo lento cada 2 s, una vez posado.
    static let beat = 2.0

    public var body: some View {
        TimelineView(.animation(paused: reduceMotion)) { context in
            let t = reduceMotion ? 99 : context.date.timeIntervalSince(start) - Self.delay
            if t < CrowFlight.flightDuration + 0.1 {
                // El vuelo del splash recorre poco más de un ancho del cuervo; este tramo extra lo trae desde el borde.
                let lead = pow(1 - min(max(t, 0) / 0.75, 1), 2)
                CrowFlight(t: max(t, 0), pro: true)
                    .offset(x: 300 * lead)
            } else {
                // Recoge el ala un poco y la vuelve a estirar, despacio.
                let idle = t - CrowFlight.flightDuration - 0.1
                let s = reduceMotion ? 0 : (1 - cos(idle * 2 * .pi / Self.beat)) / 2
                WingedCrow(wing: 1 - 0.2 * s, flap: 1 - 0.3 * s)
                    .aspectRatio(NeuralArt.crowBody.size, contentMode: .fit)
            }
        }
        .onAppear { start = .now }
        .accessibilityHidden(true)
    }
}

// MARK: El vuelo del splash

/// El cuervo llega volando desde la derecha, aletea, abre el ala para frenar y la pliega al posarse.
/// Alas anchas, de ave de bosque (Kenward et al. 2004). `t` en segundos; termina posado en `flightDuration`.
/// `showsEye` apaga el ojo cuando el punto rosa sale de ahí. Con `pro`, al posarse no pliega el ala: la deja
/// abierta y queda como el logo Pro.
public struct CrowFlight: View {
    let t: Double
    let showsEye: Bool
    let pro: Bool

    public init(t: Double, showsEye: Bool = true, pro: Bool = false) {
        self.t = t
        self.showsEye = showsEye
        self.pro = pro
    }

    public static let flightDuration = 1.2

    /// El ojo del cuervo posado, en una vista de `width` de ancho: centro desde la esquina de arriba a la izquierda,
    /// radio y alto. Para el punto rosa que sale de ahí en el splash.
    public static func eye(width: CGFloat) -> (center: CGPoint, radius: CGFloat, height: CGFloat) {
        WingedCrow.eye(width: width)
    }
    static let x = MotionTrack([(0, 1.7), (0.35, 1.1), (0.7, 0.52), (0.95, 0.12), (1.1, 0)])
    static let y = MotionTrack([(0, -0.18), (0.35, -0.22), (0.7, -0.16), (0.95, -0.06), (1.1, 0)])
    static let turn = MotionTrack([(0, -8), (0.7, -6), (0.95, 5), (1.1, 3), (1.2, 0)])
    static let flap = MotionTrack([(0, 1), (0.1, 0.22), (0.2, 1), (0.3, 0.22), (0.4, 1), (0.5, 0.22), (0.6, 1)])
    static let wing = MotionTrack([(0, 1), (0.85, 1.03), (1.0, 0.6), (1.15, 0)])
    /// Pro: frena con el ala, la recoge apenas al apoyarse y la vuelve a estirar.
    static let wingPro = MotionTrack([(0, 1), (0.85, 1.03), (1.0, 0.8), (1.2, 1)])
    static let squash = MotionTrack([(1.08, 1), (1.13, 0.95), (1.2, 1)])

    public var body: some View {
        GeometryReader { proxy in
            WingedCrow(wing: pro ? Self.wingPro(t) : Self.wing(t), flap: Self.flap(t), showsEye: showsEye)
                .scaleEffect(x: 1, y: Self.squash(t), anchor: .bottom)
                .rotationEffect(.degrees(Self.turn(t)))
                .offset(x: Self.x(t) * proxy.size.width, y: Self.y(t) * proxy.size.height * 2.4)
        }
        .aspectRatio(NeuralArt.crowBody.size, contentMode: .fit)
        .accessibilityHidden(true)
    }
}

/// Hoy antes de hacer gancho (paso 95o): el cuervo llega volando de derecha a izquierda a una rama viva, se posa,
/// mira la horquilla con un ojo y se inclina con el pico en el nudo, a punto de cortarla. Así elige el cuervo real la
/// horquilla de la que talla el gancho (Hunt y Gray 2004; Klump et al. 2015). Termina quieto en esa pose, que es la
/// que se ve con Reducir movimiento. El único rosa es su ojo.
public struct CrowArrivesAtFork: View {
    public init() {}

    static let canvas = CGSize(width: 240, height: 110)
    /// La esquina del cuervo posado y su ancho, en el lienzo.
    static let crowOrigin = CGPoint(x: 96, y: 13)
    static let crowWidth: CGFloat = 80
    /// Las patas, en la vista del cuervo: el pivote al inclinarse.
    static let feet = UnitPoint(x: 0.4625, y: 0.924)
    public static let duration = 3.0
    /// Mira la horquilla con un ojo (Martinho et al. 2014), vuelve, y se inclina hasta el nudo con un picotazo chico.
    static let look = MotionTrack([(1.45, 0), (1.7, -12), (2.0, -12), (2.2, 0)])
    static let lean = MotionTrack([(2.25, 0), (2.7, -26)])
    static let peck = MotionTrack([(2.7, 0), (2.8, -8), (2.92, 0)])

    public var body: some View {
        MotionClock(duration: Self.duration, delay: 0.15) { t in
            GeometryReader { proxy in
                let frame = NeuralFrame(canvas: Self.canvas, in: CGRect(origin: .zero, size: proxy.size))
                let w = Self.crowWidth * frame.scale
                let h = w * 112 / 120
                let origin = frame.point(Self.crowOrigin.x, Self.crowOrigin.y)
                let flight = min(t, CrowFlight.flightDuration)
                ZStack(alignment: .topLeading) {
                    NeuralShape(rings: NeuralArt.forkBush.layers[0].rings, canvas: Self.canvas)
                        .fill(Palette.ink)
                    WingedCrow(wing: CrowFlight.wing(flight), flap: CrowFlight.flap(flight), head: Self.look(t) + Self.peck(t))
                        .frame(width: w, height: h)
                        .scaleEffect(x: 1, y: CrowFlight.squash(flight), anchor: .bottom)
                        .rotationEffect(.degrees(CrowFlight.turn(flight)))
                        .rotationEffect(.degrees(Self.lean(t)), anchor: Self.feet)
                        .offset(x: origin.x + CrowFlight.x(flight) * w, y: origin.y + CrowFlight.y(flight) * h * 2.4)
                }
            }
        }
        .aspectRatio(Self.canvas, contentMode: .fit)
        .accessibilityHidden(true)
    }
}

/// La rama de araucaria donde se posa el cuervo: paisaje de Nueva Caledonia, no un dato del cuervo.
/// El cuervo se apoya a la mitad del alto.
public struct AraucariaBranch: View {
    public init() {}

    public var body: some View {
        let art = NeuralArt.araucariaBranch
        NeuralShape(rings: art.layers[0].rings, canvas: art.size)
            .fill(Palette.border)
            .aspectRatio(art.size, contentMode: .fit)
            .accessibilityHidden(true)
    }
}

// MARK: La pluma

/// La pluma: el segundo elemento del mundo, junto a la ramita. Aparece donde hay algo liviano (escribir, esperar una
/// actualización, el ala de Pro). Nunca es rosa.
public struct Feather: View {
    let color: Color

    public init(color: Color = Palette.ink) {
        self.color = color
    }

    public var body: some View {
        let art = NeuralArt.feather
        NeuralShape(rings: art.layers[0].rings, canvas: art.size)
            .fill(color)
            .aspectRatio(art.size, contentMode: .fit)
            .accessibilityHidden(true)
    }
}

/// Escribir con tus palabras: al aparecer, la pluma traza una línea una vez y queda al final, como ícono del campo.
public struct QuillLine: View {
    public init() {}

    static let duration = 0.6

    public var body: some View {
        MotionClock(duration: Self.duration, delay: 0.2) { t in
            let p = t / Self.duration
            let eased = 1 - pow(1 - p, 3)
            GeometryReader { proxy in
                let w = proxy.size.width, h = proxy.size.height
                let line = Self.wave(width: w - h * 0.9, height: h)
                let tip = Self.point(on: w - h * 0.9, height: h, at: eased)
                ZStack(alignment: .topLeading) {
                    line.trim(from: 0, to: eased)
                        .stroke(Palette.ink, style: StrokeStyle(lineWidth: 1.6, lineCap: .round))
                    // La punta del cañón apoya en la línea; la pluma sube hacia la derecha.
                    Feather()
                        .frame(width: h * 1.5)
                        .rotationEffect(.degrees(-35), anchor: UnitPoint(x: 1 / 60, y: 10.6 / 20))
                        .offset(x: tip.x - h * 1.5 / 60, y: tip.y - h * 1.5 / 3 * 10.6 / 20)
                }
            }
        }
        .accessibilityHidden(true)
    }

    static func wave(width: CGFloat, height: CGFloat) -> Path {
        var path = Path()
        let y = height * 0.78
        path.move(to: CGPoint(x: 0, y: y))
        path.addCurve(to: CGPoint(x: width * 0.5, y: y - 1), control1: CGPoint(x: width * 0.18, y: y - 4),
                      control2: CGPoint(x: width * 0.32, y: y + 3))
        path.addCurve(to: CGPoint(x: width, y: y - 2), control1: CGPoint(x: width * 0.68, y: y - 4),
                      control2: CGPoint(x: width * 0.84, y: y + 1))
        return path
    }

    static func point(on width: CGFloat, height: CGFloat, at p: Double) -> CGPoint {
        let y = height * 0.78
        return CGPoint(x: width * p, y: y - 1.5 * sin(.pi * 2 * p))
    }
}

/// Esperando una actualización: una pluma que cae hamacándose, en lugar del indicador del sistema.
public struct FeatherSway: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init() {}

    public var body: some View {
        TimelineView(.animation(paused: reduceMotion)) { context in
            let t = reduceMotion ? 0.5 : context.date.timeIntervalSinceReferenceDate
            let s = sin(t * .pi / 0.8)
            Feather()
                .frame(width: 34)
                .rotationEffect(.degrees(16 * s))
                .offset(x: 14 * s, y: 5 * s * s)
        }
        .frame(width: 70, height: 30)
        .accessibilityElement()
        .accessibilityLabel(Text("Actualizando"))
    }
}

/// Plumas de cuervo que caen despacio, meciéndose de un lado a otro como caen las plumas de verdad: se inclinan hacia
/// donde van y frenan en cada vuelta. Para la bienvenida, en lugar de la tarjeta de ejemplo. Las más chicas y claras
/// quedan atrás, para dar profundidad. Con Reducir movimiento, quietas en el aire.
public struct FallingFeathers: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init() {}

    /// x en fracción del ancho, ancho de la pluma, segundos que tarda en cruzar, fase, amplitud del vaivén y tono.
    private struct Plume {
        let x: Double, width: Double, fall: Double, phase: Double, sway: Double, depth: Double
    }

    // Todas tardan lo mismo en cruzar (así nunca se amontonan) y salen escalonadas: a la misma altura no hay dos.
    private static let plumes: [Plume] = [
        Plume(x: 0.22, width: 64, fall: 11, phase: 0.000, sway: 40, depth: 1),
        Plume(x: 0.70, width: 34, fall: 11, phase: 0.125, sway: 22, depth: 0.45),
        Plume(x: 0.44, width: 52, fall: 11, phase: 0.250, sway: 32, depth: 0.85),
        Plume(x: 0.86, width: 28, fall: 11, phase: 0.375, sway: 18, depth: 0.35),
        Plume(x: 0.12, width: 40, fall: 11, phase: 0.500, sway: 26, depth: 0.6),
        Plume(x: 0.62, width: 60, fall: 11, phase: 0.625, sway: 38, depth: 1),
        Plume(x: 0.34, width: 26, fall: 11, phase: 0.750, sway: 16, depth: 0.3),
        Plume(x: 0.80, width: 46, fall: 11, phase: 0.875, sway: 30, depth: 0.7),
    ]

    public var body: some View {
        TimelineView(.animation(paused: reduceMotion)) { context in
            let t = reduceMotion ? 2.0 : context.date.timeIntervalSinceReferenceDate
            GeometryReader { proxy in
                let size = proxy.size
                ForEach(Self.plumes.indices, id: \.self) { i in
                    let p = Self.plumes[i]
                    let travel = size.height + 120
                    let progress = (t / p.fall + p.phase).truncatingRemainder(dividingBy: 1)
                    // Una vuelta de vaivén cada ~2,6 s; la pluma se inclina hacia donde va (la derivada del vaivén).
                    let angle = t * 2 * .pi / (2.2 + p.fall / 10) + p.phase * 6
                    let swing = sin(angle)
                    let lean = cos(angle)
                    Feather(color: Palette.ink.opacity(0.25 + 0.75 * p.depth))
                        .frame(width: p.width)
                        .rotationEffect(.degrees(-50 + 24 * lean))
                        .position(x: p.x * size.width + p.sway * swing,
                                  y: -60 + progress * travel - 8 * abs(lean))
                }
            }
        }
        .mask(LinearGradient(stops: [.init(color: .clear, location: 0), .init(color: .black, location: 0.15),
                                     .init(color: .black, location: 0.85), .init(color: .clear, location: 1)],
                             startPoint: .top, endPoint: .bottom))
        .accessibilityHidden(true)
    }
}

// MARK: Herramientas

/// Guardar el gancho: el cuervo baja y queda parado sobre el gancho, como guarda la herramienta bajo la pata
/// entre un uso y otro (Klump et al. 2015).
public struct CrowKeepsHook: View {
    @State private var landed = false

    public init() {}

    static let land = MotionTrack([(0, -0.5), (0.3, 0), (0.36, 0.03), (0.45, 0)])

    public var body: some View {
        MotionClock(duration: 0.45, delay: 0.1) { t in
            GeometryReader { proxy in
                let w = proxy.size.width
                ZStack(alignment: .bottom) {
                    NeuralShape(rings: NeuralArt.forkTool.layers[0].rings, canvas: NeuralArt.forkTool.size)
                        .fill(Palette.ink)
                        .frame(width: w, height: w / 3)
                        .offset(y: w * 0.05)
                    // Con el ojo rosa: el gancho es todo tinta, así que el rosa de la escena es el ojo del cuervo.
                    Crow()
                        .frame(width: w * 0.5)
                        .offset(x: w * 0.12, y: Self.land(t) * w * 0.5 - w * 0.07)
                        .opacity(t < 0.02 ? 0 : 1)
                }
                .frame(width: w, height: proxy.size.height, alignment: .bottom)
            }
        }
        .aspectRatio(1.4, contentMode: .fit)
        .sensoryFeedback(.impact(weight: .light), trigger: landed)
        .task {
            try? await Task.sleep(for: .milliseconds(400))
            landed = true
        }
        .accessibilityHidden(true)
    }
}

/// ¡Picó!: el gancho tiembla en el hueco del tronco y sale con un tirón. Pasa cuando contestás "Sí, hice algo":
/// la larva muerde la punta y el cuervo la saca colgada (Bluff et al. 2010). No dibujamos la larva.
public struct HookPull: View {
    @State private var tugged = false

    public init() {}

    static let duration = 0.75
    // Arranca con el mango asomando del tronco, tiembla y sale de un tirón; termina entero adentro del cuadro.
    static let x = MotionTrack([(0, 0), (0.08, 0.025), (0.13, -0.018), (0.18, 0.02), (0.42, -0.31), (0.52, -0.27), (0.6, -0.28)])

    public var body: some View {
        MotionClock(duration: Self.duration, delay: 0.15) { t in
            GeometryReader { proxy in
                let w = proxy.size.width, h = proxy.size.height
                let hole = CGPoint(x: w * 0.8, y: h * 0.55)
                ZStack(alignment: .topLeading) {
                    // El gancho arranca adentro del tronco: el tronco tapa el nudo y la curva.
                    NeuralShape(rings: NeuralArt.forkTool.layers[0].rings, canvas: NeuralArt.forkTool.size)
                        .fill(Palette.ink)
                        .frame(width: w * 0.66, height: w * 0.22)
                        .position(x: hole.x - w * 0.66 * (185 - 120) / 240, y: hole.y - w * 0.22 * (32 - 40) / 80)
                        .offset(x: Self.x(t) * w)
                    RoundedRectangle(cornerRadius: h * 0.12)
                        .fill(Palette.borderStrong)
                        .frame(width: w * 0.28, height: h)
                        .offset(x: w * 0.72)
                    Ellipse()
                        .fill(Palette.ink.opacity(0.85))
                        .frame(width: h * 0.16, height: h * 0.3)
                        .position(x: w * 0.74, y: hole.y)
                }
            }
        }
        .aspectRatio(2.4, contentMode: .fit)
        .sensoryFeedback(.impact(weight: .light), trigger: tugged)
        .task {
            try? await Task.sleep(for: .milliseconds(450))
            tugged = true
        }
        .accessibilityHidden(true)
    }
}

/// Crear un proyecto: la herramienta escalonada se corta escalón por escalón, de la base a la punta, como el cuervo
/// la corta del borde de la hoja con cortes sucesivos (Hunt y Gray 2004). Un háptico de selección por escalón.
public struct SteppedToolCut: View {
    @State private var steps = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init() {}

    public var body: some View {
        let parts = [NeuralArt.steppedStep0, NeuralArt.steppedStep1, NeuralArt.steppedStep2]
        ZStack {
            ForEach(parts.indices, id: \.self) { i in
                NeuralShape(rings: parts[i].layers[0].rings, canvas: parts[i].size)
                    .fill(Palette.ink)
                    .opacity(steps > i ? 1 : 0)
                    .offset(y: steps > i ? 0 : 3)
            }
        }
        .aspectRatio(NeuralArt.steppedStep0.size, contentMode: .fit)
        .sensoryFeedback(.selection, trigger: steps)
        .task {
            if reduceMotion { steps = parts.count; return }
            for i in 1...parts.count {
                try? await Task.sleep(for: .milliseconds(i == 1 ? 150 : 120))
                withAnimation(.easeOut(duration: 0.12)) { steps = i }
            }
        }
        .accessibilityHidden(true)
    }
}

/// Guardar un gancho en un proyecto: el gancho entra en un hueco del tronco, donde el cuervo también guarda la
/// herramienta (Klump et al. 2015).
public struct HookStash: View {
    @State private var stashed = false

    public init() {}

    static let x = MotionTrack([(0, -0.55), (0.3, 0.04), (0.4, 0.06)])
    static let fade = MotionTrack([(0, 0), (0.08, 1)])

    public var body: some View {
        MotionClock(duration: 0.45, delay: 0.1) { t in
            GeometryReader { proxy in
                let w = proxy.size.width, h = proxy.size.height
                let hole = CGPoint(x: w * 0.76, y: h * 0.55)
                ZStack(alignment: .topLeading) {
                    // El gancho entra al hueco y queda el mango asomando: el tronco tapa la punta.
                    NeuralShape(rings: NeuralArt.forkTool.layers[0].rings, canvas: NeuralArt.forkTool.size)
                        .fill(Palette.ink)
                        .frame(width: w * 0.66, height: w * 0.22)
                        .position(x: hole.x - w * 0.66 * (185 - 120) / 240, y: hole.y - w * 0.22 * (32 - 40) / 80)
                        .offset(x: Self.x(t) * w)
                        .opacity(Self.fade(t))
                    RoundedRectangle(cornerRadius: h * 0.12)
                        .fill(Palette.borderStrong)
                        .frame(width: w * 0.36, height: h)
                        .offset(x: w * 0.64)
                    Ellipse()
                        .fill(Palette.ink.opacity(0.85))
                        .frame(width: h * 0.16, height: h * 0.3)
                        .position(x: w * 0.66, y: hole.y)
                }
            }
        }
        .aspectRatio(2.4, contentMode: .fit)
        .sensoryFeedback(.impact(weight: .light), trigger: stashed)
        .task {
            try? await Task.sleep(for: .milliseconds(450))
            stashed = true
        }
        .accessibilityHidden(true)
    }
}

// MARK: Ramitas

/// No me sirve: la ramita cae y se desvanece. Sin reproche.
public struct TwigDrop: View {
    public init() {}

    public var body: some View {
        MotionClock(duration: 0.5, delay: 0.05) { t in
            let p = t / 0.5
            Twig()
                .rotationEffect(.degrees(28 * p))
                .offset(y: 26 * p * p)
                .opacity(1 - p)
        }
        .accessibilityHidden(true)
    }
}

/// Elegir intereses: cada interés suma una ramita a la pila (hasta seis). Háptico de selección por ramita.
public struct TwigPile: View {
    let count: Int

    public init(count: Int) {
        self.count = count
    }

    public var body: some View {
        let shown = min(max(count, 0), 6)
        ZStack(alignment: .bottom) {
            ForEach(0..<shown, id: \.self) { i in
                Twig()
                    .frame(width: 34)
                    .rotationEffect(.degrees(Double(i % 2 == 0 ? 1 : -1) * Double(10 + i * 5) - 45))
                    .offset(x: CGFloat(i % 3 - 1) * 6, y: -CGFloat(i) * 5)
                    .transition(.asymmetric(insertion: .offset(y: -24).combined(with: .opacity), removal: .opacity))
            }
        }
        .frame(width: 70, height: 56, alignment: .bottom)
        .animation(.spring(duration: 0.3, bounce: 0.3), value: shown)
        .sensoryFeedback(.selection, trigger: shown)
        .accessibilityHidden(true)
    }
}

// MARK: Hoja de pandano animada

/// La hoja de la semana: los negativos aparecen uno por uno (120 ms cada uno). Cada herramienta deja su negativo
/// en la hoja (Hunt 2000).
public struct PandanusLeafReveal: View {
    let cuts: Int
    @State private var shown = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(cuts: Int) {
        self.cuts = cuts
    }

    public var body: some View {
        PandanusLeaf(cuts: shown)
            .task(id: cuts) {
                if reduceMotion { shown = cuts; return }
                shown = 0
                for i in 0..<max(cuts, 0) {
                    try? await Task.sleep(for: .milliseconds(i == 0 ? 200 : 120))
                    withAnimation(.easeOut(duration: 0.15)) { shown = i + 1 }
                }
            }
    }
}

#Preview("Movimiento del cuervo") {
    ScrollView {
        VStack(spacing: Space.s6) {
            HStack {
                CrowProMark().frame(width: 90)
                CrowProMark(animated: true).frame(width: 90)
            }
            MotionClock(duration: CrowFlight.flightDuration, delay: 0.3) { t in
                VStack(spacing: -12) {
                    CrowFlight(t: t).frame(width: 100)
                    AraucariaBranch().frame(width: 220)
                }
            }
            QuillLine().frame(width: 200, height: 24)
            FeatherSway()
            CrowKeepsHook().frame(width: 120)
            HookPull().frame(width: 220)
            HookStash().frame(width: 220)
            SteppedToolCut().frame(width: 120)
            TwigPile(count: 4)
            PandanusLeafReveal(cuts: 5).frame(width: 240)
        }
        .padding()
    }
    .background(Palette.bg)
}

// MARK: Error y conexión

/// Error: la ramita se parte al medio y las dos mitades caen un poco. Con `mending`, lo contrario: vuelve la
/// conexión y las mitades se juntan. Una vez; con Reducir movimiento queda en el estado final.
public struct SnappedTwig: View {
    let mending: Bool
    @State private var done = false

    public init(mending: Bool = false) {
        self.mending = mending
    }

    static let duration = 0.45

    public var body: some View {
        MotionClock(duration: Self.duration, delay: 0.1) { t in
            let p = t / Self.duration
            let eased = 1 - pow(1 - p, 3)
            let apart = mending ? 1 - eased : eased
            // La ramita acostada se quiebra hacia arriba (Λ), para que no se lea como un tilde.
            ZStack {
                Twig()
                    .rotationEffect(.degrees(38))
                    .mask { HStack(spacing: 0) { Rectangle(); Color.clear } }
                    .rotationEffect(.degrees(-18 * apart), anchor: .leading)
                    .offset(x: -4 * apart)
                Twig()
                    .rotationEffect(.degrees(38))
                    .mask { HStack(spacing: 0) { Color.clear; Rectangle() } }
                    .rotationEffect(.degrees(18 * apart), anchor: .trailing)
                    .offset(x: 4 * apart)
            }
        }
        .sensoryFeedback(mending ? .success : .impact(weight: .light), trigger: done)
        .task {
            try? await Task.sleep(for: .milliseconds(Int((Self.duration + 0.1) * 1000)))
            done = true
        }
        .accessibilityHidden(true)
    }
}

// MARK: Cómo funciona (paso 95g)

/// Los dibujos de las tarjetas de "Cómo funciona", para quien no sabe nada del cuervo. Cada uno se anima una vez al
/// aparecer; con Reducir movimiento arranca en el cuadro final. Un solo rosa por dibujo: el ojo o el nudo.
public struct HowItWorksArt: View {
    public enum Scene: Sendable {
        /// El cuervo llega volando y se posa en la rama de araucaria.
        case crow
        /// Los hallazgos son ramitas: se apilan de a una.
        case twigs
        /// El cuervo trae una ramita de cada lado, las junta y talla el gancho en el nudo (Hunt y Gray 2004).
        case fork
        /// El cuervo guarda el gancho bajo la pata (Klump et al. 2015).
        case keep
    }

    let scene: Scene

    public init(_ scene: Scene) {
        self.scene = scene
    }

    public var body: some View {
        switch scene {
        case .crow:
            MotionClock(duration: CrowFlight.flightDuration, delay: 0.15) { t in
                VStack(spacing: -16) {
                    CrowFlight(t: t)
                        .frame(width: 130)
                    AraucariaBranch()
                        .frame(width: 210)
                }
            }
        case .twigs:
            // Una pila prolija de ramitas acostadas, que caen de a una (la ramita "parada" va a 38° de su dibujo).
            MotionClock(duration: 1.1, delay: 0.15) { t in
                ZStack(alignment: .bottom) {
                    ForEach(0..<5, id: \.self) { i in
                        let drop = min(max((t - Double(i) * 0.2) / 0.25, 0), 1)
                        let spread: [CGFloat] = [-34, 28, -14, 36, -26]
                        let tilt: [Double] = [6, -8, 3, -5, 9]
                        Twig()
                            .frame(width: 96)
                            .rotationEffect(.degrees(38 + tilt[i]))
                            .offset(x: spread[i], y: -CGFloat(i) * 30 - (1 - drop) * 40)
                            .opacity(drop)
                    }
                }
                .frame(width: 220, height: 180, alignment: .bottom)
            }
        case .fork:
            // El mismo armado que "Hacé gancho": así el primer gancho de verdad ya resulta conocido.
            MotionClock(duration: CrowCarving.settled, delay: 0.3) { t in
                CrowCarving(t: t >= CrowCarving.settled ? nil : t, stays: true)
                    .frame(width: 300)
                    .padding(.top, Space.s8)
            }
        case .keep:
            CrowKeepsHook()
                .frame(width: 190)
        }
    }
}

// MARK: El cuervo talla el gancho (paso 95i, flag `crow_craft`)

/// El cuervo quieto en una pose: la cabeza girada `headAngle` grados sobre el cuello, el ojo rosa con `eyeLit`
/// (si no, tinta) y el ala abierta con `open`. Para coreografías que llevan su propio reloj.
public struct CrowPose: View {
    let headAngle: Double
    let eyeLit: Bool
    let open: Bool
    let eyeOpen: Double

    /// `eyeOpen`: 1 abierto; menos, el párpado baja (para el cuervo triste).
    public init(headAngle: Double = 0, eyeLit: Bool = true, open: Bool = false, eyeOpen: Double = 1) {
        self.headAngle = headAngle
        self.eyeLit = eyeLit
        self.open = open
        self.eyeOpen = eyeOpen
    }

    public var body: some View {
        let canvas = NeuralArt.crowBody.size
        let neck = UnitPoint(x: NeuralAnchors.crowNeck.x / canvas.width, y: NeuralAnchors.crowNeck.y / canvas.height)
        ZStack {
            NeuralShape(rings: (open ? NeuralArt.crowBodyOpen : NeuralArt.crowBody).layers[0].rings, canvas: canvas)
                .fill(Palette.ink)
            ZStack {
                NeuralShape(rings: NeuralArt.crowHead.layers[0].rings, canvas: canvas)
                    .fill(Palette.ink, style: FillStyle(eoFill: true))
                NeuralDot(center: NeuralAnchors.crowEye, radius: NeuralAnchors.crowEyeRadius, canvas: canvas)
                    .fill(eyeLit ? Palette.spark : Palette.ink)
                    .scaleEffect(x: 1, y: max(eyeOpen, 0.12),
                                 anchor: UnitPoint(x: NeuralAnchors.crowEye.x / canvas.width, y: NeuralAnchors.crowEye.y / canvas.height))
            }
            .rotationEffect(.degrees(headAngle), anchor: neck)
        }
        // Se funde entero: sin esto, donde la cabeza pisa el cuerpo queda más oscuro.
        .compositingGroup()
        .aspectRatio(canvas, contentMode: .fit)
        .accessibilityHidden(true)
    }
}

/// "Hacé gancho" con el cuervo (paso 95p): trae una ramita desde la izquierda y la deja, vuelve con otra desde la
/// derecha, las junta en la horquilla y talla el gancho en el nudo con tres picotazos, como el cuervo real que talla la
/// madera de la unión con el pico (Hunt y Gray 2004). Es lo que hace Lumbre: traer algo de un extremo y algo del otro, y
/// construir. Al terminar, el rosa pasa de su ojo al nudo (un solo rosa) y se va volando. `t` son los segundos desde el
/// toque; `nil` es el final quieto, sin cuervo (también con Reducir movimiento). Mismo lienzo de 3:1 que la horquilla.
public struct CrowCarving: View {
    let t: Double?
    /// En el onboarding el cuervo no se va: queda parado sobre la vara mirando el gancho (con el ojo en tinta, porque
    /// el rosa ya pasó al nudo).
    let stays: Bool

    /// Cuándo queda tallado y se prende el nudo, en segundos desde el toque.
    public static let ignition = 2.55
    /// Cuándo ya se fue el cuervo y la escena queda quieta.
    public static let settled = 3.0
    /// Cuándo levanta vuelo: el rosa deja su ojo y el gancho termina de aparecer mientras se va.
    static let takeoff = 2.32
    /// Los dos viajes: trae la vara desde la izquierda y la otra ramita desde la derecha.
    static let carryA = (start: 0.25, end: 0.8)
    static let carryB = (start: 0.95, end: 1.5)
    /// Cuándo se para sobre la vara para tallar.
    static let land = (start: 1.5, end: 1.75)

    public init(t: Double?, stays: Bool = false) {
        self.t = t
        self.stays = stays
    }

    public var body: some View {
        let canvas = CGSize(width: 240, height: 80)
        let time = t ?? .infinity
        let ignition = Self.ignition
        let shaftIn = t == nil ? 1 : Self.ease(Self.lin(time, Self.carryA.start, Self.carryA.end - Self.carryA.start))
        let branchIn = t == nil ? 1 : Self.ease(Self.lin(time, Self.carryB.start, Self.carryB.end - Self.carryB.start))
        let approach = t == nil ? 1 : Self.ease(Self.lin(time, 1.5, 0.3))
        let pecks = [1.85, 2.01, 2.17]
        // El primer picotazo corta la ramita larga; cada uno talla un poco más el ganchito y pela la punta.
        let broken = t == nil ? 1 : Self.ease(Self.lin(time, 1.9, 0.35))
        let crafted = t == nil ? 1 : pecks.reduce(0) { $0 + Self.ease(Self.lin(time, $1 + 0.05, 0.1)) / 3 }
        let lit = Self.lin(time, ignition, 0.07)
        let carve = time < ignition ? 0.1 : 1 + 0.14 * sin(min(time - ignition, 0.4) / 0.4 * .pi) * (1 - Self.lin(time, ignition, 0.4))
        ZStack {
            CraftedHook(approach: approach, broken: broken, crafted: crafted, carve: carve, knotOpacity: lit,
                        shaftIn: shaftIn, branchIn: branchIn)
            if stays || (t.map { $0 < Self.settled } ?? false) {
                let t = min(t ?? 99, 99)
                GeometryReader { proxy in
                    let frame = NeuralFrame(canvas: canvas, in: CGRect(origin: .zero, size: proxy.size))
                    let scale = 0.62
                    let size = CGSize(width: 120 * scale * frame.scale, height: 112 * scale * frame.scale)
                    if t < Self.carryA.end + 0.25 {
                        // Primer viaje: vuela de izquierda a derecha con la vara en el pico y la suelta.
                        carrying(t: t, trip: Self.carryA, fromLeft: true, size: size, frame: frame)
                    } else if t < Self.land.start {
                        // Segundo viaje: entra por la derecha con la otra ramita.
                        carrying(t: t, trip: Self.carryB, fromLeft: false, size: size, frame: frame)
                    } else {
                        // Parado sobre la vara, con la pata encima (así la sostiene mientras talla), mirando a la unión.
                        let arrive = Self.ease(Self.lin(t, Self.land.start, Self.land.end - Self.land.start))
                        let leave = stays ? 0 : Self.ease(Self.lin(t, Self.takeoff, 0.3))
                        let peck = pecks.map { Self.bump(Self.lin(t, $0, 0.16)) }.max() ?? 0
                        let dx = 34 * (1 - arrive) + 110 * leave, dy = -34 * (1 - arrive) - 60 * leave
                        let feet = frame.point(Self.feet.x + dx, Self.feet.y + dy)
                        CrowPose(headAngle: -38 * peck - (stays ? 12 * Self.lin(t, Self.takeoff, 0.3) : 0),
                                 eyeLit: t < Self.takeoff, open: arrive < 1 || leave > 0)
                            .scaleEffect(x: -1, y: 1)
                            .frame(width: size.width, height: size.height)
                            .rotationEffect(.degrees(30 * peck), anchor: UnitPoint(x: 0.58, y: 0.96))
                            .position(x: feet.x - 0.08 * size.width, y: feet.y - 0.46 * size.height)
                            .opacity(1 - leave)
                    }
                }
            }
        }
        .aspectRatio(canvas, contentMode: .fit)
        .accessibilityHidden(true)
    }

    /// El cuervo en vuelo, con el ala abierta y aleteando, llevando una ramita en el pico. Mira hacia donde vuela: a
    /// la derecha en el primer viaje (espejado) y a la izquierda en el segundo. Al soltarla, sigue de largo hacia arriba.
    private func carrying(t: Double, trip: (start: Double, end: Double), fromLeft: Bool, size: CGSize, frame: NeuralFrame)
        -> some View {
        let travel = Self.ease(Self.lin(t, trip.start, trip.end - trip.start))
        let away = Self.lin(t, trip.end, 0.25)
        let flap = 0.6 + 0.4 * cos(t * 2 * .pi * 5)
        // Dónde queda el pico al soltar: sobre la vara (primer viaje) o sobre la otra ramita (segundo).
        let drop = fromLeft ? CGPoint(x: 150, y: 50) : CGPoint(x: 160, y: 22)
        let dx = (fromLeft ? -250.0 : 230.0) * (1 - travel) + (fromLeft ? 60 : -40) * away
        let dy = (fromLeft ? -24.0 : -20.0) * (1 - travel) - 70 * away
        let beak = frame.point(drop.x + dx, drop.y + dy)
        // La punta del pico en la vista del cuervo, con el espejo si mira a la derecha.
        let tip = CGPoint(x: (fromLeft ? 120 - 11 : 11) / 120 * size.width, y: 41 / 112 * size.height)
        return WingedCrow(wing: 1, flap: flap)
            .scaleEffect(x: fromLeft ? -1 : 1, y: 1)
            .frame(width: size.width, height: size.height)
            .position(x: beak.x - tip.x + size.width / 2, y: beak.y - tip.y + size.height / 2)
            .opacity(t < trip.start ? 0 : 1 - away)
    }

    /// Dónde apoya las patas, sobre la vara, en el lienzo de 240 × 80.
    static let feet = CGPoint(x: 172, y: 44)

    static func lin(_ t: Double, _ start: Double, _ length: Double) -> Double {
        min(max((t - start) / length, 0), 1)
    }

    static func ease(_ x: Double) -> Double {
        x * x * (3 - 2 * x)
    }

    /// Baja rápido y vuelve: 0 → 1 → 0.
    static func bump(_ x: Double) -> Double {
        guard x > 0, x < 1 else { return 0 }
        return x < 0.35 ? x / 0.35 : (1 - x) / 0.65
    }
}
