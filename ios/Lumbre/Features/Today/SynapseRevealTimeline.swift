import LumbreCore
import LumbreDesign
import SwiftUI

// MARK: Coreografía del reveal

/// La línea de tiempo del reveal (design/reveal/README.md, §2 y §3), en segundos desde el toque.
/// Todo sale de un solo reloj, con las curvas exactas de la especificación. Son constantes: nada se lee por cuadro.
enum SynapseRevealTimeline {
    static let baseIgnition = 0.65
    /// El cuervo talla el gancho (paso 95i): lo que tarda de más antes de prender el nudo.
    static let lead = CrowCarving.ignition - baseIgnition
    /// Fin de la coreografía: cruz, toque afuera, escape, anuncio y `spark_revealed`.
    static let duration = 0.9 + lead
    /// La estrella, el `glow-spark`, el háptico y el título.
    static let ignition = baseIgnition + lead
    /// Con Reducir movimiento: el fundido del modal entero.
    static let reducedDuration = 0.2
    /// Después de esto la estrella ya quedó quieta y el reloj se puede parar.
    static let settled = CrowCarving.settled

    enum Curve {
        case fade, enter, reach, impulse, calm

        var unit: UnitCurve {
            switch self {
            case .fade: .bezier(startControlPoint: UnitPoint(x: 0, y: 0), endControlPoint: UnitPoint(x: 0.2, y: 1))
            case .enter: .bezier(startControlPoint: UnitPoint(x: 0.2, y: 0.8), endControlPoint: UnitPoint(x: 0.2, y: 1))
            case .reach: .bezier(startControlPoint: UnitPoint(x: 0.3, y: 0.7), endControlPoint: UnitPoint(x: 0.2, y: 1))
            case .impulse: .bezier(startControlPoint: UnitPoint(x: 0.4, y: 0), endControlPoint: UnitPoint(x: 1, y: 1))
            case .calm: .bezier(startControlPoint: UnitPoint(x: 0.4, y: 0), endControlPoint: UnitPoint(x: 0.2, y: 1))
            }
        }
    }

    /// El resorte de la estrella: llega a 1 a los ~210 ms, pasa un 7 % y vuelve.
    static let ignite = Spring(duration: 0.3, bounce: 0.35)

    /// Progreso de una pista que arranca en `start` y dura `length`, con su curva.
    static func track(_ t: Double, from start: Double, length: Double, _ curve: Curve) -> Double {
        curve.unit.value(at: linear(t, from: start, length: length))
    }

    static func linear(_ t: Double, from start: Double, length: Double) -> Double {
        min(max((t - start) / length, 0), 1)
    }

    static func synapse(at t: Double) -> SynapseProgress {
        guard t < settled else { return .end }
        let impulse = linear(t, from: 0.45, length: 0.2)
        // Aparece en los primeros 40 ms y se apaga en los últimos 40.
        let impulseOpacity = t <= 0.45 || t >= 0.65 ? 0 : min(impulse / 0.2, (1 - impulse) / 0.2, 1)
        let sinceIgnition = max(t - baseIgnition, 0)
        return SynapseProgress(
            enter: track(t, from: 0, length: 0.25, .enter),
            reach: track(t, from: 0.15, length: 0.45, .reach),
            impulse: track(t, from: 0.45, length: 0.2, .impulse),
            impulseOpacity: impulseOpacity,
            star: 0.1 + ignite.value(target: 0.9, time: sinceIgnition),
            starOpacity: linear(t, from: baseIgnition, length: 0.07)
        )
    }
}
