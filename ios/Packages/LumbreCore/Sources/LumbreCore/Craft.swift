import Foundation

/// El oficio, por niveles (flag `craft_levels`): lecciones cortas sobre el oficio de las ideas que se abren haciendo,
/// no con el tiempo. Como los cuervos jóvenes, que pasan su primer año junto a los padres y tardan más de un año en
/// hacer herramientas como un adulto, probando cerca de ellos (Holzhaider, Hunt y Gray 2010). No se dice que los padres
/// enseñan: eso no está demostrado.
///
/// Acá viven las reglas (qué abre cada lección y en qué orden); el texto de cada lección está en la app, en el catálogo.

/// Lo que la persona ya hizo, contado sin IA (`craft_progress()`).
public struct CraftProgress: Hashable, Sendable, Codable {
    public var discoveries: Int
    /// Ganchos que ya abrió: todo lo que no sigue pendiente.
    public var hooksOpened: Int
    public var hooksSaved: Int
    /// Soltados con "No me sirve".
    public var hooksLetGo: Int
    /// Ideas con plan: ganchos guardados con al menos una respuesta del planificador.
    public var plannedIdeas: Int
    /// "¡Picó!": ideas con las que contó que hizo algo.
    public var picks: Int
    public var principles: Int

    public init(discoveries: Int = 0, hooksOpened: Int = 0, hooksSaved: Int = 0, hooksLetGo: Int = 0, plannedIdeas: Int = 0,
                picks: Int = 0, principles: Int = 0) {
        self.discoveries = discoveries
        self.hooksOpened = hooksOpened
        self.hooksSaved = hooksSaved
        self.hooksLetGo = hooksLetGo
        self.plannedIdeas = plannedIdeas
        self.picks = picks
        self.principles = principles
    }

    public static let empty = CraftProgress()
}

/// Qué hay que haber hecho para que se abra una lección.
public enum CraftRequirement: Hashable, Sendable {
    case none
    case discoveries(Int)
    case hooksOpened(Int)
    case hooksSaved(Int)
    case hooksLetGo(Int)
    case plannedIdeas(Int)
    case picks(Int)

    /// Cuánto pide y cuánto lleva.
    public func count(in progress: CraftProgress) -> (done: Int, needed: Int) {
        switch self {
        case .none: (0, 0)
        case .discoveries(let n): (progress.discoveries, n)
        case .hooksOpened(let n): (progress.hooksOpened, n)
        case .hooksSaved(let n): (progress.hooksSaved, n)
        case .hooksLetGo(let n): (progress.hooksLetGo, n)
        case .plannedIdeas(let n): (progress.plannedIdeas, n)
        case .picks(let n): (progress.picks, n)
        }
    }

    public func isMet(by progress: CraftProgress) -> Bool {
        let (done, needed) = count(in: progress)
        return done >= needed
    }

    /// Cuánto falta (0 si ya está).
    public func remaining(in progress: CraftProgress) -> Int {
        let (done, needed) = count(in: progress)
        return max(needed - done, 0)
    }
}

/// Dónde se hace el ejercicio de una lección: el botón de la lección lleva ahí.
public enum CraftPlace: String, Hashable, Sendable {
    /// La hoja de Capturar.
    case capture
    /// La Colección.
    case collection
    /// Hoy.
    case today
    /// El planificador del último gancho guardado (o Hoy si no hay ninguno).
    case planner
    /// El editor de principios.
    case principles
}

/// Los tres niveles: juntar, probar y elegir.
public enum CraftLevel: Int, CaseIterable, Hashable, Sendable, Comparable {
    case gather = 1
    case test = 2
    case choose = 3

    public static func < (lhs: CraftLevel, rhs: CraftLevel) -> Bool { lhs.rawValue < rhs.rawValue }
}

/// Una lección. El id es estable entre idiomas y va a analytics.
public enum CraftLesson: String, CaseIterable, Hashable, Sendable, Identifiable {
    case rawMaterial = "raw_material"
    case principle
    case distantFields = "distant_fields"
    case incubation
    case ideaFirst = "idea_first"
    case smallestTest = "smallest_test"
    case taste
    case critique
    case letGo = "let_go"
    case ownPrinciples = "own_principles"

    public var id: String { rawValue }

    /// 1 a 10, en el orden del camino.
    public var number: Int { (Self.allCases.firstIndex(of: self) ?? 0) + 1 }

    public var level: CraftLevel {
        switch self {
        case .rawMaterial, .principle, .distantFields: .gather
        case .incubation, .ideaFirst, .smallestTest, .taste: .test
        case .critique, .letGo, .ownPrinciples: .choose
        }
    }

    /// Se abre haciendo, no con el tiempo.
    public var requirement: CraftRequirement {
        switch self {
        case .rawMaterial: .none
        case .principle: .discoveries(5)
        case .distantFields: .hooksOpened(1)
        case .incubation: .hooksOpened(7)
        case .ideaFirst: .hooksSaved(1)
        case .smallestTest: .plannedIdeas(1)
        case .taste: .discoveries(15)
        case .critique: .picks(1)
        case .letGo: .hooksLetGo(3)
        case .ownPrinciples: .plannedIdeas(3)
        }
    }

    public var place: CraftPlace {
        switch self {
        case .rawMaterial, .taste: .capture
        case .principle: .collection
        case .distantFields, .incubation, .letGo, .ideaFirst: .today
        case .smallestTest, .critique: .planner
        case .ownPrinciples: .principles
        }
    }
}

/// Cómo está cada lección en el camino de ramitas.
public enum CraftLessonState: String, Hashable, Sendable {
    /// Se abrió y ya la leyó.
    case done
    /// Se abrió y todavía no la leyó.
    case open
    /// Todavía no se abre.
    case locked
}

/// El camino entero: qué está abierto, qué leyó y qué anunciar en Hoy.
public struct CraftPath: Hashable, Sendable {
    public let progress: CraftProgress
    public let read: Set<CraftLesson>

    public init(progress: CraftProgress, read: Set<CraftLesson>) {
        self.progress = progress
        self.read = read
    }

    public func state(of lesson: CraftLesson) -> CraftLessonState {
        guard lesson.requirement.isMet(by: progress) else { return .locked }
        return read.contains(lesson) ? .done : .open
    }

    public var unlocked: [CraftLesson] { CraftLesson.allCases.filter { $0.requirement.isMet(by: progress) } }

    public func lessons(in level: CraftLevel) -> [CraftLesson] { CraftLesson.allCases.filter { $0.level == level } }

    /// Un nivel empieza cuando se abrió alguna de sus lecciones.
    public func isStarted(_ level: CraftLevel) -> Bool { lessons(in: level).contains { state(of: $0) != .locked } }

    /// La lección para anunciar en Hoy (una vez por lección): la primera abierta sin leer que todavía no se anunció.
    /// La primera lección (abierta desde el día uno) no se anuncia: está en Perfil desde el principio.
    public func toAnnounce(announced: Set<CraftLesson>) -> CraftLesson? {
        unlocked.first { $0.requirement != .none && !read.contains($0) && !announced.contains($0) }
    }

    /// Lo que se recuerda en el dispositivo (leídas y anunciadas): ids separados por coma, como en `@AppStorage`.
    public static func decode(_ stored: String) -> Set<CraftLesson> {
        Set(stored.split(separator: ",").compactMap { CraftLesson(rawValue: String($0)) })
    }

    public static func encode(_ lessons: Set<CraftLesson>) -> String {
        CraftLesson.allCases.filter(lessons.contains).map(\.rawValue).joined(separator: ",")
    }
}
