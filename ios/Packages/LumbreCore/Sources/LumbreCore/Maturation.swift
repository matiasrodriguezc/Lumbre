import Foundation

/// El tiempo como ingrediente (flag `time_ingredient`): cuánto maduró un hallazgo en la Colección. Una idea vieja que se
/// cruza con una nueva es parte del oficio (docs/diseno-app.md): se dice tal cual, sin apuro.
public enum Maturation {
    /// Cuánto lleva guardado, en meses o años enteros. Hasta los dos años se dice en meses ("14 meses" se siente más
    /// que "1 año").
    public enum Age: Hashable, Sendable {
        case months(Int)
        case years(Int)
    }

    /// Desde acá se muestra en la fila de la Colección (unos tres meses).
    public static let rowThresholdDays = 90
    /// Un gancho "esperó" si cruza un hallazgo de seis meses o más con uno de dos meses o menos (al momento del gancho).
    public static let oldDays = 180
    public static let recentDays = 60

    /// Meses enteros entre `saved` y `now`. Nil si todavía no cumplió un mes.
    public static func age(of saved: Date, now: Date = .now, calendar: Calendar = .current) -> Age? {
        let months = calendar.dateComponents([.month], from: saved, to: now).month ?? 0
        guard months >= 1 else { return nil }
        return months >= 24 ? .years(months / 12) : .months(months)
    }

    /// Para la fila de la Colección: solo los que ya maduraron un rato (más de ~3 meses).
    public static func rowAge(of saved: Date, now: Date = .now, calendar: Calendar = .current) -> Age? {
        guard days(from: saved, to: now, calendar: calendar) >= rowThresholdDays else { return nil }
        return age(of: saved, now: now, calendar: calendar)
    }

    /// "Esta ramita esperó 14 meses": si el gancho cruzó uno viejo con uno reciente, cuánto esperó el viejo hasta el
    /// gancho. Nil si los dos son de la misma época.
    public static func waited(_ spark: Spark, calendar: Calendar = .current) -> (concept: Concept, age: Age)? {
        let at = spark.createdAt
        let pair = [spark.conceptA, spark.conceptB].sorted { $0.createdAt < $1.createdAt }
        let old = pair[0], recent = pair[1]
        guard days(from: old.createdAt, to: at, calendar: calendar) >= oldDays,
              days(from: recent.createdAt, to: at, calendar: calendar) <= recentDays,
              let age = age(of: old.createdAt, now: at, calendar: calendar) else { return nil }
        return (old, age)
    }

    static func days(from: Date, to: Date, calendar: Calendar) -> Int {
        calendar.dateComponents([.day], from: from, to: to).day ?? 0
    }
}
