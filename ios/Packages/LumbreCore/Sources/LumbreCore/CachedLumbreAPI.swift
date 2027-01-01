import Foundation
import SwiftData

/// Caché offline (plan.md §7): envuelve cualquier `LumbreAPI`, guarda la última respuesta de las lecturas
/// principales y, si un pedido falla por falta de red, devuelve lo último que tiene. Las escrituras pasan directo.
/// También deja en el App Group la chispa de hoy (widget) y los nombres de las categorías (Share Extension, atajos).
public struct CachedLumbreAPI: LumbreAPI {
    public enum Storage: Sendable {
        /// En `LumbreShared.cacheStoreURL` (App Group si existe).
        case shared
        case file(URL)
        /// Para tests y previews.
        case inMemory
    }

    private let base: any LumbreAPI
    /// nil si no se pudo abrir el store: entonces la caché no hace nada y todo pasa directo.
    private let cache: ResponseCache?
    private let writesWidgetSnapshot: Bool

    /// - Parameter sharesWithExtensions: escribe en el App Group lo que leen el widget y la Share Extension.
    ///   Por defecto, sí salvo con `.inMemory` (tests y previews).
    public init(wrapping base: any LumbreAPI, storage: Storage = .shared, sharesWithExtensions: Bool? = nil) {
        self.base = base
        cache = ResponseCache.open(storage)
        let isPersistent = if case .inMemory = storage { false } else { true }
        writesWidgetSnapshot = sharesWithExtensions ?? isPersistent
    }

    // MARK: Lecturas con caché

    public func profile() async throws -> Profile {
        try await cached("profile", ProfileDTO.self, encode: ProfileDTO.init, decode: \.model) { try await base.profile() }
    }

    public func today() async throws -> TodayState {
        let state = try await cached("today", TodayDTO.self, encode: TodayDTO.init, decode: \.model) { try await base.today() }
        if writesWidgetSnapshot {
            LumbreShared.writeToday(state)
        }
        return state
    }

    public func recentSparks() async throws -> [Spark] {
        try await cached("recentSparks", [SparkDTO].self, encode: { $0.map(SparkDTO.init) }, decode: { $0.map(\.model) }) { try await base.recentSparks() }
    }

    public func concepts() async throws -> [Concept] {
        try await cached("concepts", [ConceptDTO].self, encode: { $0.map(ConceptDTO.init) }, decode: { $0.map(\.model) }) { try await base.concepts() }
    }

    public func categories() async throws -> [Category] {
        let categories = try await cached("categories", [CategoryDTO].self, encode: { $0.map(CategoryDTO.init) }, decode: { $0.map(\.model) }) { try await base.categories() }
        if writesWidgetSnapshot {
            LumbreShared.categoryNames = categories.map(\.name)
        }
        return categories
    }

    public func projects() async throws -> [Project] {
        try await cached("projects", [ProjectDTO].self, encode: { $0.map(ProjectDTO.init) }, decode: { $0.map(\.model) }) { try await base.projects() }
    }

    /// Pide al backend; si responde, guarda la respuesta. Si no hay red, devuelve la última guardada.
    private func cached<Value: Sendable, DTO: Codable>(
        _ key: String,
        _ dto: DTO.Type,
        encode: (Value) -> DTO,
        decode: (DTO) -> Value,
        fetch: () async throws -> Value
    ) async throws -> Value {
        do {
            let value = try await fetch()
            if let cache, let data = try? LumbreJSON.encoder().encode(encode(value)) {
                await cache.store(data, for: key)
            }
            return value
        } catch LumbreAPIError.offline {
            guard let data = await cache?.load(key), let stored = try? LumbreJSON.decoder().decode(DTO.self, from: data) else {
                throw LumbreAPIError.offline
            }
            return decode(stored)
        }
    }

    // MARK: Sesión: al salir se borra lo guardado

    public func signOut() async throws {
        try await base.signOut()
        await clear()
    }

    public func deleteAccount() async throws {
        try await base.deleteAccount()
        await clear()
    }

    // MARK: Cuenta: entrar a otra cuenta descarta lo guardado del invitado

    public func setAIConsent(_ granted: Bool) async throws { try await base.setAIConsent(granted) }

    public func requestEmailCode(_ email: String, purpose: EmailCodePurpose) async throws {
        try await base.requestEmailCode(email, purpose: purpose)
    }

    public func verifyEmailCode(_ code: String, email: String, purpose: EmailCodePurpose) async throws -> Profile {
        let profile = try await base.verifyEmailCode(code, email: email, purpose: purpose)
        if purpose == .signIn { await clear() }
        return profile
    }

    public func completeEmailLink(_ url: URL) async throws -> Profile {
        let profile = try await base.completeEmailLink(url)
        // No se sabe si fue vincular o entrar a otra cuenta: se descarta la caché por las dudas.
        await clear()
        return profile
    }

    private func clear() async {
        await cache?.clear()
        if writesWidgetSnapshot { LumbreShared.clearUserData() }
    }

    // MARK: Directo

    public func updateProfile(_ update: ProfileUpdate) async throws -> Profile { try await base.updateProfile(update) }
    public func plannedIdeasCount() async throws -> Int { try await base.plannedIdeasCount() }
    public func credits() async throws -> [Credit] { try await base.credits() }
    public func exportData() async throws -> Data { try await base.exportData() }
    public func registerPushToken(_ token: String, sandbox: Bool) async throws { try await base.registerPushToken(token, sandbox: sandbox) }
    public func revealSpark(id: Spark.ID) async throws { try await base.revealSpark(id: id) }
    public func bridgeTopics() async throws -> BridgeTopics? { try await base.bridgeTopics() }
    public func weeklySummary() async throws -> WeeklySummary? { try await base.weeklySummary() }
    public func pendingFollowup() async throws -> IdeaFollowup? { try await base.pendingFollowup() }
    public func plannerTrial() async throws -> PlannerTrial? { try await base.plannerTrial() }
    public func answerFollowup(id: IdeaFollowup.ID, answer: FollowupAnswer) async throws { try await base.answerFollowup(id: id, answer: answer) }
    public func annotateFollowup(id: IdeaFollowup.ID, note: String?, reason: FollowupReason?) async throws {
        try await base.annotateFollowup(id: id, note: note, reason: reason)
    }
    public func followupNotes() async throws -> [FollowupNote] { try await base.followupNotes() }
    public func chooseWeeklySpark(summaryID: WeeklySummary.ID, sparkID: Spark.ID) async throws -> Int {
        try await base.chooseWeeklySpark(summaryID: summaryID, sparkID: sparkID)
    }
    public func tasteEcho() async throws -> [TasteTerm] { try await base.tasteEcho() }
    public func crowCollections() async throws -> [CrowCollection] { try await base.crowCollections() }
    public func claimFoundingMember() async throws -> Bool { try await base.claimFoundingMember() }
    public func foundingCredits() async throws -> [FoundingCredit] { try await base.foundingCredits() }
    public func yearInHooks(year: Int) async throws -> YearInHooks { try await base.yearInHooks(year: year) }
    public func craftProgress() async throws -> CraftProgress { try await base.craftProgress() }
    public func createSharedHookInvite(conceptID: Concept.ID, name: String?) async throws -> SharedHookInvite {
        try await base.createSharedHookInvite(conceptID: conceptID, name: name)
    }
    public func sharedHookPreview(token: String) async throws -> SharedHookPreview { try await base.sharedHookPreview(token: token) }
    public func acceptSharedHook(token: String, conceptID: Concept.ID, name: String?) async throws -> SharedHook {
        try await base.acceptSharedHook(token: token, conceptID: conceptID, name: name)
    }
    public func sharedHooks() async throws -> [SharedHook] { try await base.sharedHooks() }
    public func reportSharedHook(id: SharedHook.ID, reason: ReportReason, note: String?) async throws {
        try await base.reportSharedHook(id: id, reason: reason, note: note)
    }
    public func saveSpark(id: Spark.ID, projectID: Project.ID?) async throws { try await base.saveSpark(id: id, projectID: projectID) }
    public func sendFeedback(sparkID: Spark.ID, feedback: SparkFeedback) async throws { try await base.sendFeedback(sparkID: sparkID, feedback: feedback) }
    public func requestSpark(pick: (Concept.ID, Concept.ID)?) async throws -> Spark { try await base.requestSpark(pick: pick) }
    public func requestFirstSparkRetry() async throws -> Spark { try await base.requestFirstSparkRetry() }
    public func spark(id: Spark.ID) async throws -> Spark { try await base.spark(id: id) }
    public func reportSpark(id: Spark.ID, reason: ReportReason, note: String?) async throws { try await base.reportSpark(id: id, reason: reason, note: note) }
    public func searchConcepts(_ query: String) async throws -> [Concept] { try await base.searchConcepts(query) }
    public func concept(id: Concept.ID) async throws -> Concept { try await base.concept(id: id) }
    public func sparks(withConcept id: Concept.ID) async throws -> [Spark] { try await base.sparks(withConcept: id) }
    public func updateConcept(id: Concept.ID, _ update: ConceptUpdate) async throws -> Concept { try await base.updateConcept(id: id, update) }
    public func deleteConcept(id: Concept.ID) async throws { try await base.deleteConcept(id: id) }
    public func renameCategory(id: Category.ID, to name: String) async throws { try await base.renameCategory(id: id, to: name) }
    public func deleteCategory(id: Category.ID) async throws { try await base.deleteCategory(id: id) }
    public func capture(_ request: CaptureRequest) async throws -> CaptureResult { try await base.capture(request) }
    public func createProject(_ draft: ProjectDraft, aim: Bool) async throws -> Project { try await base.createProject(draft, aim: aim) }
    public func updateProject(id: Project.ID, _ draft: ProjectDraft) async throws { try await base.updateProject(id: id, draft) }
    public func setProjectAim(_ id: Project.ID?) async throws { try await base.setProjectAim(id) }
    public func changeAim(_ change: AimChange) async throws -> TodayState { try await base.changeAim(change) }
    public func stuck(projectID: Project.ID, reason: StuckReason, note: String?) async throws -> StuckResult {
        try await base.stuck(projectID: projectID, reason: reason, note: note)
    }
    public func renameProject(id: Project.ID, to name: String) async throws { try await base.renameProject(id: id, to: name) }
    public func deleteProject(id: Project.ID) async throws { try await base.deleteProject(id: id) }
    public func sparks(inProject id: Project.ID) async throws -> [Spark] { try await base.sparks(inProject: id) }
    public func exportProjectMarkdown(id: Project.ID) async throws -> String { try await base.exportProjectMarkdown(id: id) }
    public func plannerMessages(sparkID: Spark.ID) async throws -> [PlannerMessage] { try await base.plannerMessages(sparkID: sparkID) }
    public func sendPlannerMessage(sparkID: Spark.ID, text: String, mode: PlannerMode, method: PlannerMethod, lens: PlannerLens?) -> AsyncThrowingStream<String, Error> {
        base.sendPlannerMessage(sparkID: sparkID, text: text, mode: mode, method: method, lens: lens)
    }
    public func setPlanForDevelopment(_ plan: Plan) async throws { try await base.setPlanForDevelopment(plan) }
}

// MARK: - Store

/// Una respuesta guardada: el JSON de los DTOs, por clave.
@Model
final class CachedResponse {
    @Attribute(.unique) var key: String
    var payload: Data
    var updatedAt: Date

    init(key: String, payload: Data, updatedAt: Date = .now) {
        self.key = key
        self.payload = payload
        self.updatedAt = updatedAt
    }
}

@ModelActor
actor ResponseCache {
    static func open(_ storage: CachedLumbreAPI.Storage) -> ResponseCache? {
        let configuration: ModelConfiguration = switch storage {
        case .shared: ModelConfiguration(url: LumbreShared.cacheStoreURL)
        case .file(let url): ModelConfiguration(url: url)
        case .inMemory: ModelConfiguration(isStoredInMemoryOnly: true)
        }
        do {
            let container = try ModelContainer(for: CachedResponse.self, configurations: configuration)
            return ResponseCache(modelContainer: container)
        } catch {
            LumbreShared.logger.error("No se pudo abrir la caché: \(String(describing: type(of: error)), privacy: .public)")
            return nil
        }
    }

    func store(_ payload: Data, for key: String) {
        if let existing = fetch(key) {
            existing.payload = payload
            existing.updatedAt = .now
        } else {
            modelContext.insert(CachedResponse(key: key, payload: payload))
        }
        try? modelContext.save()
    }

    func load(_ key: String) -> Data? {
        fetch(key)?.payload
    }

    func clear() {
        try? modelContext.delete(model: CachedResponse.self)
        try? modelContext.save()
    }

    private func fetch(_ key: String) -> CachedResponse? {
        var descriptor = FetchDescriptor<CachedResponse>(predicate: #Predicate { $0.key == key })
        descriptor.fetchLimit = 1
        return try? modelContext.fetch(descriptor).first
    }
}
