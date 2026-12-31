import SwiftUI

// El movimiento del cuervo (plan.md §3, "Logo Pro y movimiento"; paso 95e). El catálogo aprobado está en
// design/exploraciones/movimiento/index.html y las formas salen de design/system/identidad/generar.py.
// Reglas: un gesto a la vez, un solo rosa por pantalla (siempre sobre negro) y nada se mueve con Reducir
// movimiento: cada pieza aparece directo en su estado final. Del cuervo real solo contamos lo que tiene fuente.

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

