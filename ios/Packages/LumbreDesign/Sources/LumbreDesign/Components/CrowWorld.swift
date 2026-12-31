import SwiftUI

// Mundo del cuervo (plan.md §3, "Universo del cuervo", decidido el 2026-12-30; paso 95c).
// La propuesta está en design/exploraciones/universo-cuervo/. Las formas salen de design/system/identidad/generar.py.
// El cuervo de Nueva Caledonia hace herramientas con ramitas: cada hallazgo es una ramita y, cuando dos se cruzan,
// salta la chispa. Los componentes neuronales (Synapse, MiniNeuron, ImpulseLoader…) dibujan este mundo cuando
// `crowWorld` está prendido, así que las pantallas no cambian de código.

extension EnvironmentValues {
    /// Dibuja el mundo del cuervo en vez del neuronal. La app lo ata al flag `crow_world`.
    @Entry public var crowWorld: Bool = true
}

// MARK: El cuervo

/// Los cuatro gestos del cuervo. Uno a la vez y nunca con Reducir movimiento.
public enum CrowGesture: Sendable {
    /// Quieto.
    case still
    /// Ladeo: algo nuevo. Una vez, al aparecer.
    case tilt
    /// Picoteo: trabajando. En bucle mientras se muestra.
    case peck
    /// Parpadeo del ojo rosa: hay una chispa lista. Una vez, al aparecer.
    case blink
}

/// El cuervo de cuerpo entero, con la cabeza aparte para poder ladearla y picotear. El ojo va en `spark`
/// (el rosa siempre sobre el negro del cuervo); `asleep` lo cierra.
public struct Crow: View {
    let gesture: CrowGesture
    let asleep: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var headAngle: Double = 0
    @State private var eyeOpen: Double = 1

    public init(_ gesture: CrowGesture = .still, asleep: Bool = false) {
        self.gesture = gesture
        self.asleep = asleep
    }

    public var body: some View {
        let canvas = NeuralArt.crowBody.size
        let neck = UnitPoint(x: NeuralAnchors.crowNeck.x / canvas.width, y: NeuralAnchors.crowNeck.y / canvas.height)
        let eye = UnitPoint(x: NeuralAnchors.crowEye.x / canvas.width, y: NeuralAnchors.crowEye.y / canvas.height)
        Group {
            if gesture == .peck && !reduceMotion {
                TimelineView(.animation) { context in
                    figure(angle: Self.peckAngle(at: context.date.timeIntervalSinceReferenceDate), neck: neck, eye: eye)
                }
            } else {
                figure(angle: headAngle, neck: neck, eye: eye)
            }
        }
        .aspectRatio(canvas, contentMode: .fit)
        .accessibilityHidden(true)
        .task(id: gesture) { await play() }
    }

    private func figure(angle: Double, neck: UnitPoint, eye: UnitPoint) -> some View {
        let canvas = NeuralArt.crowBody.size
        return ZStack {
            NeuralShape(rings: NeuralArt.crowBody.layers[0].rings, canvas: canvas)
                .fill(Palette.ink)
            ZStack {
                NeuralShape(rings: NeuralArt.crowHead.layers[0].rings, canvas: canvas)
                    .fill(Palette.ink, style: FillStyle(eoFill: true))
                NeuralDot(center: NeuralAnchors.crowEye, radius: NeuralAnchors.crowEyeRadius, canvas: canvas)
                    .fill(asleep ? Palette.ink : Palette.spark)
                    .scaleEffect(x: 1, y: asleep ? 1 : max(eyeOpen, 0.12), anchor: eye)
            }
            .rotationEffect(.degrees(angle), anchor: neck)
        }
    }

    /// Picoteo en un ciclo de 1,1 s: la cabeza baja rápido, vuelve y espera.
    static func peckAngle(at time: TimeInterval) -> Double {
        let t = time.truncatingRemainder(dividingBy: 1.1) / 1.1
        guard t > 0.5 else { return 0 }
        let k = (t - 0.5) / 0.5
        let down = k < 0.3 ? k / 0.3 : max(0, 1 - (k - 0.3) / 0.4)
        return -26 * down
    }

    private func play() async {
        guard !reduceMotion else { return }
        switch gesture {
        case .tilt:
            try? await Task.sleep(for: .milliseconds(350))
            withAnimation(.spring(duration: 0.45, bounce: 0.3)) { headAngle = -11 }
            try? await Task.sleep(for: .milliseconds(1100))
            withAnimation(.easeInOut(duration: 0.4)) { headAngle = 0 }
        case .blink:
            guard !asleep else { return }
            try? await Task.sleep(for: .milliseconds(450))
            withAnimation(.easeIn(duration: 0.08)) { eyeOpen = 0.12 }
            try? await Task.sleep(for: .milliseconds(110))
            withAnimation(.easeOut(duration: 0.12)) { eyeOpen = 1 }
        case .still, .peck:
            break
        }
    }
}

/// La cabeza del cuervo para el contador de Hoy y el widget: ojo rosa si hay chispa para encender,
/// gris y con el ojo cerrado si no. Con `blinks`, el ojo parpadea una vez al aparecer.
public struct CrowCounter: View {
    let isAwake: Bool
    let blinks: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var eyeOpen: Double = 1

    public init(isAwake: Bool, blinks: Bool = false) {
        self.isAwake = isAwake
        self.blinks = blinks
    }

    public var body: some View {
        let art = isAwake ? NeuralArt.counterAwake : NeuralArt.counterAsleep
        let eye = UnitPoint(x: NeuralAnchors.counterEye.x / art.size.width, y: NeuralAnchors.counterEye.y / art.size.height)
        ZStack {
            NeuralShape(rings: art.layers[0].rings, canvas: art.size)
                .fill(isAwake ? Palette.ink : Palette.borderStrong, style: FillStyle(eoFill: true))
            if isAwake {
                NeuralDot(center: NeuralAnchors.counterEye, radius: NeuralAnchors.counterEyeRadius, canvas: art.size)
                    .fill(Palette.spark)
                    .scaleEffect(x: 1, y: max(eyeOpen, 0.12), anchor: eye)
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityHidden(true)
        .task(id: isAwake) {
            guard isAwake, blinks, !reduceMotion else { return }
            try? await Task.sleep(for: .milliseconds(600))
            withAnimation(.easeIn(duration: 0.08)) { eyeOpen = 0.12 }
            try? await Task.sleep(for: .milliseconds(110))
            withAnimation(.easeOut(duration: 0.12)) { eyeOpen = 1 }
        }
    }
}

/// La ramita: el hallazgo. `isDim` la deja gris (los hallazgos que faltan para la chispa extra).
public struct Twig: View {
    let isDim: Bool

    public init(isDim: Bool = false) {
        self.isDim = isDim
    }

    public var body: some View {
        let art = NeuralArt.twig
        NeuralShape(rings: art.layers[0].rings, canvas: art.size)
            .fill(isDim ? Palette.border : Palette.ink)
            .aspectRatio(1, contentMode: .fit)
            .accessibilityHidden(true)
    }
}

// MARK: El roce

/// Dos ramitas que entran desde los costados, se cruzan y en el cruce salta la chispa (el reveal, la chispa,
/// compartir y el widget). `approach` las trae (0 lejos, 1 cruzadas); `enter` es la opacidad de entrada.
/// Mismo lienzo de 240 × 80 que la sinapsis completa, así que ocupa el mismo lugar.
public struct TwigCross: View {
    let approach: Double
    let enter: Double
    let star: Double
    let starOpacity: Double

    public init(approach: Double, enter: Double = 1, star: Double = 1, starOpacity: Double = 1) {
        self.approach = approach
        self.enter = enter
        self.star = star
        self.starOpacity = starOpacity
    }

    public var body: some View {
        let left = NeuralArt.roceLeft, right = NeuralArt.roceRight
        let canvas = left.size
        let away = 1 - min(max(approach, 0), 1)
        GeometryReader { proxy in
            let frame = NeuralFrame(canvas: canvas, in: CGRect(origin: .zero, size: proxy.size))
            // Lejos, cada ramita queda en su mitad, cortada por el borde; se deslizan hasta cruzarse en el centro.
            let shift = 80 * away * frame.scale
            ZStack {
                NeuralShape(rings: left.layers[0].rings, canvas: canvas)
                    .fill(Palette.ink)
                    .rotationEffect(.degrees(-6 * away), anchor: .center)
                    .offset(x: -shift)
                NeuralShape(rings: right.layers[0].rings, canvas: canvas)
                    .fill(Palette.ink)
                    .rotationEffect(.degrees(6 * away), anchor: .center)
                    .offset(x: shift)
                SparkStar()
                    .fill(Palette.spark)
                    .frame(width: 26 * frame.scale, height: 26 * frame.scale)
                    .scaleEffect(star)
                    .position(frame.point(NeuralAnchors.roceCross.x, NeuralAnchors.roceCross.y))
                    .opacity(starOpacity)
            }
            .clipped()
            .opacity(enter)
        }
        .aspectRatio(canvas, contentMode: .fit)
        .accessibilityHidden(true)
    }
}

// MARK: Pisar la ramita

/// Guardado: el cuervo baja y pisa la ramita, como guarda su herramienta bajo la pata entre un uso y otro.
/// Para la confirmación de guardar un hallazgo. Con Reducir movimiento, ya está sobre la ramita.
public struct CrowKeepsTwig: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var landed = false

    public init() {}

    public var body: some View {
        GeometryReader { proxy in
            let h = proxy.size.height
            ZStack(alignment: .bottom) {
                Crow()
                    .frame(height: h * 0.88)
                    .offset(y: landed || reduceMotion ? -h * 0.06 : -h * 0.3)
                Capsule()
                    .fill(Palette.ink)
                    .frame(width: proxy.size.width, height: max(h * 0.08, 1.5))
                    .rotationEffect(.degrees(-6))
            }
            .frame(width: proxy.size.width, height: h, alignment: .bottom)
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityHidden(true)
        .task {
            guard !reduceMotion else { return }
            try? await Task.sleep(for: .milliseconds(120))
            withAnimation(.spring(duration: 0.35, bounce: 0.35)) { landed = true }
        }
    }
}

// MARK: Escenas

/// Los estados vacíos del mundo del cuervo: el suelo y las ramitas, con el cuervo puesto encima para que pueda moverse.
struct CrowScene: View {
    enum Kind { case collection, beforeSpark, offline, projects }
    let kind: Kind

    var body: some View {
        let (art, slot): (NeuralArt, CGRect) = switch kind {
        case .collection: (.sceneCollection, NeuralAnchors.sceneCrowCollection)
        case .beforeSpark: (.sceneBeforeSpark, NeuralAnchors.sceneCrowBeforeSpark)
        case .offline: (.sceneOffline, NeuralAnchors.sceneCrowOffline)
        case .projects: (.sceneProjects, NeuralAnchors.sceneCrowProjects)
        }
        GeometryReader { proxy in
            let frame = NeuralFrame(canvas: art.size, in: CGRect(origin: .zero, size: proxy.size))
            ZStack(alignment: .topLeading) {
                NeuralLayers(art: art)
                Crow(kind == .beforeSpark ? .still : .tilt, asleep: kind == .beforeSpark)
                    .frame(width: slot.width * frame.scale, height: slot.height * frame.scale)
                    .position(frame.point(slot.midX, slot.midY))
            }
        }
        .aspectRatio(art.size, contentMode: .fit)
        .frame(maxWidth: 220)
        .accessibilityHidden(true)
    }
}

// MARK: Picoteo

/// Cargando del mundo del cuervo: el cuervo picotea sobre una línea de suelo.
struct PeckLoader: View {
    var body: some View {
        VStack(spacing: 0) {
            Crow(.peck)
                .frame(width: 52)
            Capsule()
                .fill(Palette.border)
                .frame(width: 92, height: 2)
        }
        .accessibilityHidden(true)
    }
}

#Preview("Mundo del cuervo") {
    ScrollView {
        VStack(spacing: Space.s6) {
            HStack(spacing: Space.s4) {
                Crow(.tilt).frame(width: 90)
                Crow(.peck).frame(width: 90)
                Crow(.blink).frame(width: 90)
            }
            HStack(spacing: Space.s4) {
                CrowCounter(isAwake: true, blinks: true).frame(width: 32)
                CrowCounter(isAwake: false).frame(width: 32)
                Twig().frame(width: 18)
                Twig(isDim: true).frame(width: 18)
            }
            TwigCross(approach: 0.2, star: 0.1, starOpacity: 0).frame(height: 60)
            TwigCross(approach: 1).frame(height: 60)
            CrowScene(kind: .collection)
            CrowScene(kind: .beforeSpark)
            CrowScene(kind: .offline)
            CrowScene(kind: .projects)
            PeckLoader()
            CrowKeepsTwig().frame(width: 40)
        }
        .padding()
    }
    .background(Palette.bg)
}
