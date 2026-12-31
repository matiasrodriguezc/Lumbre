import Foundation

/// Resumen semanal (paso 102, flag `weekly_summary`): las chispas guardadas en la semana, cada una con las cuatro
/// preguntas del oficio, y cuál conviene seguir, con razones y sin puntajes. Llega el domingo y se ve hasta el sábado
/// (`POST /weekly-summary`).
public struct WeeklySummary: Hashable, Sendable, Identifiable {
    public let id: UUID
    /// El domingo que cierra la semana (yyyy-MM-dd, en la zona del usuario).
    public let weekOf: String
    /// De 2 a 7, de la más reciente a la más vieja. Solo las que siguen guardadas.
    public let sparks: [Item]
    public let recommendation: Recommendation
    /// El gancho que la persona eligió antes de ver la recomendación ("¿Con cuál seguirías vos?", auditoría P7).
    public var chosenSparkID: Spark.ID?
    public let createdAt: Date

    public struct Item: Hashable, Sendable, Identifiable {
        public var id: Spark.ID { sparkID }
        public let sparkID: Spark.ID
        public let title: String
        /// ¿Hay insight o es una observación?
        public let insight: String
        /// ¿Es una idea o una ejecución?
        public let idea: String
        /// ¿Da para muchas piezas?
        public let pieces: String
        /// ¿Se distingue de lo que ya existe?
        public let distinct: String

        public init(sparkID: Spark.ID, title: String, insight: String, idea: String, pieces: String, distinct: String) {
            self.sparkID = sparkID
            self.title = title
            self.insight = insight
            self.idea = idea
            self.pieces = pieces
            self.distinct = distinct
        }
    }

    public struct Recommendation: Hashable, Sendable {
        public let sparkID: Spark.ID
        /// De 2 a 3, una oración cada una.
        public let reasons: [String]

        public init(sparkID: Spark.ID, reasons: [String]) {
            self.sparkID = sparkID
            self.reasons = reasons
        }
    }

    public init(id: UUID = UUID(), weekOf: String, sparks: [Item], recommendation: Recommendation, chosenSparkID: Spark.ID? = nil,
                createdAt: Date = .now) {
        self.id = id
        self.weekOf = weekOf
        self.sparks = sparks
        self.recommendation = recommendation
        self.chosenSparkID = chosenSparkID
        self.createdAt = createdAt
    }

    /// La chispa recomendada.
    public var recommended: Item? { sparks.first { $0.sparkID == recommendation.sparkID } }
    /// La que eligió la persona, si eligió.
    public var chosen: Item? { chosenSparkID.flatMap { id in sparks.first { $0.sparkID == id } } }
}

/// Seguimiento de una idea con plan (paso 102): "¿hiciste algo con esto?" a los 7 y a los 21 días.
public struct IdeaFollowup: Hashable, Sendable, Identifiable {
    public let id: UUID
    public let sparkID: Spark.ID
    public let sparkTitle: String
    /// 1 (a los 7 días) o 2 (a los 21).
    public let attempt: Int

    public init(id: UUID = UUID(), sparkID: Spark.ID, sparkTitle: String, attempt: Int) {
        self.id = id
        self.sparkID = sparkID
        self.sparkTitle = sparkTitle
        self.attempt = attempt
    }
}

/// La respuesta al seguimiento. "Sí" y "La dejo" cierran la idea; "Todavía no" deja la pregunta de los 21 días.
public enum FollowupAnswer: String, Sendable, CaseIterable {
    case done
    case notYet = "not_yet"
    case dropped

    /// ¿Cierra la idea (no vuelve a preguntar)?
    public var closesIdea: Bool { self != .notYet }
}

/// Por qué deja la idea (auditoría P8): después de "La dejo", "¿Por qué?".
public enum FollowupReason: String, Sendable, CaseIterable, Identifiable {
    case noTime = "no_time"
    case lostInterest = "lost_interest"
    case tooBig = "too_big"
    case foundBetter = "found_better"
    case other

    public var id: String { rawValue }
}

/// Lo que la persona anotó en un seguimiento ("¿Qué pasó?" o "¿Por qué?"), para sus principios.
public struct FollowupNote: Hashable, Sendable, Identifiable {
    public var id: String { "\(sparkTitle)|\(answer.rawValue)|\(note ?? "")|\(reason?.rawValue ?? "")" }
    public let sparkTitle: String
    public let answer: FollowupAnswer
    public let note: String?
    public let reason: FollowupReason?

    public init(sparkTitle: String, answer: FollowupAnswer, note: String?, reason: FollowupReason?) {
        self.sparkTitle = sparkTitle
        self.answer = answer
        self.note = note
        self.reason = reason
    }

    /// Hasta 280 caracteres, sin espacios de más. Vacío es nil.
    public static let noteLimit = 280

    public static func clean(_ text: String) -> String? {
        let collapsed = text.split(whereSeparator: \.isWhitespace).joined(separator: " ")
        return collapsed.isEmpty ? nil : String(collapsed.prefix(noteLimit))
    }
}

/// Una palabra que se repite en lo que te gustó al guardar (auditoría P11, `rpc/taste_echo`).
public struct TasteTerm: Hashable, Sendable, Identifiable {
    public var id: String { term }
    public let term: String
    /// En cuántos hallazgos aparece.
    public let mentions: Int

    public init(term: String, mentions: Int) {
        self.term = term
        self.mentions = mentions
    }
}

// MARK: - DTO

/// Respuesta de `POST /weekly-summary`.
struct WeeklyEnvelopeDTO: Decodable, Sendable {
    let summary: WeeklySummaryDTO?
}

struct WeeklySummaryDTO: Decodable, Sendable {
    struct Item: Decodable, Sendable {
        let sparkId: UUID
        let title: String
        let insight: String
        let idea: String
        let pieces: String
        let distinct: String
    }

    struct Recommendation: Decodable, Sendable {
        let sparkId: UUID
        let reasons: [String]
    }

    let id: UUID
    let weekOf: String
    let sparks: [Item]
    let recommendation: Recommendation
    let chosenSparkId: UUID?
    let createdAt: Date

    /// nil si no trae lo que la app puede mostrar: al menos 2 chispas, la recomendada entre ellas y 2 razones.
    var model: WeeklySummary? {
        let items = sparks.map {
            WeeklySummary.Item(sparkID: $0.sparkId, title: $0.title, insight: $0.insight, idea: $0.idea, pieces: $0.pieces, distinct: $0.distinct)
        }
        guard items.count >= 2, items.contains(where: { $0.sparkID == recommendation.sparkId }), recommendation.reasons.count >= 2 else { return nil }
        return WeeklySummary(id: id, weekOf: weekOf, sparks: items,
                             recommendation: .init(sparkID: recommendation.sparkId, reasons: Array(recommendation.reasons.prefix(3))),
                             chosenSparkID: items.contains { $0.sparkID == chosenSparkId } ? chosenSparkId : nil,
                             createdAt: createdAt)
    }
}

/// Fila de `rpc/pending_followup`.
struct IdeaFollowupDTO: Decodable, Sendable {
    let id: UUID
    let sparkId: UUID
    let sparkTitle: String
    let attempt: Int

    var model: IdeaFollowup { IdeaFollowup(id: id, sparkID: sparkId, sparkTitle: sparkTitle, attempt: attempt) }
}

struct AnswerFollowupParams: Encodable, Sendable {
    let p_id: UUID
    let p_answer: String
}

struct AnnotateFollowupParams: Encodable, Sendable {
    let p_id: UUID
    let p_note: String?
    let p_reason: String?
}

struct ChooseWeeklySparkParams: Encodable, Sendable {
    let p_summary: UUID
    let p_spark: UUID
}

/// Fila de `rpc/followup_notes`.
struct FollowupNoteDTO: Decodable, Sendable {
    let sparkTitle: String
    let answer: String
    let note: String?
    let reason: String?

    var model: FollowupNote? {
        guard let answer = FollowupAnswer(rawValue: answer) else { return nil }
        return FollowupNote(sparkTitle: sparkTitle, answer: answer, note: note, reason: reason.flatMap(FollowupReason.init(rawValue:)))
    }
}

/// Fila de `rpc/taste_echo`.
struct TasteTermDTO: Decodable, Sendable {
    let term: String
    let mentions: Int
}

// MARK: - Mock

#if DEBUG
extension MockData {
    /// Con las chispas guardadas del mock (al menos 2), un resumen de plantilla: recomienda la más reciente.
    static func weeklySummary(saved: [Spark], principles: [String]) -> WeeklySummary? {
        let sparks = Array(saved.prefix(7))
        guard sparks.count >= 2, let first = sparks.first else { return nil }
        let english = Locale.current.language.languageCode?.identifier == "en"
        let items = sparks.map { spark in
            WeeklySummary.Item(
                sparkID: spark.id, title: spark.title,
                insight: english ? "Check whether it names something people feel and nobody says, or only describes it."
                    : "Fijate si nombra algo que la gente siente y nadie dice, o solo lo describe.",
                idea: english ? "It fits in one sentence and works in more than one format: it's an idea."
                    : "Entra en una frase y funciona en más de un formato: es una idea.",
                pieces: english ? "A pilot episode, an interactive map and a guided walk." : "Un episodio piloto, un mapa interactivo y una caminata guiada.",
                distinct: english ? "It could be mistaken for a history podcast, but it goes layer by layer."
                    : "Se puede confundir con un podcast de historia, pero va por capas."
            )
        }
        let firstReason = principles.first.map { english ? "It fits your principle \"\($0)\"." : "Va con tu principio «\($0)»." }
            ?? (english ? "It's the most recent one: it's still fresh." : "Es el más reciente: todavía lo tenés fresco.")
        let reasons = [firstReason, english ? "It gives you the most pieces to try this week." : "Es el que más piezas te da para probar esta semana."]
        // El domingo de esta semana (o hoy si es domingo).
        let calendar = Calendar(identifier: .gregorian)
        let sunday = calendar.date(byAdding: .day, value: -(calendar.component(.weekday, from: .now) - 1), to: .now) ?? .now
        let formatter = DateFormatter()
        formatter.calendar = calendar
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return WeeklySummary(id: UUID(uuidString: "C0000000-0000-4000-8000-000000000001")!, weekOf: formatter.string(from: sunday),
                             sparks: items, recommendation: .init(sparkID: first.id, reasons: reasons),
                             createdAt: calendar.startOfDay(for: sunday))
    }
}
#endif
