import LumbreCore
import LumbreDesign
import SwiftUI

/// Wordmark: "Lumbre" en Fraunces seguido de un punto `spark`. El punto es parte de la marca.
struct Wordmark: View {
    var style: DisplayStyle = .sparkHero
    /// Sin el rosa, para las pantallas donde el rosa ya está en otro lado (la bienvenida: el nudo del ejemplo).
    var showsSpark = true

    var body: some View {
        HStack(alignment: .lastTextBaseline, spacing: 2) {
            Text(verbatim: "Lumbre")
                .lumbreDisplay(style)
                .foregroundStyle(Palette.ink)
            Circle()
                .fill(showsSpark ? Palette.spark : Palette.ink)
                .frame(width: dotSize, height: dotSize)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: "Lumbre"))
        .accessibilityAddTraits(.isHeader)
    }

    @ScaledMetric(relativeTo: .largeTitle) private var dotSize: CGFloat = 8
}

/// Ícono de sección (las pestañas y las secciones): Hoy es la cabeza del cuervo, Colección tres ramitas (tus
/// hallazgos) y Proyectos la herramienta escalonada (paso 95d: "gancho" nombra a la idea del día).
struct SectionIcon: View {
    enum Kind {
        case today, network, circuit

        var asset: String {
            switch self {
            case .today: "tab-cuervo"
            case .network: "tab-ramitas"
            case .circuit: "tab-escalonada"
            }
        }
    }

    let kind: Kind

    init(_ kind: Kind) {
        self.kind = kind
    }

    var body: some View {
        Image(kind.asset)
    }
}

/// Links legales. URLs provisorias hasta que estén publicadas.
enum LegalLinks {
    static let privacy = URL(string: "https://lumbre.app/privacidad")!
    static let terms = URL(string: "https://lumbre.app/terminos")!
}

#if DEBUG
#Preview("Wordmark") {
    Wordmark()
        .padding()
        .background(Palette.bg)
        .preferredColorScheme(.light)
}
#endif
