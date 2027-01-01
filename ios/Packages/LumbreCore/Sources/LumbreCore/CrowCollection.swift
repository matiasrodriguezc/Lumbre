import Foundation

/// Lo que juntó el cuervo (flag `crow_collection`): seis hallazgos curados por mes, de arte, ciencia, diseño,
/// naturaleza y cultura (`crow_collections`). No salen de la IA ni del usuario: los escribimos nosotros, y cada uno se
/// puede guardar en la Colección con su título, su tesis, su principio y su campo como categoría.
public struct CrowCollection: Hashable, Sendable, Identifiable {
    /// El primer día del mes, como lo guarda la base (`2027-01-01`).
    public let month: String
    /// `es` o `en`: va en el pedido al guardar uno.
    public let locale: String
    public let finds: [CrowFind]
    /// Curadores invitados (flag `guest_curators`): si este mes los eligió alguien de afuera. Nil: los eligió el cuervo.
    public let curator: CrowCurator?

    /// `2027-01`: una vez por mes en Hoy se recuerda con esto.
    public var id: String { String(month.prefix(7)) }

    public init(month: String, locale: String = CrowCollection.locale, finds: [CrowFind], curator: CrowCurator? = nil) {
        self.month = month
        self.locale = locale
        self.finds = finds
        self.curator = curator
    }

    /// Cada colección es un drop: se guarda durante su mes; después queda para leer. El servidor lo hace cumplir
    /// (`crow_collection_closed`).
    public func isOpen(on date: Date = .now, calendar: Calendar = .current) -> Bool {
        month == Self.monthKey(for: date, calendar: calendar)
    }

    /// Lo que va en el pedido de captura para guardar el hallazgo `index`.
    public func reference(to index: Int) -> CrowFindRef {
        CrowFindRef(month: month, locale: locale, index: index)
    }

    /// El mes como fecha (el día 1, a mediodía para que ningún huso lo corra de mes).
    public var date: Date? {
        let parts = month.split(separator: "-").compactMap { Int($0) }
        guard parts.count >= 2 else { return nil }
        var components = DateComponents(year: parts[0], month: parts[1], day: 1, hour: 12)
        components.calendar = Calendar(identifier: .gregorian)
        return components.date
    }

    /// El primer día del mes de `date` en el formato de la base: lo que la app pide (`month <= esto`).
    public static func monthKey(for date: Date, calendar: Calendar = .current) -> String {
        let parts = calendar.dateComponents([.year, .month], from: date)
        return String(format: "%04d-%02d-01", parts.year ?? 0, parts.month ?? 1)
    }

    /// Idioma de la colección: inglés si la app está en inglés; si no, español.
    public static var locale: String {
        Locale.current.language.languageCode?.identifier == "en" ? "en" : "es"
    }
}

/// Quien eligió los seis de un mes, cuando no fue el cuervo: su nombre y una línea en su voz.
public struct CrowCurator: Hashable, Sendable {
    public let name: String
    public let note: String

    /// Nil si falta alguno de los dos o vienen vacíos (la base exige los dos juntos; acá tampoco se muestra a medias).
    public init?(name: String?, note: String?) {
        let name = name?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let note = note?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        guard !name.isEmpty, !note.isEmpty else { return nil }
        self.name = name
        self.note = note
    }
}

/// Un hallazgo curado.
public struct CrowFind: Hashable, Sendable, Identifiable {
    public let title: String
    public let thesis: String
    /// El principio de fondo: va al hallazgo al guardarlo, para el emparejamiento.
    public let principle: String
    /// Arte, Ciencia, Naturaleza…: al guardar es la categoría.
    public let field: String
    /// Autor, obra o lugar, si lo hay.
    public let source: String?

    public var id: String { title }

    public init(title: String, thesis: String, principle: String, field: String, source: String? = nil) {
        self.title = title
        self.thesis = thesis
        self.principle = principle
        self.field = field
        self.source = source
    }
}

/// Un hallazgo de una colección en el pedido de captura (`crow_find`): el servidor lo guarda tal como está en la base
/// y solo si la colección es la del mes.
public struct CrowFindRef: Codable, Hashable, Sendable {
    public let month: String
    public let locale: String
    public let index: Int

    public init(month: String, locale: String, index: Int) {
        self.month = month
        self.locale = locale
        self.index = index
    }
}

/// Fila de `crow_collections`.
struct CrowCollectionDTO: Decodable, Sendable {
    struct Item: Decodable, Sendable {
        let title: String
        let thesis: String
        let principle: String
        let field: String
        let source: String?
    }

    let month: String
    let items: [Item]
    /// Curadores invitados: opcionales (la base sin migrar no los trae).
    var curatorName: String?
    var curatorNote: String?

    func model(locale: String) -> CrowCollection {
        CrowCollection(month: month, locale: locale, finds: items.map {
            CrowFind(title: $0.title, thesis: $0.thesis, principle: $0.principle, field: $0.field, source: $0.source)
        }, curator: CrowCurator(name: curatorName, note: curatorNote))
    }
}
