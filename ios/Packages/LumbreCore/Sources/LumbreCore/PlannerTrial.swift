import Foundation

/// Prueba del planificador en free (paso 103): un hilo de unos 10 mensajes, una sola vez, atado a la primera chispa
/// que se planifica. Para Pro no existe (la API devuelve nil).
public struct PlannerTrial: Hashable, Sendable {
    /// La chispa con la que se usó la prueba, o nil si todavía no se usó.
    public let sparkID: Spark.ID?
    public let sparkTitle: String?
    public let remaining: Int
    public let total: Int

    public init(sparkID: Spark.ID?, sparkTitle: String?, remaining: Int, total: Int) {
        self.sparkID = sparkID
        self.sparkTitle = sparkTitle
        self.remaining = remaining
        self.total = total
    }

    /// Todavía no se usó con ninguna chispa.
    public var isUnused: Bool { sparkID == nil }

    /// La chispa puede abrir el planificador con la prueba: si no se usó todavía, o si es la misma chispa.
    /// Si es la misma y no quedan mensajes, el hilo se puede leer pero no seguir.
    public func covers(_ sparkID: Spark.ID) -> Bool {
        self.sparkID == nil || self.sparkID == sparkID
    }

    public var isExhausted: Bool { remaining <= 0 }

    /// La misma prueba después de mandar un mensaje con esta chispa.
    public func consumed(by sparkID: Spark.ID) -> PlannerTrial {
        PlannerTrial(sparkID: self.sparkID ?? sparkID, sparkTitle: sparkTitle, remaining: max(0, remaining - 1), total: total)
    }
}

struct PlannerTrialDTO: Decodable {
    let spark_id: UUID?
    let spark_title: String?
    let remaining: Int
    let total: Int

    var model: PlannerTrial {
        PlannerTrial(sparkID: spark_id, sparkTitle: spark_title, remaining: remaining, total: total)
    }
}
