import SwiftUI

// El movimiento del cuervo (paso 95e): la pluma. Las reglas están en CrowMotion.swift.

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
