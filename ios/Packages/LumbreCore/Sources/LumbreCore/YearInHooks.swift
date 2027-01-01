import Foundation

/// Tu año en ganchos (flag `year_in_hooks`): los mejores ganchos del año en una pieza grande, para compartir o imprimir.
/// Sin IA: se eligen por lo que hizo la persona con cada uno.
public struct YearInHooks: Hashable, Sendable {
    public let year: Int
    /// Ganchos guardados en el año: con menos de `minimumSaved`, la pieza no se arma.
    public let savedCount: Int
    /// Hasta `maximum`, en el orden en que van en la pieza.
    public let hooks: [YearHook]

    public static let minimumSaved = 3
    public static let maximum = 6

    public init(year: Int, savedCount: Int, hooks: [YearHook]) {
        self.year = year
        self.savedCount = savedCount
        self.hooks = hooks
    }

    public var hasEnough: Bool { savedCount >= Self.minimumSaved && !hooks.isEmpty }

    /// Cuáles van: primero los que picaron ("Sí, hice algo"), después los guardados para un proyecto en la mira y al
    /// final los guardados más recientes. `saved` llega del más reciente al más viejo.
    public static func pick(saved: [Spark], done: Set<Spark.ID>, limit: Int = maximum) -> [YearHook] {
        let picked = saved.filter { done.contains($0.id) }
        let aimed = saved.filter { !done.contains($0.id) && $0.aimedProject != nil }
        let rest = saved.filter { !done.contains($0.id) && $0.aimedProject == nil }
        return (picked + aimed + rest).prefix(limit).map { spark in
            let reason: YearHook.Reason = done.contains(spark.id) ? .picked : spark.aimedProject != nil ? .aimed : .recent
            return YearHook(spark: spark, reason: reason)
        }
    }

    public static func make(year: Int, saved: [Spark], done: Set<Spark.ID>) -> YearInHooks {
        YearInHooks(year: year, savedCount: saved.count, hooks: pick(saved: saved, done: done))
    }

    /// El año que se cuenta: en enero, el que terminó; el resto del año, el que corre.
    public static func year(for date: Date, calendar: Calendar = .current) -> Int {
        let parts = calendar.dateComponents([.year, .month], from: date)
        let year = parts.year ?? 0
        return parts.month == 1 ? year - 1 : year
    }

    /// En Hoy se ofrece del 15 de diciembre al 31 de enero, una vez.
    public static func isSeason(_ date: Date, calendar: Calendar = .current) -> Bool {
        let parts = calendar.dateComponents([.month, .day], from: date)
        return parts.month == 1 || (parts.month == 12 && (parts.day ?? 0) >= 15)
    }

    /// Del 1 de enero del año al 1 de enero del siguiente, en el huso de la persona.
    public static func bounds(of year: Int, calendar: Calendar = .current) -> (start: Date, end: Date)? {
        guard let start = calendar.date(from: DateComponents(year: year, month: 1, day: 1)),
              let end = calendar.date(from: DateComponents(year: year + 1, month: 1, day: 1)) else { return nil }
        return (start, end)
    }
}

/// Un gancho de la pieza: lo justo para dibujarlo, sin el cuerpo entero de los hallazgos.
public struct YearHook: Hashable, Sendable, Identifiable {
    public enum Reason: String, Sendable {
        /// "Sí, hice algo".
        case picked
        /// Guardado para un proyecto en la mira.
        case aimed
        case recent
    }

    public let id: Spark.ID
    public let title: String
    public let body: String
    public let conceptA: String
    public let conceptB: String
    public let reason: Reason

    public init(id: Spark.ID = UUID(), title: String, body: String, conceptA: String, conceptB: String, reason: Reason) {
        self.id = id
        self.title = title
        self.body = body
        self.conceptA = conceptA
        self.conceptB = conceptB
        self.reason = reason
    }

    public init(spark: Spark, reason: Reason) {
        self.init(id: spark.id, title: spark.title, body: spark.body, conceptA: spark.conceptA.title,
                  conceptB: spark.conceptB.title, reason: reason)
    }
}
