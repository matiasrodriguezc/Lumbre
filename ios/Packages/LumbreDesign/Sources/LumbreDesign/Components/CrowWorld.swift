import SwiftUI

// Mundo del cuervo (plan.md §3, "Universo del cuervo", decidido el 2026-12-30; paso 95c).
// La propuesta está en design/exploraciones/universo-cuervo/. Las formas salen de design/system/identidad/generar.py.
// El cuervo de Nueva Caledonia hace herramientas con ramitas: cada hallazgo es una ramita y, cuando dos de mundos
// distintos se juntan en una horquilla, del nudo se talla el gancho del día (paso 95d; antes, el roce y la chispa). Los componentes neuronales (Synapse, MiniNeuron, ImpulseLoader…) dibujan este mundo cuando
// `crowWorld` está prendido, así que las pantallas no cambian de código.

extension EnvironmentValues {
    /// Dibuja el mundo del cuervo en vez del neuronal. La app lo ata al flag `crow_world`.
    @Entry public var crowWorld: Bool = true
    /// El color del cuervo: tinta, o claro cuando espera sobre un botón negro.
    @Entry public var crowInk: Color = Palette.ink
    /// Dibuja la horquilla y el gancho en vez del roce (paso 95d). La app lo ata al flag `fork_hook`.
    @Entry public var forkHook: Bool = true
    /// El cuervo talla el gancho (paso 95i): el mango es una rama con corteza y el gancho, madera pelada; el reveal
    /// muestra al cuervo tallándolo. La app lo ata al flag `crow_craft`.
    @Entry public var crowCraft: Bool = false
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
    /// Parpadeo del ojo rosa: hay un gancho listo. Una vez, al aparecer.
    case blink
}

/// El cuervo de cuerpo entero, con la cabeza aparte para poder ladearla y picotear. El ojo va en `spark`
/// (el rosa siempre sobre el negro del cuervo); `asleep` lo cierra.
public struct Crow: View {
    let gesture: CrowGesture
    let asleep: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.crowInk) private var ink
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
                .fill(ink)
            ZStack {
                NeuralShape(rings: NeuralArt.crowHead.layers[0].rings, canvas: canvas)
                    .fill(ink, style: FillStyle(eoFill: true))
                NeuralDot(center: NeuralAnchors.crowEye, radius: NeuralAnchors.crowEyeRadius, canvas: canvas)
                    .fill(asleep ? ink : Palette.spark)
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

/// La cabeza del cuervo para el contador de Hoy y el widget: ojo rosa si hay un gancho para hacer,
/// gris y con el ojo cerrado si no. Con `blinks`, el ojo parpadea una vez al aparecer.
public struct CrowCounter: View {
    let isAwake: Bool
    let blinks: Bool
    let trigger: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var eyeOpen: Double = 1

    /// `trigger` vuelve a parpadear cada vez que cambia (elegir la hora en el onboarding, paso 95e).
    public init(isAwake: Bool, blinks: Bool = false, trigger: Int = 0) {
        self.isAwake = isAwake
        self.blinks = blinks
        self.trigger = trigger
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
        .task(id: "\(isAwake)-\(trigger)") {
            guard isAwake, blinks, !reduceMotion else { return }
            try? await Task.sleep(for: .milliseconds(trigger == 0 ? 600 : 250))
            withAnimation(.easeIn(duration: 0.08)) { eyeOpen = 0.12 }
            try? await Task.sleep(for: .milliseconds(110))
            withAnimation(.easeOut(duration: 0.12)) { eyeOpen = 1 }
        }
    }
}

/// La ramita: el hallazgo. `isDim` la deja gris (los hallazgos que faltan para el gancho extra).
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

/// El roce (paso 95c): dos ramitas que entran desde los costados y se cruzan. Con `forkHook` dibuja la horquilla (el reveal, el gancho,
/// compartir y el widget). `approach` las trae (0 lejos, 1 cruzadas); `enter` es la opacidad de entrada.
/// Mismo lienzo de 240 × 80 que la sinapsis completa, así que ocupa el mismo lugar.
public struct TwigCross: View {
    let approach: Double
    let enter: Double
    let star: Double
    let starOpacity: Double
    @Environment(\.forkHook) private var forkHook

    public init(approach: Double, enter: Double = 1, star: Double = 1, starOpacity: Double = 1) {
        self.approach = approach
        self.enter = enter
        self.star = star
        self.starOpacity = starOpacity
    }

    public var body: some View {
        if forkHook {
            // Paso 95d: la horquilla reemplaza al roce con los mismos parámetros.
            ForkHook(approach: approach, enter: enter, carve: star, knotOpacity: starOpacity)
        } else {
            roce
        }
    }

    @ViewBuilder private var roce: some View {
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

// MARK: La horquilla y el gancho (paso 95d)

/// La horquilla: dos ramitas de mundos distintos se juntan en un nudo y del nudo se talla el gancho, como hace el
/// cuervo real con una horquilla (Hunt y Gray 2004; Klump et al. 2015). Un hallazgo es el mango; el otro se vuelve
/// el gancho. Mismo lienzo de 3:1 que el roce. `approach` junta las ramitas; `knotOpacity` talla el gancho y prende
/// el rosa del nudo (sobre negro); `carve` es la escala del rosa, con su rebote.
public struct ForkHook: View {
    let approach: Double
    let enter: Double
    let carve: Double
    let knotOpacity: Double
    /// Cuánto del gancho ya está tallado (0 a 1). Sin él, va con `knotOpacity`.
    let cut: Double?
    @Environment(\.crowCraft) private var crowCraft

    public init(approach: Double, enter: Double = 1, carve: Double = 1, knotOpacity: Double = 1, cut: Double? = nil) {
        self.approach = approach
        self.enter = enter
        self.carve = carve
        self.knotOpacity = knotOpacity
        self.cut = cut
    }

    public var body: some View {
        if crowCraft {
            // Paso 95j: la forma real del gancho del cuervo.
            let done = min(max(cut ?? knotOpacity, 0), 1)
            CraftedHook(approach: approach, enter: enter, broken: done, crafted: done, carve: carve, knotOpacity: knotOpacity)
        } else {
            fork
        }
    }

    @ViewBuilder private var fork: some View {
        let stem = NeuralArt.forkStem, twig = NeuralArt.forkTwig, hook = NeuralArt.forkHook
        let canvas = stem.size
        let away = 1 - min(max(approach, 0), 1)
        let cut = min(max(self.cut ?? knotOpacity, 0), 1)
        GeometryReader { proxy in
            let frame = NeuralFrame(canvas: canvas, in: CGRect(origin: .zero, size: proxy.size))
            let knot = frame.point(NeuralAnchors.forkKnot.x, NeuralAnchors.forkKnot.y)
            let knotAnchor = UnitPoint(x: knot.x / max(proxy.size.width, 1), y: knot.y / max(proxy.size.height, 1))
            // Lejos, cada ramita queda en su lado, cortada por el borde; se deslizan hasta juntarse en el nudo.
            let shift = 60 * away * frame.scale
            let dot = NeuralAnchors.forkKnotRadius * 2 * frame.scale
            ZStack {
                ZStack {
                    NeuralShape(rings: stem.layers[0].rings, canvas: canvas)
                        .fill(Palette.ink)
                    if crowCraft { BarkStubs(frame: frame) }
                }
                .offset(x: -shift)
                wood(NeuralShape(rings: twig.layers[0].rings, canvas: canvas), scale: frame.scale)
                    .offset(x: shift)
                    .opacity(1 - cut)
                wood(NeuralShape(rings: hook.layers[0].rings, canvas: canvas), scale: frame.scale)
                    .scaleEffect(0.3 + 0.7 * cut, anchor: knotAnchor)
                    .opacity(cut)
                Circle()
                    .fill(Palette.spark)
                    .frame(width: dot, height: dot)
                    .scaleEffect(carve)
                    .position(knot)
                    .opacity(knotOpacity)
            }
            .clipped()
            .opacity(enter)
        }
        .aspectRatio(canvas, contentMode: .fit)
        .accessibilityHidden(true)
    }

    /// Con `crowCraft`, el otro hallazgo es de otra madera: pelada, clara y con el borde en tinta, como queda la
    /// ramita cuando el cuervo le saca la corteza. Sin él, tinta como el mango.
    @ViewBuilder private func wood(_ shape: NeuralShape, scale: CGFloat) -> some View {
        if crowCraft {
            shape.fill(Palette.bone)
                .overlay(shape.stroke(Palette.ink, style: StrokeStyle(lineWidth: max(1.4, 2.2 * scale), lineJoin: .round)))
        } else {
            shape.fill(Palette.ink)
        }
    }
}

/// El gancho como lo hace el cuervo (paso 95j). En una horquilla, una ramita es la vara y la otra se corta cerca de
/// la unión: de ese muñón se talla un ganchito corto que mira hacia la vara, y la punta queda pelada (Hunt y Gray
/// 2004; Klump et al. 2015, fig. 1h: "el gancho tallado, la corteza pelada en la punta y la vara apenas curva").
/// La vara es un hallazgo (rama oscura, con corteza) y el ganchito, el otro (madera clara). Lienzo de 240 × 80.
/// `approach` junta las dos ramitas en la horquilla; `broken` corta la ramita larga y la deja caer; `crafted` talla el
/// ganchito y pela la punta; `knotOpacity` y `carve` prenden el rosa de la unión, sobre negro.
public struct CraftedHook: View {
    let approach: Double
    let enter: Double
    let broken: Double
    let crafted: Double
    let carve: Double
    let knotOpacity: Double
    /// Cuánto entró cada ramita desde su lado (paso 95p): la vara desde la izquierda y la otra desde la derecha.
    let shaftIn: Double
    let branchIn: Double

    /// La unión de la horquilla, donde nace el gancho.
    public static let joint = CGPoint(x: 200, y: 40)
    /// Hacia dónde sale la otra ramita desde la unión (y el ganchito, más corto).
    static let branchDirection = CGVector(dx: -110, dy: -54)

    public init(approach: Double, enter: Double = 1, broken: Double = 1, crafted: Double = 1, carve: Double = 1,
                knotOpacity: Double = 1, shaftIn: Double = 1, branchIn: Double = 1) {
        self.shaftIn = shaftIn
        self.branchIn = branchIn
        self.approach = approach
        self.enter = enter
        self.broken = broken
        self.crafted = crafted
        self.carve = carve
        self.knotOpacity = knotOpacity
    }

    public var body: some View {
        let canvas = CGSize(width: 240, height: 80)
        let away = 1 - min(max(approach, 0), 1)
        let broken = min(max(self.broken, 0), 1)
        let crafted = min(max(self.crafted, 0), 1)
        GeometryReader { proxy in
            let frame = NeuralFrame(canvas: canvas, in: CGRect(origin: .zero, size: proxy.size))
            let s = frame.scale
            let joint = Self.joint, dir = Self.branchDirection
            // Antes de juntarse, cada ramita queda en su lado, entera a la vista: la vara abajo a la izquierda y la
            // otra arriba, más acostada; al acercarse, la otra gira hasta formar la horquilla.
            let outA = 1 - min(max(shaftIn, 0), 1), outB = 1 - min(max(branchIn, 0), 1)
            let shaftShift = CGSize(width: (-12 * away - 250 * outA) * s, height: (8 * away - 24 * outA) * s)
            let branchShift = CGSize(width: (20 * away + 230 * outB) * s, height: (-6 * away - 20 * outB) * s)
            let jointUnit = UnitPoint(x: frame.point(joint.x, joint.y).x / max(proxy.size.width, 1),
                                      y: frame.point(joint.x, joint.y).y / max(proxy.size.height, 1))
            let stub = CGPoint(x: joint.x + dir.dx * 0.22, y: joint.y + dir.dy * 0.22)
            let shaft = Path { path in
                path.move(to: frame.point(14, 63))
                path.addQuadCurve(to: frame.point(joint.x, joint.y), control: frame.point(104, 56))
            }
            let hook = Path { path in
                path.move(to: frame.point(joint.x, joint.y))
                path.addLine(to: frame.point(stub.x, stub.y))
                // Con el tallado, la punta se dobla hacia la vara: el gancho.
                path.addQuadCurve(to: frame.point(stub.x - 3 - 2 * crafted, stub.y + 1 + 4 * crafted),
                                  control: frame.point(stub.x - 4, stub.y - 1.5))
            }
            let rest = Path { path in
                path.move(to: frame.point(stub.x, stub.y))
                path.addLine(to: frame.point(joint.x + dir.dx * 1.4, joint.y + dir.dy * 1.4))
            }
            ZStack {
                // La vara: rama con corteza y dos muñones; con el tallado, la punta queda pelada.
                ZStack {
                    shaft.stroke(Palette.ink, style: StrokeStyle(lineWidth: 7.5 * s, lineCap: .round))
                    Path { path in
                        for (base, tip) in [((60.0, 58.5), (67.0, 50.0)), ((120.0, 51.0), (126.0, 42.5))] {
                            path.move(to: frame.point(base.0, base.1))
                            path.addLine(to: frame.point(tip.0, tip.1))
                        }
                    }
                    .stroke(Palette.ink, style: StrokeStyle(lineWidth: 3.2 * s, lineCap: .round))
                    shaft.trimmedPath(from: 1 - 0.16 * crafted, to: 1)
                        .stroke(Palette.bone, style: StrokeStyle(lineWidth: 4.2 * s, lineCap: .round))
                        .opacity(crafted > 0.02 ? 1 : 0)
                }
                .offset(shaftShift)
                // La otra ramita, de madera clara: el muñón queda y el resto se corta y cae.
                ZStack {
                    pale(hook, scale: s)
                    pale(rest, scale: s)
                        .rotationEffect(.degrees(-35 * broken), anchor: UnitPoint(x: frame.point(stub.x, stub.y).x / max(proxy.size.width, 1),
                                                                                    y: frame.point(stub.x, stub.y).y / max(proxy.size.height, 1)))
                        .offset(y: 40 * broken * broken * s)
                        .opacity(1 - broken)
                }
                .rotationEffect(.degrees(-20 * away), anchor: jointUnit)
                .offset(branchShift)
                ZStack {
                    Circle().fill(Palette.ink).frame(width: 11 * s, height: 11 * s)
                    Circle().fill(Palette.spark).frame(width: 5.6 * s, height: 5.6 * s).scaleEffect(carve)
                        .opacity(knotOpacity)
                }
                .position(frame.point(joint.x, joint.y))
                // La unión existe recién cuando las dos ramitas se tocan.
                .opacity(max(0, 1 - away * 5))
            }
            .clipped()
            .opacity(enter)
        }
        .aspectRatio(canvas, contentMode: .fit)
        .accessibilityHidden(true)
    }

    /// Madera clara con el borde en tinta.
    private func pale(_ path: Path, scale: CGFloat) -> some View {
        ZStack {
            path.stroke(Palette.ink, style: StrokeStyle(lineWidth: 6.4 * scale, lineCap: .round, lineJoin: .round))
            path.stroke(Palette.bone, style: StrokeStyle(lineWidth: 3.4 * scale, lineCap: .round, lineJoin: .round))
        }
    }
}

/// La corteza del mango: dos muñones donde había hojas, que salen de la rama hacia la punta.
private struct BarkStubs: View {
    let frame: NeuralFrame

    var body: some View {
        Path { path in
            for (base, tip) in [((62.0, 52.0), (70.0, 43.0)), ((108.0, 46.0), (115.0, 37.5))] {
                path.move(to: frame.point(base.0, base.1))
                path.addLine(to: frame.point(tip.0, tip.1))
            }
        }
        .stroke(Palette.ink, style: StrokeStyle(lineWidth: 3.2 * frame.scale, lineCap: .round))
    }
}

// MARK: La hoja de pandano (paso 95d)

/// El historial: una hoja de pandano con el negativo de una herramienta escalonada por cada gancho hecho, como las
/// hojas que usa el cuervo, donde el negativo dura años (Hunt 2000). Los negativos van de izquierda a derecha, hasta
/// siete. Decorativa: el número va en texto al lado.
public struct PandanusLeaf: View {
    let cuts: Int

    public init(cuts: Int) {
        self.cuts = cuts
    }

    public var body: some View {
        let leaf = NeuralArt.pandanusLeaf, cut = NeuralArt.pandanusCut
        let slots = NeuralAnchors.pandanusCutsX
        GeometryReader { proxy in
            let frame = NeuralFrame(canvas: leaf.size, in: CGRect(origin: .zero, size: proxy.size))
            ZStack(alignment: .topLeading) {
                NeuralShape(rings: leaf.layers[0].rings, canvas: leaf.size)
                    .fill(Palette.border)
                ForEach(0..<min(max(cuts, 0), slots.count), id: \.self) { index in
                    NeuralShape(rings: cut.layers[0].rings, canvas: cut.size)
                        .fill(Color.black)
                        .frame(width: cut.size.width * frame.scale, height: cut.size.height * frame.scale)
                        .position(frame.point(slots[index] + cut.size.width / 2,
                                              NeuralAnchors.pandanusCutTop + cut.size.height / 2))
                        .blendMode(.destinationOut)
                }
            }
            .compositingGroup()
        }
        .aspectRatio(leaf.size, contentMode: .fit)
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
            // Se achica con el lugar: en un botón o en una fila entra igual.
            Crow(.peck)
                .frame(maxWidth: 52)
            Capsule()
                .fill(Palette.border)
                .frame(maxWidth: 92)
                .frame(height: 2)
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

/// El gancho chico, del color del texto que lo rodea: el ícono de "Hacé gancho". Sin rosa, así el único rosa de Hoy
/// es el ojo del cuervo del contador.
public struct HookGlyph: View {
    public init() {}

    public var body: some View {
        let art = NeuralArt.forkTool
        NeuralShape(rings: art.layers[0].rings, canvas: art.size)
            .fill(.foreground)
            .aspectRatio(art.size, contentMode: .fit)
            .accessibilityHidden(true)
    }
}
