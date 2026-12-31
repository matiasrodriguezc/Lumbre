import SwiftUI

// El movimiento del cuervo (paso 95e): las herramientas, las ramitas y la hoja de pandano. Las reglas están en
// CrowMotion.swift.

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
