import Foundation

/// Pro cierra el ciclo (flag `pro_close_loop`, `docs/diseno-app.md` K5): la primera semana de Pro, Hoy vuelve sobre el
/// motivo que la vendió, que es el `trigger` del paywall desde el que se compró. Una tarjeta tranquila los días 2-3 y
/// otra los días 6-7 sobre ese motivo, y entre medio (días 4-5) una con otro uso de Pro que la persona todavía no
/// probó: un círculo demasiado chico también hace que se vaya.
///
/// Vive en el teléfono (UserDefaults): no hay un registro de la compra que la app pueda escribir (`profiles.plan` y
/// `subscription_events` los escribe solo el webhook de RevenueCat). El motivo igual llega a PostHog en
/// `purchase_started`, con el `trigger`.
public enum ProFirstWeek {
    /// Lo que Pro le sumó a la persona, agrupado por lo que hace: los `trigger` del paywall caen en uno de estos.
    public enum Use: String, Codable, Sendable, CaseIterable {
        case planner, projects, stuck, pick, extra, distill, imports

        /// `planner`, `planner_trial`, `planner_trial_end` y `settings` (el paywall genérico abre con el planificador).
        public init(trigger: String) {
            switch trigger {
            case "projects": self = .projects
            case "stuck": self = .stuck
            case "combine_with": self = .pick
            case "extra_sparks": self = .extra
            case "distill": self = .distill
            case "import_notes": self = .imports
            default: self = .planner
            }
        }
    }

    /// Qué tarjeta toca según el día de Pro (el día de la compra es el 1).
    public enum Stage: String, Codable, Sendable, CaseIterable {
        /// Días 2 y 3: el motivo.
        case reason
        /// Días 4 y 5: otro uso que no probó.
        case other
        /// Días 6 y 7: el motivo, otra vez y de otra forma.
        case reasonAgain = "reason_again"

        public static func forDay(_ day: Int) -> Stage? {
            switch day {
            case 2...3: .reason
            case 4...5: .other
            case 6...7: .reasonAgain
            default: nil
            }
        }
    }

    public struct Card: Hashable, Sendable {
        public let stage: Stage
        /// De qué habla la tarjeta: el motivo, o el otro uso en `other`.
        public let use: Use
        /// El motivo de la compra (para la analítica).
        public let reason: Use

        public init(stage: Stage, use: Use, reason: Use) {
            self.stage = stage
            self.use = use
            self.reason = reason
        }
    }

    public struct State: Codable, Hashable, Sendable {
        public var startedAt: Date
        public var trigger: String
        public var shown: Set<Stage>

        public init(startedAt: Date, trigger: String, shown: Set<Stage> = []) {
            self.startedAt = startedAt
            self.trigger = trigger
            self.shown = shown
        }

        public var reason: Use { Use(trigger: trigger) }
    }

    /// El orden en que se ofrece otro uso: trabajar la idea primero, el volumen al final (como el paywall).
    static let otherOrder: [Use] = [.planner, .pick, .projects, .distill, .extra]

    /// Día de Pro (1 el día de la compra), por días de calendario.
    public static func day(of state: State, now: Date = .now, calendar: Calendar = .current) -> Int {
        let start = calendar.startOfDay(for: state.startedAt)
        let today = calendar.startOfDay(for: now)
        return (calendar.dateComponents([.day], from: start, to: today).day ?? 0) + 1
    }

    /// La tarjeta que toca hoy, si hay una que no se mostró. `used`: los usos de Pro que ya probó.
    public static func card(for state: State?, used: Set<Use>, now: Date = .now, calendar: Calendar = .current) -> Card? {
        guard let state, let stage = Stage.forDay(day(of: state, now: now, calendar: calendar)),
              !state.shown.contains(stage) else { return nil }
        let reason = state.reason
        switch stage {
        case .reason, .reasonAgain:
            return Card(stage: stage, use: reason, reason: reason)
        case .other:
            // "Estoy trabado" es de proyectos: si el motivo fue uno, el otro uso no es el otro.
            let family: Set<Use> = reason == .stuck || reason == .projects ? [.stuck, .projects] : [reason]
            guard let other = otherOrder.first(where: { !family.contains($0) && !used.contains($0) }) else { return nil }
            return Card(stage: stage, use: other, reason: reason)
        }
    }

    /// Qué uso de Pro dice un evento, si dice alguno.
    public static func use(of event: AnalyticsEvent) -> Use? {
        switch event {
        case .plannerOpened: .planner
        case let .sparkExtraRequested(mode, source):
            switch mode {
            case .pick: .pick
            case .extra where source == "pro": .extra
            default: nil
            }
        case let .captureSubmitted(_, _, distillRequested, _, _): distillRequested ? .distill : nil
        case .importSubmitted: .imports
        case let .projectSaved(created, _, _): created ? .projects : nil
        default: nil
        }
    }

    // MARK: Guardado

    static let stateKey = "proWeek.state"
    static let usedKey = "proWeek.used"

    public static var state: State? {
        guard let data = UserDefaults.standard.data(forKey: stateKey) else { return nil }
        return try? JSONDecoder().decode(State.self, from: data)
    }

    public static var used: Set<Use> {
        Set((UserDefaults.standard.stringArray(forKey: usedKey) ?? []).compactMap(Use.init(rawValue:)))
    }

    /// Al comprar desde el paywall: arranca la semana con el motivo.
    public static func start(trigger: String, at date: Date = .now) {
        save(State(startedAt: date, trigger: trigger))
    }

    public static func markShown(_ stage: Stage) {
        guard var current = state else { return }
        current.shown.insert(stage)
        save(current)
    }

    /// Lo llama `Analytics` con cada evento y pantalla: así se sabe qué usos probó sin tocar cada pantalla.
    static func note(_ event: AnalyticsEvent) {
        if let use = use(of: event) { noteUse(use) }
    }

    static func note(screen: String) {
        if screen == "stuck" { noteUse(.stuck) }
    }

    static func noteUse(_ use: Use) {
        var current = used
        guard !current.contains(use) else { return }
        current.insert(use)
        UserDefaults.standard.set(current.map(\.rawValue).sorted(), forKey: usedKey)
    }

    private static func save(_ state: State) {
        UserDefaults.standard.set(try? JSONEncoder().encode(state), forKey: stateKey)
    }

    #if DEBUG
    /// `-mockProWeek <trigger> -mockProDay <n>` (con `-mockPro`): arranca la semana como si se hubiera comprado desde
    /// ese paywall hace n-1 días, sin tarjetas vistas ni usos probados. Sin `-mockProDay`, el día 2.
    public static func applyLaunchArguments(_ arguments: [String] = ProcessInfo.processInfo.arguments) {
        guard let index = arguments.firstIndex(of: "-mockProWeek"), arguments.indices.contains(index + 1) else { return }
        let day = arguments.firstIndex(of: "-mockProDay").flatMap { arguments.indices.contains($0 + 1) ? Int(arguments[$0 + 1]) : nil } ?? 2
        let startedAt = Calendar.current.date(byAdding: .day, value: -(day - 1), to: .now) ?? .now
        UserDefaults.standard.removeObject(forKey: usedKey)
        start(trigger: arguments[index + 1], at: startedAt)
    }
    #endif
}
