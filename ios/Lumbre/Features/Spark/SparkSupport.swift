import LumbreCore
import LumbreDesign
import SwiftUI
import UniformTypeIdentifiers

/// Destinos que se apilan desde Hoy, Proyectos o el detalle: una chispa o su planificador.
enum SparkRoute: Hashable {
    case detail(Spark.ID)
    /// `entry` es el de `planner_opened`: `spark_detail` o `project`.
    case planner(Spark.ID, entry: String)
}

extension View {
    /// Registra los destinos de chispa en el `NavigationStack` que la contiene.
    func sparkDestinations() -> some View {
        navigationDestination(for: SparkRoute.self) { route in
            Group {
                switch route {
                case .detail(let id): SparkDetailView(sparkID: id)
                case .planner(let id, let entry): PlannerView(sparkID: id, entry: entry)
                }
            }
            .brandBackButton()
        }
    }
}

extension SparkSide {
    init(_ concept: Concept) {
        self.init(category: concept.categoryName, categorySymbol: concept.categorySymbol, title: concept.title)
    }
}

extension SparkFeedback {
    var label: LocalizedStringKey {
        switch self {
        case .obvious: "Es demasiado obvio"
        case .tooFar: "No tienen nada que ver entre sí"
        case .irrelevant: "No es lo que busco"
        case .alreadyHad: "Ya se me había ocurrido"
        }
    }
}

extension ReportReason {
    var label: LocalizedStringKey {
        switch self {
        case .offensive: "Es ofensivo"
        case .dangerous: "Es peligroso"
        case .wrong: "Dice algo falso"
        case .other: "Otro motivo"
        }
    }
}

extension Spark {
    /// "Guardado en “Canal de YouTube”", "Guardado", "No te sirvió" o la fecha.
    var statusLine: Text {
        switch status {
        case .saved:
            if let projectName { return Text("Guardado en “\(projectName)”") }
            return Text("Guardado")
        case .discarded:
            return Text("Marcaste que no te sirve")
        case .pending, .revealed:
            return Text(scheduledFor ?? createdAt, format: .relative(presentation: .named))
        }
    }

    var statusSymbol: String {
        switch status {
        case .saved: "bookmark.fill"
        case .discarded: "hand.thumbsdown"
        case .pending, .revealed: "sparkles"
        }
    }

    /// Lo que lee VoiceOver: la chispa como una unidad.
    var accessibilitySummary: String {
        String(localized: "Gancho: \(title). \(body) Combina \(conceptA.title), de \(conceptA.categoryName), con \(conceptB.title), de \(conceptB.categoryName).")
    }
}

/// "Se recarga mañana a las 8:00".
func refillText(_ date: Date) -> Text {
    let time = date.formatted(date: .omitted, time: .shortened)
    if Calendar.current.isDateInToday(date) {
        return Text("Se recarga hoy a las \(time)")
    } else if Calendar.current.isDateInTomorrow(date) {
        return Text("Se recarga mañana a las \(time)")
    }
    return Text("Se recarga el \(date, format: .dateTime.weekday(.wide)) a las \(time)")
}

// MARK: - Export a Markdown

extension UTType {
    static let lumbreMarkdown = UTType("net.daringfireball.markdown") ?? UTType(filenameExtension: "md", conformingTo: .plainText) ?? .plainText
}

/// Un `.md` para la hoja de compartir. Cuenta `markdown_exported` cuando el destino lo pide.
struct MarkdownDocument: Transferable {
    let title: String
    let text: String
    /// `spark` o `project`.
    let object: String

    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(exportedContentType: .lumbreMarkdown) { document in
            let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            let url = folder.appending(path: document.filename)
            try Data(document.text.utf8).write(to: url, options: .atomic)
            Analytics.track(.markdownExported(object: document.object))
            return SentTransferredFile(url)
        }
    }

    var filename: String {
        let forbidden = CharacterSet(charactersIn: "/\\:?%*|\"<>")
        let clean = title.components(separatedBy: forbidden).joined(separator: " ")
            .split(whereSeparator: \.isWhitespace).joined(separator: " ")
        return (clean.isEmpty ? "Lumbre" : String(clean.prefix(80))) + ".md"
    }

    static func spark(_ spark: Spark) -> MarkdownDocument {
        MarkdownDocument(title: spark.title, text: MarkdownExport.spark(spark).joined(separator: "\n"), object: "spark")
    }
}

// MARK: - Avisos

/// Confirmación breve debajo de una acción ("Gancho guardado"). Siempre con ícono y palabra.
/// Aviso con una animación del mundo del cuervo en lugar del ícono (paso 95e, flag `crow_motion`).
struct MotionNotice<Art: View>: View {
    let text: LocalizedStringKey
    @ViewBuilder let art: () -> Art

    var body: some View {
        HStack(spacing: Space.s2) {
            art()
            Text(text)
                .font(.footnote.weight(.medium))
                .foregroundStyle(Palette.ink)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .transition(.opacity)
    }
}

struct ActionNotice: View {
    let text: LocalizedStringKey
    var symbol = "checkmark.circle.fill"
    var color = Palette.success
    @Environment(\.brandButtons) private var brandButtons

    var body: some View {
        Group {
            // Con los botones de la marca (paso 95l), lo que salió bien lleva el gancho en tinta, no el tilde verde.
            if brandButtons && symbol == "checkmark.circle.fill" {
                Label { Text(text) } icon: { BrandIcon(.hook, system: symbol) }
                    .foregroundStyle(Palette.ink)
            } else {
                Label(text, systemImage: symbol)
                    .foregroundStyle(color)
            }
        }
        .font(.footnote.weight(.medium))
        .frame(maxWidth: .infinity, alignment: .leading)
        .transition(.opacity)
    }
}
