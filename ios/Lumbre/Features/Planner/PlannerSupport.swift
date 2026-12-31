import LumbreCore
import LumbreDesign
import SwiftUI

// Piezas del planificador: textos de los atajos, el paso a paso de los cuartos y el búfer del stream.

extension PlannerPreset {
    var label: String {
        switch self {
        case .smallestTest: String(localized: "La prueba más chica")
        case .whoToAsk: String(localized: "¿A quién se la mostrarías?")
        case .hardQuestion: String(localized: "Una pregunta difícil")
        }
    }

    /// Mensaje predefinido que manda el atajo.
    var prompt: String {
        switch self {
        case .smallestTest: String(localized: "¿Cuál es la prueba más chica que puedo hacer esta semana para saber si esta idea funciona?")
        case .whoToAsk: String(localized: "¿A quién le mostrarías esta idea primero, y qué le preguntarías?")
        case .hardQuestion: String(localized: "Haceme la pregunta más difícil sobre esta idea, sin darme tu veredicto.")
        }
    }
}

/// Los pasos del método colgados de un axón: los hechos en negro, el actual es una neurona con el núcleo rosa.
/// Con el método v3 son cinco: suma "Tu opinión" antes del Crítico.
struct RoomStepper: View {
    let current: PlannerRoom?
    let rooms: [PlannerRoom]
    @Environment(\.accessibilityReduceMotion) var reduceMotion

    var body: some View {
        let index = current.flatMap { rooms.firstIndex(of: $0) }
        HStack(alignment: .top, spacing: 0) {
            ForEach(Array(rooms.enumerated()), id: \.offset) { i, room in
                VStack(spacing: Space.s1) {
                    ZStack {
                        if i == index {
                            // El contador parpadea cuando llega la síntesis: el plan está listo (paso 95f).
                            CrowCounter(isAwake: true, blinks: i == rooms.count - 1, trigger: i)
                                .frame(width: 30, height: 30)
                        } else if i == index {
                            MiniNeuron(isLit: true).frame(width: 30, height: 30)
                        } else if (index ?? -1) > i {
                            // Los pasos hechos suben como escalones de la herramienta.
                            RoundedRectangle(cornerRadius: 2)
                                .fill(Palette.ink)
                                .frame(width: 16, height: 6 + CGFloat(i) * 5)
                                .transition(.scale(scale: 0.2, anchor: .bottom).combined(with: .opacity))
                        } else {
                            Circle()
                                .fill((index ?? -1) > i ? Palette.ink : Palette.border)
                                .frame(width: 12, height: 12)
                        }
                    }
                    .frame(height: 30, alignment: .bottom)
                    Text(room.title)
                        .font(.caption.weight(i == index ? .semibold : .regular))
                        .foregroundStyle(i == index ? Palette.ink : Palette.inkMuted)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .background(alignment: .top) {
            Rectangle()
                .fill(Palette.border)
                .frame(height: 2)
                .padding(.horizontal, Space.s10)
                // Con escalones, la línea es el piso donde se apoyan.
                .padding(.top, 27)
        }
        .animation(!reduceMotion ? .spring(duration: 0.45, bounce: 0.3) : nil, value: index)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(current.map { Text("Cuarto actual: \($0.title)") } ?? Text("El método todavía no arrancó"))
    }
}

extension PlannerLens {
    var title: String {
        switch self {
        case .businessModel: String(localized: "Modelo de negocio")
        case .plot: String(localized: "Trama")
        case .post: String(localized: "Post")
        case .threePlaces: String(localized: "Probarla en 3 lugares")
        case .pitch: String(localized: "Presentarla")
        }
    }

    /// Mensaje que manda la lente (el formato lo pide el servidor con `lens`, no este texto).
    var prompt: String {
        switch self {
        case .businessModel: String(localized: "Convertí este gancho en un modelo de negocio.")
        case .plot: String(localized: "Convertí este gancho en una trama.")
        case .post: String(localized: "Convertí este gancho en un post.")
        case .threePlaces: String(localized: "Probá este gancho en tres lugares distintos.")
        case .pitch: String(localized: "Ayudame a presentar este gancho.")
        }
    }
}

extension PlannerRoom {
    var title: String {
        switch self {
        case .dreamer: String(localized: "Soñador")
        case .realist: String(localized: "Realista")
        case .instinct: String(localized: "Tu opinión")
        case .critic: String(localized: "Crítico")
        case .plan: String(localized: "Plan")
        }
    }
}

/// Lo que llegó del stream del planificador y todavía no se mostró entero.
@MainActor
final class StreamBuffer {
    var text = ""
    var isDone = false

    /// Hasta dónde mostrar: el final de la próxima palabra, con el espacio que la sigue.
    static func nextWordEnd(in text: String, after shown: Int) -> Int {
        let chars = Array(text)
        var i = shown
        while i < chars.count, chars[i].isWhitespace { i += 1 }
        while i < chars.count, !chars[i].isWhitespace { i += 1 }
        return i
    }

    /// Pausa entre palabras: el ritmo de alguien que escribe, más rápido si quedó mucho por mostrar.
    static func pause(backlog: Int) -> Int {
        switch backlog {
        case ..<40: 45
        case ..<160: 28
        case ..<480: 14
        default: 6
        }
    }
}
