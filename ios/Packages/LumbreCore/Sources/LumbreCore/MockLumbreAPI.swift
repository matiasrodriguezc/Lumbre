// Solo en Debug (tests, previews y `-mock`): Release no puede usar los datos de prueba.
#if DEBUG
import Foundation

/// Backend de prueba en memoria, para previews y el argumento `-mock`: arranca con datos fijos
/// y recuerda lo que se guarda mientras la app está abierta. Simula la latencia de la red.
public final class MockLumbreAPI: LumbreAPI {
    private let latency: Duration
    private let store: MockStore
    private let fewYearHooks: Bool

    /// - Parameter onboarded: false arranca como un invitado nuevo, sin bóveda, para probar el onboarding.
    /// `plan` pisa el plan del perfil de prueba (por ejemplo, `.pro` para probar el planificador).
    /// `runwayDays` pisa los días de pares buenos de Hoy (por ejemplo, 3 para ver el aviso de pocas combinaciones).
    /// `missedSparks` suma cuatro diarias de días anteriores sin abrir, para probar el repaso de "Volver sin culpa".
    /// `plannedIdeas` arranca con esa cantidad de ideas con plan, para ver el pedido de principios propios.
    /// `firstSpark`: solo el gancho de hoy, sin anteriores, para ver la segunda chance del primer gancho (paso 104).
    public init(latency: Duration = .milliseconds(350), onboarded: Bool = true, plan: Plan? = nil, runwayDays: Int? = nil, missedSparks: Bool = false,
                plannedIdeas: Int = 0, weekly: Bool = false, firstSpark: Bool = false, aim: Bool = false, taste: Bool = false,
                weeklyChoices: Int = 0, aimChangesUsed: Int = 0, fewYearHooks: Bool = false) {
        self.latency = latency
        self.fewYearHooks = fewYearHooks
        store = MockStore(onboarded: onboarded, plan: plan, runwayDays: runwayDays, missedSparks: missedSparks, plannedIdeas: plannedIdeas,
                          weekly: weekly, firstSpark: firstSpark, aim: aim, taste: taste, weeklyChoices: weeklyChoices,
                          aimChangesUsed: aimChangesUsed)
    }

    // MARK: Sesión y perfil

    public func profile() async throws -> Profile {
        try await wait()
        return await store.profile
    }

    public func updateProfile(_ update: ProfileUpdate) async throws -> Profile {
        try await wait()
        return await store.update(update)
    }

    public func credits() async throws -> [Credit] {
        try await wait()
        return await store.credits()
    }

    public func signOut() async throws {
        try await wait()
        await store.reset(onboarded: false)
    }

    public func deleteAccount() async throws {
        try await wait()
        await store.reset(onboarded: false)
    }

    public func exportData() async throws -> Data {
        try await wait()
        let concepts = await store.concepts.map { ["title": $0.title, "thesis": $0.thesis, "category": $0.category?.name ?? ""] }
        return try JSONSerialization.data(withJSONObject: ["concepts": concepts], options: [.prettyPrinted, .sortedKeys])
    }

    public func registerPushToken(_ token: String, sandbox: Bool) async throws {}

    public func setAIConsent(_ granted: Bool) async throws {
        try await wait()
        await store.setAIConsent(granted)
    }

    /// Lo último que se guardó con `setAIConsent` (para tests).
    public var aiConsent: Bool? {
        get async { await store.aiConsent }
    }

    // MARK: Cuenta con email

    /// Código que acepta el mock (en el simulador no llega ningún mail).
    public static let emailCode = "123456"

    public func requestEmailCode(_ email: String, purpose: EmailCodePurpose) async throws {
        try await wait()
        guard let email = EmailAccount.normalized(email) else { throw LumbreAPIError.invalidEmail }
        // "ana@lumbre.test" ya tiene cuenta: sirve para probar el caso de un invitado que usa un email existente.
        if purpose == .createAccount, email == MockData.existingAccountEmail { throw LumbreAPIError.emailInUse }
    }

    public func verifyEmailCode(_ code: String, email: String, purpose: EmailCodePurpose) async throws -> Profile {
        try await wait()
        guard let email = EmailAccount.normalized(email) else { throw LumbreAPIError.invalidEmail }
        guard EmailAccount.normalizedCode(code) == Self.emailCode else { throw LumbreAPIError.invalidCode }
        return await store.signIn(email: email, purpose: purpose)
    }

    public func completeEmailLink(_ url: URL) async throws -> Profile {
        try await wait()
        guard EmailAccount.isCallback(url) else { throw LumbreAPIError.unexpected }
        return await store.signIn(email: MockData.existingAccountEmail, purpose: .signIn)
    }

    // MARK: Hoy y chispas

    public func today() async throws -> TodayState {
        try await wait()
        return await store.today()
    }

    public func revealSpark(id: Spark.ID) async throws {
        try await wait()
        await store.setStatus(.revealed, of: id)
    }

    public func saveSpark(id: Spark.ID, projectID: Project.ID?) async throws {
        try await wait()
        await store.save(sparkID: id, projectID: projectID)
    }

    public func sendFeedback(sparkID: Spark.ID, feedback: SparkFeedback) async throws {
        try await wait()
        await store.feedback(sparkID: sparkID, feedback: feedback)
    }

    public func requestSpark(pick: (Concept.ID, Concept.ID)?) async throws -> Spark {
        try await Task.sleep(for: latency * 3)
        return try await store.extraSpark(pick: pick)
    }

    public func requestFirstSparkRetry() async throws -> Spark {
        try await Task.sleep(for: latency * 3)
        return try await store.retrySpark()
    }

    public func weeklySummary() async throws -> WeeklySummary? {
        try await wait()
        return await store.weeklySummary()
    }

    public func pendingFollowup() async throws -> IdeaFollowup? {
        try await wait()
        return await store.pendingFollowup()
    }

    public func plannerTrial() async throws -> PlannerTrial? {
        try await wait()
        return await store.plannerTrial()
    }

    public func answerFollowup(id: IdeaFollowup.ID, answer: FollowupAnswer) async throws {
        try await wait()
        await store.answerFollowup(id: id, answer: answer)
    }

    public func annotateFollowup(id: IdeaFollowup.ID, note: String?, reason: FollowupReason?) async throws {
        try await wait()
        await store.annotateFollowup(note: note, reason: reason)
    }

    public func followupNotes() async throws -> [FollowupNote] {
        try await wait()
        return await store.notes
    }

    public func chooseWeeklySpark(summaryID: WeeklySummary.ID, sparkID: Spark.ID) async throws -> Int {
        try await wait()
        return try await store.chooseWeeklySpark(summaryID: summaryID, sparkID: sparkID)
    }

    public func tasteEcho() async throws -> [TasteTerm] {
        try await wait()
        return await store.tasteEcho()
    }

    public func crowCollections() async throws -> [CrowCollection] {
        try await wait()
        return MockData.crowCollections
    }

    /// Los guardados del momento más los del año de prueba; con `fewYearHooks`, solo dos (el estado tranquilo).
    public func yearInHooks(year: Int) async throws -> YearInHooks {
        try await wait()
        let current = await store.sparks.filter { $0.status == .saved }
        if fewYearHooks { return YearInHooks.make(year: year, saved: Array(current.prefix(2)), done: []) }
        let saved = current + MockData.yearSparks.filter { spark in !current.contains { $0.id == spark.id } }
        return YearInHooks.make(year: year, saved: saved, done: MockData.yearDoneSparkIDs)
    }

    public func bridgeTopics() async throws -> BridgeTopics? {
        try await wait()
        return await store.bridgeTopics()
    }

    public func plannedIdeasCount() async throws -> Int {
        try await wait()
        return await store.plannedIdeasCount()
    }

    public func recentSparks() async throws -> [Spark] {
        try await wait()
        return await store.recent()
    }

    public func spark(id: Spark.ID) async throws -> Spark {
        try await wait()
        guard let spark = await store.sparks.first(where: { $0.id == id }) else { throw LumbreAPIError.unexpected }
        return spark
    }

    public func reportSpark(id: Spark.ID, reason: ReportReason, note: String?) async throws {
        try await wait()
    }

    // MARK: Bóveda

    public func concepts() async throws -> [Concept] {
        try await wait()
        return await store.concepts
    }

    public func searchConcepts(_ query: String) async throws -> [Concept] {
        try await wait()
        let words = query.lowercased().split(separator: " ").map(String.init)
        return await store.concepts.filter { concept in
            let haystack = "\(concept.title) \(concept.thesis) \(concept.category?.name ?? "")"
            return words.contains { haystack.localizedStandardContains($0) }
        }
    }

    public func concept(id: Concept.ID) async throws -> Concept {
        try await wait()
        guard let concept = await store.concepts.first(where: { $0.id == id }) else { throw LumbreAPIError.unexpected }
        return concept
    }

    public func sparks(withConcept id: Concept.ID) async throws -> [Spark] {
        try await wait()
        return await store.sparks.filter { $0.conceptA.id == id || $0.conceptB.id == id }
    }

    public func updateConcept(id: Concept.ID, _ update: ConceptUpdate) async throws -> Concept {
        try await wait()
        return try await store.update(conceptID: id, update)
    }

    public func deleteConcept(id: Concept.ID) async throws {
        try await wait()
        await store.deleteConcept(id)
    }

    public func categories() async throws -> [Category] {
        try await wait()
        return await store.categories.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    public func renameCategory(id: Category.ID, to name: String) async throws {
        try await wait()
        await store.renameCategory(id, to: name)
    }

    public func deleteCategory(id: Category.ID) async throws {
        try await wait()
        await store.deleteCategory(id)
    }

    public func capture(_ request: CaptureRequest) async throws -> CaptureResult {
        try await Task.sleep(for: request.distill ? latency * 4 : latency)
        // Como el servidor: de una colección que no es la del mes no se guarda.
        if let find = request.crowFind, find.month != CrowCollection.monthKey(for: .now) {
            throw LumbreAPIError.crowCollectionClosed
        }
        return try await store.capture(request)
    }

    // MARK: Proyectos y planificador

    public func projects() async throws -> [Project] {
        try await wait()
        return await store.projectList()
    }

    public func createProject(_ draft: ProjectDraft, aim: Bool) async throws -> Project {
        try await wait()
        return try await store.createProject(draft, aim: aim)
    }

    public func updateProject(id: Project.ID, _ draft: ProjectDraft) async throws {
        try await wait()
        await store.updateProject(id, draft)
    }

    public func setProjectAim(_ id: Project.ID?) async throws {
        try await wait()
        try await store.setAim(id)
    }

    public func changeAim(_ change: AimChange) async throws -> TodayState {
        try await wait()
        return try await store.changeAim(change)
    }

    public func stuck(projectID: Project.ID, reason: StuckReason, note: String?) async throws -> StuckResult {
        try await Task.sleep(for: latency * 3)
        return try await store.stuck(projectID: projectID, reason: reason)
    }

    public func renameProject(id: Project.ID, to name: String) async throws {
        try await wait()
        await store.renameProject(id, to: name)
    }

    public func deleteProject(id: Project.ID) async throws {
        try await wait()
        await store.deleteProject(id)
    }

    public func sparks(inProject id: Project.ID) async throws -> [Spark] {
        try await wait()
        return await store.sparks.filter { $0.projectID == id }
    }

    public func exportProjectMarkdown(id: Project.ID) async throws -> String {
        try await wait()
        let name = await store.projects.first { $0.id == id }?.name ?? ""
        let sparks = await store.sparks.filter { $0.projectID == id }
        return MarkdownExport.project(name: name, sparks: sparks, plans: [:])
    }

    public func plannerMessages(sparkID: Spark.ID) async throws -> [PlannerMessage] {
        try await wait()
        return await store.messages[sparkID] ?? []
    }

    public func sendPlannerMessage(sparkID: Spark.ID, text: String, mode: PlannerMode, method: PlannerMethod, lens: PlannerLens?) -> AsyncThrowingStream<String, Error> {
        let store = store
        let latency = latency
        return AsyncThrowingStream { continuation in
            let task = Task {
                do {
                    if await !store.profile.isPro {
                        // Prueba en free (paso 103): un solo hilo, 10 mensajes, sin plan profundo.
                        guard mode == .quick else { throw LumbreAPIError.proRequired }
                        try await store.useTrial(sparkID: sparkID)
                    }
                    let history = await store.messages[sparkID] ?? []
                    await store.appendMessage(sparkID: sparkID, role: .user, content: text, mode: mode)
                    let reply = if let lens {
                        MockData.lensReply(lens, mode: mode)
                    } else if method == .disneyV3 {
                        MockData.disneyV3Reply(history: history, to: text, threadID: sparkID.uuidString)
                    } else if method == .disney {
                        MockData.disneyReply(history: history, to: text)
                    } else {
                        MockData.plannerReply(to: text, mode: mode)
                    }
                    var sent = ""
                    for word in reply.split(separator: " ", omittingEmptySubsequences: false) {
                        try await Task.sleep(for: latency / 10)
                        let chunk = sent.isEmpty ? String(word) : " " + word
                        sent += chunk
                        continuation.yield(chunk)
                    }
                    await store.appendMessage(sparkID: sparkID, role: .assistant, content: sent, mode: mode)
                    continuation.finish()
                } catch {
                    continuation.finish(throwing: error)
                }
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }

    // MARK: Desarrollo

    public func setPlanForDevelopment(_ plan: Plan) async throws {
        try await wait()
        await store.setPlan(plan)
    }

    private func wait() async throws {
        try await Task.sleep(for: latency)
    }
}

#endif
