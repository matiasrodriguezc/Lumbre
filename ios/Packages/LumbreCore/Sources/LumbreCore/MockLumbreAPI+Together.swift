// Solo en Debug (tests, previews y `-mock`).
#if DEBUG
import Foundation

/// Los dos lados de "Hacé gancho con alguien" sin servidor. Cada `MockLumbreAPI` tiene los suyos.
/// - `-mockSharedHooks` arranca con un gancho listo y un link esperando (para ver "Con alguien" en Proyectos).
/// - Tokens para el lado de quien recibe: `MockSharedHooks.openToken` (Ana, se puede aceptar), `expiredToken`,
///   `takenToken`. Cualquier otro token válido que no sea propio se abre sin nombre.
actor MockSharedHooks {
    static let openToken = "mockOpenToken0001"
    static let expiredToken = "mockExpiredToken01"
    static let takenToken = "mockTakenToken0001"

    nonisolated(unsafe) private static var stores: [ObjectIdentifier: MockSharedHooks] = [:]
    private static let lock = NSLock()

    static func of(_ api: MockLumbreAPI) -> MockSharedHooks {
        lock.lock()
        defer { lock.unlock() }
        let key = ObjectIdentifier(api)
        if let store = stores[key] { return store }
        let store = MockSharedHooks(seeded: ProcessInfo.processInfo.arguments.contains("-mockSharedHooks"))
        stores[key] = store
        return store
    }

    private(set) var hooks: [SharedHook] = []
    /// token → id del link propio que espera.
    private var own: [String: UUID] = [:]
    private var accepted: [String: UUID] = [:]

    init(seeded: Bool) {
        guard seeded else { return }
        let now = Date()
        hooks = [
            SharedHook(
                role: .inviter, status: .ready, title: "Fermentación × lluvia de ideas",
                body: "Las ideas, como la masa madre, necesitan un tiempo quietas antes de crecer. Juntá las de tu equipo un lunes y no las juzgues hasta el jueves: lo que siga vivo, va.",
                mine: SharedHookSide(title: "Fermentación lenta", principle: "El tiempo transforma ingredientes simples en sabores complejos sin agregar nada.", name: "Ana"),
                theirs: SharedHookSide(title: "Lluvia de ideas en silencio", principle: "Escribir antes de hablar evita que la primera idea arrastre a las demás.", name: "Leo"),
                createdAt: now.addingTimeInterval(-3 * 86_400), acceptedAt: now.addingTimeInterval(-2 * 86_400),
                expiresAt: now.addingTimeInterval(4 * 86_400)
            ),
            SharedHook(
                role: .inviter, status: .waiting,
                mine: SharedHookSide(title: "Quorum sensing", principle: "Las bacterias actúan juntas recién cuando son suficientes.", name: "Ana"),
                theirs: nil, token: "mockWaitingToken01",
                createdAt: now.addingTimeInterval(-86_400), expiresAt: now.addingTimeInterval(6 * 86_400)
            ),
        ]
        own["mockWaitingToken01"] = hooks[1].id
    }

    func create(concept: Concept, name: String?) -> SharedHookInvite {
        let token = "mock" + UUID().uuidString.replacingOccurrences(of: "-", with: "").prefix(18)
        let now = Date()
        let hook = SharedHook(
            role: .inviter, status: .waiting,
            mine: SharedHookSide(title: concept.title, principle: concept.principle, name: name),
            theirs: nil, token: token, createdAt: now,
            expiresAt: now.addingTimeInterval(Double(SharedHookLink.inviteDays) * 86_400)
        )
        hooks.insert(hook, at: 0)
        own[token] = hook.id
        return SharedHookInvite(id: hook.id, token: token, expiresAt: hook.expiresAt)
    }

    func preview(token: String) -> SharedHookPreview {
        let soon = Date().addingTimeInterval(5 * 86_400)
        if own[token] != nil {
            let hook = hooks.first { $0.id == own[token] }
            return SharedHookPreview(title: hook?.mine?.title ?? "", name: hook?.mine?.name, expiresAt: soon, state: .own)
        }
        if let id = accepted[token] {
            return SharedHookPreview(title: Self.theirSide.title, name: Self.theirSide.name, expiresAt: soon, state: .joined, hookID: id)
        }
        switch token {
        case Self.expiredToken:
            return SharedHookPreview(title: Self.theirSide.title, name: "Ana", expiresAt: Date().addingTimeInterval(-86_400), state: .expired)
        case Self.takenToken:
            return SharedHookPreview(title: Self.theirSide.title, name: nil, expiresAt: soon, state: .taken)
        case Self.openToken:
            return SharedHookPreview(title: Self.theirSide.title, name: Self.theirSide.name, expiresAt: soon, state: .open)
        default:
            return SharedHookPreview(title: Self.theirSide.title, name: nil, expiresAt: soon, state: .open)
        }
    }

    /// El hallazgo de "la otra persona" en el mock.
    static let theirSide = SharedHookSide(
        title: "Los pulpos cambian de color para hablar",
        principle: "Un mensaje que se ve en el cuerpo no necesita palabras.",
        name: "Ana"
    )

    func accept(token: String, concept: Concept, name: String?) throws -> SharedHook {
        let state = preview(token: token).state
        switch state {
        case .own, .expired, .taken: throw LumbreAPIError.unexpected
        case .joined: if let hook = hooks.first(where: { $0.id == accepted[token] }) { return hook }
        case .open: break
        }
        let theirs = token == Self.openToken ? Self.theirSide : SharedHookSide(title: Self.theirSide.title, principle: Self.theirSide.principle, name: nil)
        let now = Date()
        let hook = SharedHook(
            role: .invitee, status: .ready,
            title: "\(concept.title) × pulpos",
            body: "Lo que \(concept.title.lowercased()) hace en silencio, el pulpo lo dice con la piel. Probá mostrar el estado de tu proyecto sin explicarlo: un color, una forma, algo que se lea de lejos.",
            mine: SharedHookSide(title: concept.title, principle: concept.principle, name: name),
            theirs: theirs, createdAt: now, acceptedAt: now, expiresAt: now.addingTimeInterval(5 * 86_400)
        )
        hooks.insert(hook, at: 0)
        accepted[token] = hook.id
        return hook
    }
}

extension MockLumbreAPI {
    public func createSharedHookInvite(conceptID: Concept.ID, name: String?) async throws -> SharedHookInvite {
        let profile = try await profile()
        guard !profile.isGuest else { throw LumbreAPIError.accountRequired }
        let concept = try await concept(id: conceptID)
        try await Task.sleep(for: .milliseconds(400))
        return await MockSharedHooks.of(self).create(concept: concept, name: name.flatMap(SharedHookLink.cleanName))
    }

    public func sharedHookPreview(token: String) async throws -> SharedHookPreview {
        try await Task.sleep(for: .milliseconds(350))
        return await MockSharedHooks.of(self).preview(token: token)
    }

    public func acceptSharedHook(token: String, conceptID: Concept.ID, name: String?) async throws -> SharedHook {
        let profile = try await profile()
        guard !profile.isGuest else { throw LumbreAPIError.accountRequired }
        let concept = try await concept(id: conceptID)
        // El cuervo picotea un rato: como una generación de verdad.
        try await Task.sleep(for: .milliseconds(1400))
        return try await MockSharedHooks.of(self).accept(token: token, concept: concept, name: name.flatMap(SharedHookLink.cleanName))
    }

    public func sharedHooks() async throws -> [SharedHook] {
        try await Task.sleep(for: .milliseconds(250))
        return await MockSharedHooks.of(self).hooks
    }

    public func reportSharedHook(id: SharedHook.ID, reason: ReportReason, note: String?) async throws {
        try await Task.sleep(for: .milliseconds(300))
    }
}
#endif
