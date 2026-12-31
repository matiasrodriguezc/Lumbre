import SwiftUI

// El movimiento del cuervo: el error, "Cómo funciona" (paso 95g) y el cuervo que talla el gancho (paso 95i). Las
// reglas están en CrowMotion.swift.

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

// MARK: El cuervo talla el gancho (paso 95i)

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
    nonisolated public static let ignition = 2.55
    /// Cuándo ya se fue el cuervo y la escena queda quieta.
    nonisolated public static let settled = 3.0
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
