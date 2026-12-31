// Solo en Debug (tests, previews y `-mock`): Release no puede usar los datos de prueba.
#if DEBUG
import Foundation

/// Backend de prueba en memoria, para previews y el argumento `-mock`: arranca con datos fijos
/// y recuerda lo que se guarda mientras la app está abierta. Simula la latencia de la red.
public final class MockLumbreAPI: LumbreAPI {
    private let latency: Duration
    private let store: MockStore

    /// - Parameter onboarded: false arranca como un invitado nuevo, sin bóveda, para probar el onboarding.
    /// `plan` pisa el plan del perfil de prueba (por ejemplo, `.pro` para probar el planificador).
    /// `runwayDays` pisa los días de pares buenos de Hoy (por ejemplo, 3 para ver el aviso de pocas combinaciones).
    /// `missedSparks` suma cuatro diarias de días anteriores sin abrir, para probar el repaso de "Volver sin culpa".
    /// `plannedIdeas` arranca con esa cantidad de ideas con plan, para ver el pedido de principios propios.
    /// `firstSpark`: solo el gancho de hoy, sin anteriores, para ver la segunda chance del primer gancho (paso 104).
    public init(latency: Duration = .milliseconds(350), onboarded: Bool = true, plan: Plan? = nil, runwayDays: Int? = nil, missedSparks: Bool = false,
                plannedIdeas: Int = 0, weekly: Bool = false, firstSpark: Bool = false, aim: Bool = false) {
        self.latency = latency
        store = MockStore(onboarded: onboarded, plan: plan, runwayDays: runwayDays, missedSparks: missedSparks, plannedIdeas: plannedIdeas,
                          weekly: weekly, firstSpark: firstSpark, aim: aim)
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
        await store.answerFollowup(id: id)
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

/// Estado del mock. Un actor para que las pantallas puedan pedir cosas en paralelo.
private actor MockStore {
    var profile: Profile
    var categories: [Category]
    var concepts: [Concept]
    var sparks: [Spark]
    var projects: [Project]
    var messages: [Spark.ID: [PlannerMessage]] = [:]
    let plannedIdeasBase: Int
    var extrasUsedToday = 0
    var capturesToday = 0
    /// Notas importadas (cupo `import`: 50 en total en free e invitado; Pro no tiene tope).
    var importsUsed = 0
    var aiConsent: Bool?
    let runwayOverride: Int?

    func setAIConsent(_ granted: Bool) { aiConsent = granted }

    /// Solo Pro y con la IA aceptada, como `/bridge-topics`.
    func bridgeTopics() -> BridgeTopics? {
        guard profile.plan == .pro, aiConsent != false else { return nil }
        return MockData.bridgeTopics(concepts: concepts, sparks: sparks)
    }

    /// Resumen semanal y seguimiento de prueba (`-mockWeekly`): el resumen sale de las chispas guardadas y hay una
    /// pregunta de seguimiento sobre la más reciente hasta que se responde.
    let weeklyEnabled: Bool
    var followupAnswered = false

    func weeklySummary() -> WeeklySummary? {
        guard weeklyEnabled, aiConsent != false, !profile.isGuest else { return nil }
        return MockData.weeklySummary(saved: sparks.filter { $0.status == .saved }, principles: profile.principles)
    }

    func pendingFollowup() -> IdeaFollowup? {
        guard weeklyEnabled, !followupAnswered, let spark = sparks.first(where: { $0.status == .saved }) else { return nil }
        return IdeaFollowup(id: UUID(uuidString: "D0000000-0000-4000-8000-000000000001")!, sparkID: spark.id, sparkTitle: spark.title, attempt: 1)
    }

    func answerFollowup(id: IdeaFollowup.ID) { followupAnswered = true }

    /// Prueba del planificador en free (paso 103): 10 mensajes atados a la primera chispa.
    static let trialTotal = 10
    var trialSparkID: Spark.ID?
    var trialUsed = 0

    func plannerTrial() -> PlannerTrial? {
        guard profile.plan == .free else { return nil }
        let title = trialSparkID.flatMap { id in sparks.first { $0.id == id }?.title }
        return PlannerTrial(sparkID: trialSparkID, sparkTitle: title, remaining: max(0, Self.trialTotal - trialUsed), total: Self.trialTotal)
    }

    func useTrial(sparkID: Spark.ID) throws {
        guard profile.plan == .free else { throw LumbreAPIError.proRequired }
        if let trialSparkID, trialSparkID != sparkID { throw LumbreAPIError.proRequired }
        guard trialUsed < Self.trialTotal else { throw LumbreAPIError.quotaExceeded }
        trialSparkID = sparkID
        trialUsed += 1
    }

    init(onboarded: Bool, plan: Plan? = nil, runwayDays: Int? = nil, missedSparks: Bool = false, plannedIdeas: Int = 0, weekly: Bool = false,
         firstSpark: Bool = false, aim: Bool = false) {
        runwayOverride = runwayDays
        plannedIdeasBase = plannedIdeas
        weeklyEnabled = weekly
        let state = Self.initialState(onboarded: onboarded)
        (profile, categories, concepts, sparks, projects, messages) = state
        if let plan { profile = Self.profile(state.0, with: plan) }
        if onboarded && missedSparks { sparks += MockData.missedSparks }
        // El resumen necesita al menos 2 chispas guardadas en la semana.
        if onboarded && weekly { sparks.append(MockData.weeklySavedSpark) }
        if onboarded && firstSpark { sparks = sparks.filter { $0.id == MockData.todaySpark.id } }
        // `-mockAim` (paso 99): el proyecto tiene problema y está en la mira, y el gancho de hoy es para él.
        if onboarded && aim, !projects.isEmpty {
            projects[0].problem = MockData.projectProblem
            projects[0].isAimed = true
            if let index = sparks.firstIndex(where: { $0.id == MockData.todaySpark.id }) {
                sparks[index] = Self.retarget(sparks[index], to: projects[0])
            }
        }
    }

    // MARK: Proyectos en la mira (paso 99)

    /// "Libre por hoy" (`profiles.aim_skip_date`).
    var aimSkipToday = false
    /// "Estoy trabado" usado esta semana (free: 1).
    var stuckUsed = 0

    var aimedProject: Project? { projects.first { $0.isAimed && $0.hasProblem } }

    /// Como /today al cambiar la mira: el diario sin abrir se rehace para la mira nueva.
    private func aimToday(_ project: Project?) {
        guard let index = sparks.firstIndex(where: { $0.id == todaySpark?.id }), sparks[index].status == .pending else { return }
        sparks[index] = Self.retarget(sparks[index], to: project)
    }

    private static func retarget(_ spark: Spark, to project: Project?) -> Spark {
        let body = project.map { "Para «\($0.name)»: \(MockData.lowerFirst(MockData.todaySpark.body))" } ?? MockData.todaySpark.body
        return Spark(id: spark.id, conceptA: spark.conceptA, conceptB: spark.conceptB, title: spark.title, body: body,
                     mode: spark.mode, status: spark.status, aimedProject: project?.ref, scheduledFor: spark.scheduledFor,
                     createdAt: spark.createdAt)
    }

    func createProject(_ draft: ProjectDraft, aim: Bool) throws -> Project {
        let limit = profile.plan == .pro ? 1000 : 1
        guard projects.count < limit else { throw LumbreAPIError.tooManyProjects }
        let problem = ProjectDraft.clean(draft.problem)
        let aimed = aim && problem != nil
        if aimed { for i in projects.indices { projects[i].isAimed = false } }
        let project = Project(name: draft.name.trimmingCharacters(in: .whitespacesAndNewlines), createdAt: .now, problem: problem,
                              audience: ProjectDraft.clean(draft.audience), constraints: ProjectDraft.clean(draft.constraints), isAimed: aimed)
        projects.append(project)
        return project
    }

    func updateProject(_ id: Project.ID, _ draft: ProjectDraft) {
        guard let index = projects.firstIndex(where: { $0.id == id }) else { return }
        renameProject(id, to: draft.name.trimmingCharacters(in: .whitespacesAndNewlines))
        projects[index].problem = ProjectDraft.clean(draft.problem)
        projects[index].audience = ProjectDraft.clean(draft.audience)
        projects[index].constraints = ProjectDraft.clean(draft.constraints)
        if !projects[index].hasProblem { projects[index].isAimed = false }
    }

    func setAim(_ id: Project.ID?) throws {
        if let id {
            guard let project = projects.first(where: { $0.id == id }) else { throw LumbreAPIError.unexpected }
            guard project.hasProblem else { throw LumbreAPIError.unexpected }
        }
        for i in projects.indices { projects[i].isAimed = projects[i].id == id }
    }

    func changeAim(_ change: AimChange) throws -> TodayState {
        switch change {
        case .project(let id):
            try setAim(id)
            aimSkipToday = false
            aimToday(aimedProject)
        case .freeToday:
            aimSkipToday = true
            aimToday(nil)
        }
        return today()
    }

    func stuck(projectID: Project.ID, reason: StuckReason) throws -> StuckResult {
        guard !profile.isGuest else { throw LumbreAPIError.accountRequired }
        guard let project = projects.first(where: { $0.id == projectID && $0.hasProblem }) else { throw LumbreAPIError.unexpected }
        if profile.plan == .free {
            guard stuckUsed < 1 else { throw LumbreAPIError.quotaExceeded }
        }
        stuckUsed += 1
        if reason == .start {
            let prompts = StuckPrompt.allCases
            return .prompt(prompts[abs(project.id.hashValue) % prompts.count])
        }
        let used = Set(sparks.map { Set([$0.conceptA.id, $0.conceptB.id]) })
        let candidates = concepts.flatMap { a in concepts.compactMap { b -> (Concept, Concept)? in
            a.id.uuidString < b.id.uuidString && a.category != b.category && !a.isSparkRelative(of: b) && !used.contains([a.id, b.id]) ? (a, b) : nil
        } }
        guard let pair = candidates.randomElement() else { throw LumbreAPIError.notEnoughConcepts }
        let spark = Spark(
            conceptA: pair.0, conceptB: pair.1,
            title: "\(pair.0.title) × \(pair.1.title)",
            body: "Para «\(project.name)»: tratá “\(pair.1.title.lowercased())” como si fuera “\(pair.0.title.lowercased())”. Probalo esta semana con \(MockData.lowerFirst(project.problem ?? "")).",
            mode: .extra, status: .pending, aimedProject: project.ref, createdAt: .now
        )
        sparks.insert(spark, at: 0)
        return .spark(spark)
    }

    func reset(onboarded: Bool) {
        (profile, categories, concepts, sparks, projects, messages) = Self.initialState(onboarded: onboarded)
        extrasUsedToday = 0
        capturesToday = 0
        importsUsed = 0
    }

    private static func initialState(onboarded: Bool) -> (Profile, [Category], [Concept], [Spark], [Project], [Spark.ID: [PlannerMessage]]) {
        if onboarded {
            return (MockData.profile, MockData.categories, MockData.concepts, [MockData.todaySpark] + MockData.recentSparks,
                    [MockData.project], [MockData.recentSparks[0].id: MockData.plannerThread])
        }
        let guest = Profile(creativeProfiles: [], sparkTime: .default, timezone: TimeZone.current.identifier, locale: "es", plan: .guest, email: nil, isOnboarded: false)
        return (guest, [], [], [], [], [:])
    }

    func update(_ update: ProfileUpdate) -> Profile {
        if let value = update.creativeProfiles { profile.creativeProfiles = Array(value.prefix(2)) }
        if let value = update.sparkTime { profile.sparkTime = value }
        if let value = update.timezone { profile.timezone = value }
        if let value = update.locale { profile.locale = value }
        if update.completeOnboarding { profile.isOnboarded = true }
        if let value = update.creativeRole {
            let role = String(value.trimmingCharacters(in: .whitespacesAndNewlines).prefix(200))
            profile.creativeRole = role.isEmpty ? nil : role
        }
        if let value = update.principles { profile.principles = ProfileUpdate.cleanPrinciples(value) }
        if update.markPrinciplesAsked { profile.principlesAsked = true }
        return profile
    }

    /// Como `planned_ideas_count()`: guardadas con al menos una respuesta del planificador (más las de `-mockPlannedIdeas`).
    func plannedIdeasCount() -> Int {
        plannedIdeasBase + sparks.filter { spark in
            spark.status == .saved && (messages[spark.id] ?? []).contains { $0.role == .assistant }
        }.count
    }

    /// Crear cuenta: el mismo usuario pasa a free y conserva todo. Entrar: la cuenta de prueba (Ana), ya con su red.
    func signIn(email: String, purpose: EmailCodePurpose) -> Profile {
        switch purpose {
        case .createAccount:
            profile = Profile(creativeProfiles: profile.creativeProfiles, sparkTime: profile.sparkTime, timezone: profile.timezone,
                              locale: profile.locale, plan: profile.plan == .guest ? .free : profile.plan, email: email, isOnboarded: profile.isOnboarded,
                              creativeRole: profile.creativeRole, principles: profile.principles, principlesAsked: profile.principlesAsked)
        case .signIn:
            reset(onboarded: true)
            profile = Profile(creativeProfiles: profile.creativeProfiles, sparkTime: profile.sparkTime, timezone: profile.timezone,
                              locale: profile.locale, plan: profile.plan, email: email, isOnboarded: true)
        }
        return profile
    }

    func setPlan(_ plan: Plan) {
        profile = Self.profile(profile, with: plan)
    }

    private static func profile(_ profile: Profile, with plan: Plan) -> Profile {
        Profile(creativeProfiles: profile.creativeProfiles, sparkTime: profile.sparkTime, timezone: profile.timezone, locale: profile.locale, plan: plan, email: plan == .guest ? nil : (profile.email ?? "ana@lumbre.test"), isOnboarded: profile.isOnboarded, creativeRole: profile.creativeRole,
                principles: profile.principles, principlesAsked: profile.principlesAsked)
    }

    func credits() -> [Credit] {
        switch profile.plan {
        case .guest:
            return [Credit(kind: .capture, period: "day", max: 10, remaining: max(0, 10 - capturesToday)),
                    Credit(kind: .importNotes, period: "total", max: importLimit, remaining: max(0, importLimit - importsUsed)),
                    Credit(kind: .projects, period: "total", max: 1, remaining: max(0, 1 - projects.count))]
        case .free:
            return [Credit(kind: .capture, period: "day", max: 30, remaining: max(0, 30 - capturesToday)),
                    Credit(kind: .distill, period: "month", max: 5, remaining: 3),
                    Credit(kind: .sparkExtra, period: "day", max: 2, remaining: extraRemaining),
                    Credit(kind: .importNotes, period: "total", max: importLimit, remaining: max(0, importLimit - importsUsed)),
                    Credit(kind: .projects, period: "total", max: 1, remaining: max(0, 1 - projects.count)),
                    Credit(kind: .planner, period: "total", max: Self.trialTotal, remaining: max(0, Self.trialTotal - trialUsed))]
        case .pro:
            return [Credit(kind: .capture, period: "day", max: 200, remaining: 200 - capturesToday),
                    Credit(kind: .distill, period: "month", max: 300, remaining: 287),
                    Credit(kind: .sparkExtra, period: "day", max: 10, remaining: extraRemaining),
                    Credit(kind: .planner, period: "month", max: 300, remaining: 280),
                    Credit(kind: .plannerDeep, period: "month", max: 60, remaining: 58),
                    Credit(kind: .projects, period: "total", max: 1000, remaining: 1000 - projects.count)]
        }
    }

    /// Free: 1 extra cada 3 conceptos guardados hoy, hasta 2. Pro: hasta 10. Invitado: ninguna.
    var extraRemaining: Int {
        switch profile.plan {
        case .guest: 0
        case .free: max(0, min(2, capturesToday / 3) - extrasUsedToday)
        case .pro: max(0, 10 - extrasUsedToday)
        }
    }

    var todaySpark: Spark? {
        sparks.first { $0.mode == .daily && $0.scheduledFor.map(Calendar.current.isDateInToday) == true }
    }

    func today() -> TodayState {
        let daily = todaySpark
        let dailyAvailable = daily.map { $0.status == .pending || $0.status == .revealed ? 1 : 0 } ?? 0
        let extras = sparks.filter { $0.mode != .daily && Calendar.current.isDateInToday($0.createdAt) }
        let quota = SparkQuota(
            available: dailyAvailable + extraRemaining,
            total: 1 + (profile.plan == .pro ? 10 : min(2, capturesToday / 3)),
            // Como /today: con la diaria de hoy ya hecha, la próxima es la de mañana aunque no haya llegado la hora.
            refillsAt: daily == nil
                ? MockData.nextOccurrence(of: profile.sparkTime)
                : MockData.nextOccurrence(of: profile.sparkTime, after: Calendar.current.date(byAdding: .day, value: 1, to: Calendar.current.startOfDay(for: .now)) ?? .now),
            conceptsUntilExtra: profile.plan == .free ? 3 - capturesToday % 3 : 0,
            extraRemaining: extraRemaining
        )
        let pairs = concepts.count * (concepts.count - 1) / 2
        return TodayState(spark: daily, quota: quota, extras: extras, runwayDays: runwayOverride ?? max(0, pairs / 3 - sparks.count), conceptCount: concepts.count,
                          firstRetries: TodayState.offeredRetries(statuses: sparks.sorted { $0.createdAt > $1.createdAt }.map(\.status)))
    }

    func recent() -> [Spark] {
        sparks.filter { $0.id != todaySpark?.id }.sorted { $0.createdAt > $1.createdAt }
    }

    func setStatus(_ status: SparkStatus, of id: Spark.ID) {
        guard let index = sparks.firstIndex(where: { $0.id == id }) else { return }
        if sparks[index].status == .pending { sparks[index].status = status }
    }

    func save(sparkID: Spark.ID, projectID: Project.ID?) {
        guard let index = sparks.firstIndex(where: { $0.id == sparkID }) else { return }
        // Como save_spark: la primera vez que se guarda nace su neurona. No cuenta para la chispa extra.
        if FeatureFlag.sparkNeuron.isEnabled, sparks[index].status != .saved, !concepts.contains(where: { $0.originSparkID == sparkID }) {
            let spark = sparks[index]
            concepts.insert(Concept(
                category: nil, title: String(spark.title.prefix(120)), thesis: String((spark.body.isEmpty ? spark.title : spark.body).prefix(600)),
                sourceType: .spark, originSparkID: spark.id, originConceptIDs: [spark.conceptA.id, spark.conceptB.id], createdAt: .now
            ), at: 0)
        }
        sparks[index].status = .saved
        sparks[index].projectID = projectID
        sparks[index].projectName = projects.first { $0.id == projectID }?.name
    }

    func feedback(sparkID: Spark.ID, feedback: SparkFeedback) {
        guard let index = sparks.firstIndex(where: { $0.id == sparkID }) else { return }
        sparks[index].status = .discarded
        sparks[index].feedback = feedback
    }

    /// Como `mode: retry` de /spark: otro gancho sin cupo mientras el primero (y el reintento) estén descartados.
    func retrySpark() throws -> Spark {
        guard TodayState.firstRetries(statuses: sparks.map(\.status)) > 0 else { throw LumbreAPIError.quotaExceeded }
        let used = Set(sparks.map { Set([$0.conceptA.id, $0.conceptB.id]) })
        let candidates = concepts.flatMap { a in concepts.compactMap { b -> (Concept, Concept)? in
            a.id.uuidString < b.id.uuidString && a.category != b.category && !a.isSparkRelative(of: b) && !used.contains([a.id, b.id]) ? (a, b) : nil
        } }
        guard let pair = candidates.randomElement() else { throw LumbreAPIError.notEnoughConcepts }
        let spark = Spark(
            conceptA: pair.0, conceptB: pair.1,
            title: "\(pair.0.title) × \(pair.1.title)",
            body: "¿Y si “\(pair.0.title.lowercased())” funcionara como “\(pair.1.title.lowercased())”? \(pair.1.thesis)",
            mode: .extra, status: .pending, createdAt: .now
        )
        sparks.insert(spark, at: 0)
        return spark
    }

    func extraSpark(pick: (Concept.ID, Concept.ID)?) throws -> Spark {
        if pick != nil && profile.plan != .pro { throw LumbreAPIError.proRequired }
        guard extraRemaining > 0 else { throw LumbreAPIError.quotaExceeded }
        let pair: (Concept, Concept)
        if let pick, let a = concepts.first(where: { $0.id == pick.0 }), let b = concepts.first(where: { $0.id == pick.1 }) {
            // Como /spark: una neurona de chispa no se combina con sus padres (400 invalid_request).
            if a.isSparkRelative(of: b) { throw LumbreAPIError.unexpected }
            pair = (a, b)
        } else {
            let used = Set(sparks.map { Set([$0.conceptA.id, $0.conceptB.id]) })
            let candidates = concepts.flatMap { a in concepts.compactMap { b -> (Concept, Concept)? in
                a.id.uuidString < b.id.uuidString && a.category != b.category && !a.isSparkRelative(of: b) && !used.contains([a.id, b.id]) ? (a, b) : nil
            } }
            guard let chosen = candidates.randomElement() else { throw LumbreAPIError.notEnoughConcepts }
            pair = chosen
        }
        extrasUsedToday += 1
        let spark = Spark(
            conceptA: pair.0, conceptB: pair.1,
            title: "\(pair.0.title) × \(pair.1.title)",
            body: "¿Y si “\(pair.0.title.lowercased())” funcionara como “\(pair.1.title.lowercased())”? \(pair.1.thesis)",
            mode: pick == nil ? .extra : .pick, status: .pending, createdAt: .now
        )
        sparks.insert(spark, at: 0)
        return spark
    }

    func update(conceptID: Concept.ID, _ update: ConceptUpdate) throws -> Concept {
        guard let index = concepts.firstIndex(where: { $0.id == conceptID }) else { throw LumbreAPIError.unexpected }
        if let title = update.title { concepts[index].title = title }
        if let thesis = update.thesis { concepts[index].thesis = thesis }
        if let name = update.categoryName { concepts[index].category = findOrCreateCategory(name).category }
        if update.confirm { concepts[index].status = .ready }
        return concepts[index]
    }

    func deleteConcept(_ id: Concept.ID) {
        concepts.removeAll { $0.id == id }
        sparks.removeAll { $0.conceptA.id == id || $0.conceptB.id == id }
    }

    func renameCategory(_ id: Category.ID, to name: String) {
        guard let index = categories.firstIndex(where: { $0.id == id }) else { return }
        let renamed = Category(id: id, name: name, domain: categories[index].domain)
        categories[index] = renamed
        for i in concepts.indices where concepts[i].category?.id == id { concepts[i].category = renamed }
    }

    func deleteCategory(_ id: Category.ID) {
        categories.removeAll { $0.id == id }
        for i in concepts.indices where concepts[i].category?.id == id { concepts[i].category = nil }
    }

    private func findOrCreateCategory(_ name: String) -> (category: Category, created: Bool) {
        let key = MockData.normalized(name)
        if let existing = categories.first(where: { MockData.normalized($0.name) == key }) {
            return (existing, false)
        }
        let category = Category(name: name.split(whereSeparator: \.isWhitespace).joined(separator: " "))
        categories.append(category)
        return (category, true)
    }

    var importLimit: Int { NoteImport.freeLimit }

    func capture(_ request: CaptureRequest) throws -> CaptureResult {
        // Importar cuenta como captura del día y, fuera de Pro, también para el cupo de 50 notas.
        let limit = profile.plan == .guest ? 10 : profile.plan == .free ? 30 : 200
        guard capturesToday < limit else { throw LumbreAPIError.quotaExceeded }
        if request.importSource != nil && profile.plan != .pro {
            guard importsUsed < importLimit else { throw LumbreAPIError.importLimitReached }
        }
        let thesis = request.thesis?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let canDistill = request.distill && profile.plan != .guest
        if thesis.isEmpty && !canDistill { throw LumbreAPIError.invalidThesis }
        if categories.count >= 50 && !categories.contains(where: { MockData.normalized($0.name) == MockData.normalized(request.category) }) {
            throw LumbreAPIError.tooManyCategories
        }
        let (category, created) = findOrCreateCategory(request.category)
        let sourceURL: URL? = switch request.source {
        case .link(let url): url
        case .selection(let url): url
        default: nil
        }
        let words = (request.noteText ?? thesis).split(whereSeparator: \.isWhitespace).count
        let distilled = canDistill && (words >= 30 || thesis.isEmpty || request.source.sourceType == .link)
        let finalThesis = thesis.isEmpty ? "Una idea sacada de \(request.sourceTitle ?? sourceURL?.host() ?? "lo que guardaste")." : thesis
        let concept = Concept(
            category: category,
            title: String(finalThesis.prefix(60)),
            thesis: String(finalThesis.prefix(600)),
            principle: distilled ? "Un principio de fondo que se puede llevar a otro mundo." : nil,
            status: distilled && thesis.isEmpty ? .draft : .ready,
            distilled: distilled,
            confidence: distilled ? (thesis.isEmpty ? .medium : .high) : nil,
            sourceType: request.source.sourceType,
            sourceURL: sourceURL,
            sourceTitle: request.sourceTitle,
            excerpt: request.excerpt.map { String($0.prefix(500)) },
            createdAt: .now
        )
        concepts.insert(concept, at: 0)
        capturesToday += 1
        if request.importSource != nil { importsUsed += 1 }
        return CaptureResult(
            conceptID: concept.id, categoryID: category.id, categoryCreated: created,
            concepts: [concept],
            distillation: distilled ? (concept.status == .draft ? .medium : .high) : .none
        )
    }

    func projectList() -> [Project] {
        projects.map { project in
            Project(id: project.id, name: project.name, sparkCount: sparks.filter { $0.projectID == project.id }.count, createdAt: project.createdAt,
                    problem: project.problem, audience: project.audience, constraints: project.constraints, isAimed: project.isAimed)
        }
    }

    func renameProject(_ id: Project.ID, to name: String) {
        guard let index = projects.firstIndex(where: { $0.id == id }) else { return }
        projects[index].name = name
        for i in sparks.indices where sparks[i].projectID == id { sparks[i].projectName = name }
    }

    func deleteProject(_ id: Project.ID) {
        projects.removeAll { $0.id == id }
        for i in sparks.indices where sparks[i].projectID == id {
            sparks[i].projectID = nil
            sparks[i].projectName = nil
        }
    }

    func appendMessage(sparkID: Spark.ID, role: PlannerRole, content: String, mode: PlannerMode) {
        let id = (messages.values.flatMap { $0 }.map(\.id).max() ?? 0) + 1
        messages[sparkID, default: []].append(PlannerMessage(id: id, role: role, content: content, mode: mode, createdAt: .now))
    }
}

public enum MockData {
    /// Los datos de prueba en inglés, para las capturas de tienda en inglés: `-mockLanguage en` al lanzar la app.
    /// Por defecto (y en los tests) quedan en español.
    public static let isEnglish = UserDefaults.standard.string(forKey: "mockLanguage") == "en"

    /// El texto en el idioma de los datos de prueba.
    static func t(_ es: String, _ en: String) -> String { isEnglish ? en : es }

    public static let domains: [Domain] = [
        Domain(slug: "arquitectura", name: t("Arquitectura y urbanismo", "Architecture and urbanism"), symbol: "building.2"),
        Domain(slug: "tecnologia", name: t("Tecnología", "Technology"), symbol: "cpu"),
        Domain(slug: "ingenieria", name: t("Ingeniería", "Engineering"), symbol: "gearshape.2"),
        Domain(slug: "marketing", name: t("Marketing y comunicación", "Marketing and communication"), symbol: "megaphone"),
        Domain(slug: "historia", name: t("Historia y arqueología", "History and archaeology"), symbol: "building.columns"),
        Domain(slug: "cocina", name: t("Cocina y gastronomía", "Cooking and gastronomy"), symbol: "fork.knife"),
        Domain(slug: "economia", name: t("Economía y finanzas", "Economics and finance"), symbol: "chart.line.uptrend.xyaxis"),
        Domain(slug: "biologia", name: t("Biología y naturaleza", "Biology and nature"), symbol: "leaf"),
    ]

    /// Nombres cortos, como los escribiría un usuario; mismos que el seed de la base.
    public static let categories: [Category] = zip(
        ["arquitectura", "tecnologia", "ingenieria", "marketing", "historia", "cocina", "economia", "biologia"],
        isEnglish
            ? ["Urban planning", "Software", "Engineering", "Marketing", "History", "Cooking", "Economics", "Biology"]
            : ["Urbanismo", "Software", "Ingeniería", "Marketing", "Historia", "Cocina", "Economía", "Biología"]
    )
    .map { slug, name in Category(name: name, domain: domains.first { $0.slug == slug }) }
    .sorted { $0.name < $1.name }

    /// Email de la cuenta de prueba: ya existe, así que un invitado no lo puede usar para crear otra.
    public static let existingAccountEmail = "ana@lumbre.test"

    public static let profile = Profile(
        creativeProfiles: [.software, .curiosity],
        sparkTime: .default,
        timezone: "America/Argentina/Buenos_Aires",
        locale: isEnglish ? "en" : "es",
        plan: .free,
        email: "ana@lumbre.test",
        isOnboarded: true
    )

    static func category(_ slug: String) -> Category {
        categories.first { $0.domain?.slug == slug }!
    }

    static func daysAgo(_ days: Double) -> Date {
        Date.now.addingTimeInterval(-days * 86_400)
    }

    public static let concepts: [Concept] = [
        Concept(category: category("marketing"), title: t("Escasez intencional", "Intentional scarcity"),
                thesis: t("Limitar la oferta sube el valor percibido y la atención.", "Limiting supply raises perceived value and attention."),
                sourceType: .voice, createdAt: daysAgo(0.1)),
        Concept(category: category("arquitectura"), title: t("Onda verde de semáforos", "Green wave traffic lights"),
                thesis: t("Sincronizar semáforos crea un flujo continuo a velocidad constante.", "Syncing traffic lights creates a continuous flow at a steady speed."),
                principle: t("Coordinar los tiempos de varias etapas evita las esperas entre ellas.", "Coordinating the timing of several stages removes the waits between them."),
                distilled: true, confidence: .high,
                sourceType: .text, createdAt: daysAgo(1)),
        Concept(category: category("ingenieria"), title: t("Separación ciclónica", "Cyclonic separation"),
                thesis: t("Un flujo en espiral separa partículas por fuerza centrífuga, sin filtro.", "A spiral flow separates particles by centrifugal force, with no filter."),
                principle: t("Un movimiento rotatorio ordena elementos por su masa.", "A rotating motion sorts things by their mass."),
                distilled: true, confidence: .high,
                sourceType: .link, sourceURL: URL(string: "https://example.com/ciclones"),
                sourceTitle: t("Cómo funcionan los ciclones industriales", "How industrial cyclones work"), createdAt: daysAgo(2)),
        Concept(category: category("tecnologia"), title: "Code review",
                thesis: t("Revisar cambios en pares reduce errores y reparte el conocimiento del código.", "Reviewing changes in pairs cuts bugs and spreads knowledge of the code."),
                sourceType: .selection, sourceTitle: "Engineering practices",
                excerpt: "Code review is the single biggest thing you can do to improve your code.", createdAt: daysAgo(3)),
        Concept(category: category("cocina"), title: t("Fermentación lenta", "Slow fermentation"),
                thesis: t("El tiempo transforma ingredientes simples en sabores complejos sin agregar nada.", "Time turns simple ingredients into complex flavors without adding anything."),
                sourceType: .screenshot, createdAt: daysAgo(5)),
        Concept(category: category("historia"), title: t("Ruinas como archivo", "Ruins as an archive"),
                thesis: t("Lo que queda de una ciudad cuenta cómo vivía la gente mejor que sus documentos.", "What remains of a city tells how people lived better than its records do."),
                sourceType: .link, sourceURL: URL(string: "https://example.com/pompeya"),
                sourceTitle: t("Pompeya, capa por capa", "Pompeii, layer by layer"), createdAt: daysAgo(8)),
        Concept(category: category("economia"), title: t("Interés compuesto", "Compound interest"),
                thesis: t("Pequeñas ganancias que se reinvierten crecen de forma exponencial con el tiempo.", "Small gains that get reinvested grow exponentially over time."),
                sourceType: .scan, createdAt: daysAgo(12)),
        Concept(category: category("biologia"), title: t("Micorrizas", "Mycorrhizae"),
                thesis: t("Los hongos conectan las raíces de un bosque y reparten nutrientes entre árboles.", "Fungi link a forest’s roots and share nutrients between trees."),
                status: .draft, distilled: true, confidence: .medium,
                sourceType: .pdf, sourceTitle: t("Redes subterráneas.pdf", "Underground networks.pdf"), createdAt: daysAgo(20)),
    ] + bridgeConcepts

    public static let todaySpark = Spark(
        conceptA: concepts[1],
        conceptB: concepts[3],
        title: t("Semáforos × code review", "Traffic lights × code review"),
        body: t("Si un PR se aprueba rápido, los siguientes del mismo autor entran en una “onda verde” con revisión prioritaria. Premia los PR chicos sin reglas nuevas.", "When a PR gets approved fast, the same author’s next ones ride a “green wave” with priority review. It rewards small PRs without new rules."),
        status: .pending,
        scheduledFor: Calendar.current.startOfDay(for: .now),
        createdAt: .now
    )

    public static let project = Project(name: t("Canal de YouTube", "YouTube channel"), createdAt: daysAgo(4))
    /// El problema del proyecto con `-mockAim` (paso 99).
    public static let projectProblem = t("Que los videos se vean hasta el final", "Get people to watch the videos to the end")

    static func lowerFirst(_ text: String) -> String {
        guard let first = text.first else { return text }
        return first.lowercased() + text.dropFirst()
    }

    public static let recentSparks: [Spark] = [
        Spark(
            conceptA: Concept(category: category("marketing"), title: t("Formato podcast", "Podcast format"),
                              thesis: t("Una conversación larga genera confianza que un anuncio no logra.", "A long conversation builds trust an ad never will."),
                              sourceType: .audio, createdAt: daysAgo(9)),
            conceptB: concepts[5],
            title: t("Podcast × ruinas", "Podcast × ruins"),
            body: t("Un episodio por capa de excavación: cada uno cuenta una época de la misma ciudad con lo que quedó enterrado.", "One episode per excavation layer: each tells one era of the same city through what stayed buried."),
            status: .saved,
            projectID: project.id,
            projectName: project.name,
            scheduledFor: Calendar.current.startOfDay(for: daysAgo(1)),
            createdAt: daysAgo(1)
        ),
        Spark(
            conceptA: concepts[4],
            conceptB: concepts[6],
            title: t("Fermentación × interés compuesto", "Fermentation × compound interest"),
            body: t("Un newsletter que no se promociona: cada edición recupera y mejora una idea vieja en vez de buscar una nueva.", "A newsletter that never promotes itself: each issue brings back and improves an old idea instead of chasing a new one."),
            status: .revealed,
            scheduledFor: Calendar.current.startOfDay(for: daysAgo(2)),
            createdAt: daysAgo(2)
        ),
    ]

    /// Una segunda chispa guardada en la semana (`-mockWeekly`), para que el resumen tenga dos para comparar.
    public static let weeklySavedSpark = Spark(
        conceptA: concepts[0],
        conceptB: concepts[2],
        title: t("Escasez × ciclones", "Scarcity × cyclones"),
        body: t("Un taller que abre solo cuando se juntan diez personas: la espera arma la comunidad antes del primer encuentro.", "A workshop that only opens once ten people sign up: the wait builds the community before the first meeting."),
        status: .saved,
        scheduledFor: Calendar.current.startOfDay(for: daysAgo(3)),
        createdAt: daysAgo(3)
    )

    /// Diarias de días anteriores que nunca se abrieron (`-mockMissed`): cuatro, para ver que el repaso muestra tres.
    public static let missedSparks: [Spark] = [
        missed(concepts[0], concepts[4], t("Escasez × fermentación", "Scarcity × fermentation"),
               t("Una edición limitada que solo sale cuando una idea “fermentó” lo suficiente: la espera es parte del producto.", "A limited edition that only ships once an idea has “fermented” enough: the wait is part of the product."), days: 3),
        missed(concepts[2], concepts[5], t("Ciclones × ruinas", "Cyclones × ruins"),
               t("Ordenar un archivo como un separador ciclónico: lo pesado cae solo y lo liviano queda arriba para revisar.", "Sort an archive like a cyclone separator: the heavy stuff drops on its own and the light stuff stays on top to review."), days: 4),
        missed(concepts[1], concepts[6], t("Semáforos × interés compuesto", "Traffic lights × compound interest"),
               t("Cada hábito cumplido a tiempo abre el siguiente en verde: la constancia rinde más que el esfuerzo suelto.", "Each habit done on time turns the next one green: consistency pays more than loose effort."), days: 5),
        missed(concepts[3], concepts[4], t("Code review × fermentación", "Code review × fermentation"),
               t("Dejar reposar un PR una noche antes de revisarlo, como una masa madre.", "Let a PR rest overnight before reviewing it, like a sourdough starter."), days: 6),
    ]

    private static func missed(_ a: Concept, _ b: Concept, _ title: String, _ body: String, days: Double) -> Spark {
        Spark(conceptA: a, conceptB: b, title: title, body: body, status: .pending,
              scheduledFor: Calendar.current.startOfDay(for: daysAgo(days)), createdAt: daysAgo(days))
    }

    public static let plannerThread: [PlannerMessage] = [
        PlannerMessage(id: 1, role: .user, content: t("Armame un backlog para el primer mes.", "Build me a backlog for the first month."), createdAt: daysAgo(1)),
        PlannerMessage(id: 2, role: .assistant, content: t("1. Elegir la ciudad y 4 capas de excavación.\n2. Guion del episodio piloto.\n3. Grabar con un arqueólogo invitado.\n4. Publicar y medir retención al minuto 3.", "1. Pick the city and 4 excavation layers.\n2. Script the pilot episode.\n3. Record with a guest archaeologist.\n4. Publish and measure retention at minute 3."), createdAt: daysAgo(1)),
    ]

    public static let quota: SparkQuota = SparkQuota(
        available: 1,
        total: 1,
        refillsAt: nextOccurrence(of: .default),
        conceptsUntilExtra: 3
    )

    /// Los tres cuartos de Disney sin modelo, con la misma lógica que el proveedor local del backend:
    /// avanza por respuestas en cada cuarto (Soñador 3, Realista 2, Crítico 3) y cierra con la síntesis.
    static func disneyReply(history: [PlannerMessage], to text: String) -> String {
        var current: PlannerRoom?
        var turns: [PlannerRoom: Int] = [:]
        var lastCounted: PlannerRoom?
        for message in history {
            if message.role == .assistant {
                // Un pedido de lente no cuenta como respuesta del cuarto.
                if message.lens != nil, let lastCounted { turns[lastCounted, default: 0] -= 1 }
                lastCounted = nil
                current = message.room ?? current
            } else if let current {
                turns[current, default: 0] += 1
                lastCounted = current
            }
        }
        let folded = text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
        let skip = ["siguiente cuarto", "pasemos", "pasamos"].contains { folded.contains($0) }
        func answers(_ room: PlannerRoom) -> Int { (turns[room] ?? 0) + (current == room ? 1 : 0) }
        func mark(_ room: PlannerRoom, _ body: String) -> String { "[[room:\(room.rawValue)]]\n\n" + body }

        switch current {
        case nil:
            return mark(.dreamer, "Entramos al cuarto del Soñador. Imaginá que este gancho funciona por completo: sin presupuesto, sin reglas y sin nadie que diga que no. ¿Cómo se ve? ¿Quién lo usa y qué cambia en su día?")
        case .dreamer where !skip && answers(.dreamer) == 1:
            return mark(.dreamer, "Me encanta. Ahora más grande: ¿qué pasa si en vez de unas pocas personas lo usa todo un país?")
        case .dreamer where !skip && answers(.dreamer) == 2:
            return mark(.dreamer, "Una vez más, sin techo: si dentro de diez años esto fuera lo primero que la gente piensa cuando escucha la idea, ¿cómo sería?")
        case .dreamer:
            return mark(.realist, "Pasamos al cuarto del Realista. Para volver real ese sueño: ¿cuáles son los pasos, qué gente hace falta, cuánta plata y qué es lo primero que tiene que pasar?")
        case .realist where !skip && answers(.realist) == 1:
            return mark(.realist, "Bajemos lo primero a tierra: ¿qué podés hacer esta semana, con lo que ya tenés, para que eso pase?")
        case .realist:
            return mark(.critic, "Pasamos al cuarto del Crítico. Primera pregunta: ¿qué le falta a esto?")
        case .critic where !skip && answers(.critic) == 1:
            return mark(.critic, "Segunda: ¿qué puede salir mal?")
        case .critic where !skip && answers(.critic) == 2:
            return mark(.critic, "Última: ¿quién odiaría esto, y por qué?")
        case .instinct:
            // Solo del método v3; en el v2 no hay marca de este cuarto, pero si aparece sigue al Crítico.
            return mark(.critic, "Pasamos al cuarto del Crítico. Primera pregunta: ¿qué le falta a esto?")
        case .critic:
            let least = [PlannerRoom.dreamer, .realist, .critic].min { (turns[$0] ?? 0) < (turns[$1] ?? 0) } ?? .dreamer
            let names: [PlannerRoom: String] = [.dreamer: "Soñador", .realist: "Realista", .critic: "Crítico"]
            return mark(.plan, """
            **El sueño**: que este gancho sea lo que todos usan sin pensarlo.

            **El plan**:
            1. Esta semana: probar la versión más chica con 3 personas.
            2. Armar el mecanismo central con el primer hallazgo.
            3. Sumar el segundo como el detalle que lo hace distinto.
            4. Medir si vuelven solos.
            5. Decidir qué se corta y qué crece.

            **Los tres agujeros**:
            - Falta saber quién lo pide hoy. Arreglo: hablar con cinco personas antes de construir.
            - Puede salir caro. Arreglo: hacerlo a mano la primera vez.
            - Lo odiarían quienes viven del sistema actual. Arreglo: sumarlos como aliados desde el paso 1.

            **El cuarto que salteás**: el \(names[least] ?? "Soñador"). Volvé ahí la próxima vez antes de pasar al siguiente.
            """)
        case .plan:
            return mark(.plan, "Elegí una sola cosa del plan para esta semana y medí si cambia algo.")
        }
    }

    /// Las dos preguntas fijas del Crítico v3 y el banco del oficio (las mismas que planner.v3 en el backend).
    static let criticFixed = [
        "¿Esto tiene un insight, una verdad que la gente siente y nadie dice, o es una observación?",
        "¿Responde a un problema real de alguien, y de quién?",
    ]
    static let criticBank = [
        "¿Qué la hace distinta de lo que ya hace su categoría?",
        "¿Se puede contar en una frase a alguien que no sabe nada del tema?",
        "¿Da para muchas piezas o se agota en una?",
        "¿A quién le consultarías antes de seguir, y qué te diría?",
        "¿En qué momento puede decepcionar a quien la prueba?",
        "¿Qué parte podrías sacar y seguiría funcionando?",
        "¿Qué tendría que ser cierto para que funcione?",
    ]

    /// El método v3 sin modelo, con la misma lógica que el proveedor local del backend: núcleo de la idea, Soñador con
    /// empujón y versiones opuestas, Realista en dos preguntas, "Tu opinión" (no se saltea) y el Crítico con dos fijas
    /// y una del banco. La síntesis retoma lo que dijo la persona en "Tu opinión".
    static func disneyV3Reply(history: [PlannerMessage], to text: String, threadID: String) -> String {
        var current: PlannerRoom?
        var turns: [PlannerRoom: Int] = [:]
        var lastCounted: PlannerRoom?
        var instinctPending: String?
        var instinct: String?
        var asked = false
        for message in history {
            if message.role == .assistant {
                if message.lens != nil {
                    if let lastCounted { turns[lastCounted, default: 0] -= 1 }
                    lastCounted = nil
                    continue
                }
                lastCounted = nil
                if let pending = instinctPending, message.room != .instinct { instinct = pending }
                instinctPending = nil
                asked = message.room == .instinct
                current = message.room ?? current
            } else {
                if let current {
                    turns[current, default: 0] += 1
                    lastCounted = current
                }
                if asked { instinctPending = message.content }
            }
        }
        let folded = text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
        let skip = ["siguiente cuarto", "pasemos", "pasamos"].contains { folded.contains($0) }
        func answers(_ room: PlannerRoom) -> Int { (turns[room] ?? 0) + (current == room ? 1 : 0) }
        func mark(_ room: PlannerRoom, _ body: String) -> String { "[[room:\(room.rawValue)]]\n\n" + body }
        let askInstinct = mark(.instinct, "Antes de pasar al Crítico: en una línea, ¿qué te parece tu idea, así como te sale?")
        // Estable por hilo, como criticBankQuestion en el backend (hashValue cambia en cada arranque: no sirve).
        let bank = criticBank[threadID.unicodeScalars.reduce(0) { ($0 &* 31 &+ Int($1.value)) & 0xFFFF } % criticBank.count]

        switch current {
        case nil:
            return mark(.dreamer, """
            **La idea en una frase**: un podcast que baja una capa de la ciudad por episodio.
            **El insight**: Por ahora es una observación: cada ciudad guarda capas de historia bajo el asfalto.
            **Qué toma de cada hallazgo**: del primero, que lo de abajo explica lo de arriba; del segundo, que contar por capítulos retiene.

            Entramos al cuarto del Soñador. Si esto funcionara por completo, sin presupuesto ni nadie que diga que no, ¿cómo se vería un día cualquiera de quien lo usa?
            """)
        case .dreamer where !skip && answers(.dreamer) == 1:
            return mark(.dreamer, "Me encanta. Ahora más grande: si en vez de unas pocas personas lo usara todo un país, ¿qué parte se volvería enorme?")
        case .dreamer where !skip && answers(.dreamer) == 2:
            return mark(.dreamer, "Ahora dos versiones opuestas que cambien una sola cosa, por ejemplo para quién es: ¿cómo sería la versión para chicos y cómo la versión para expertos?")
        case .dreamer:
            return mark(.realist, "Pasamos al cuarto del Realista. Para que pase, ¿qué es lo primero que tiene que ocurrir, con qué gente y con qué plata?")
        case .realist where !skip && answers(.realist) == 1:
            return mark(.realist, "Bajemos eso a esta semana: ¿qué podés hacer con lo que ya tenés para que arranque?")
        case .realist:
            return askInstinct
        case .instinct where skip:
            return askInstinct
        case .instinct:
            return mark(.critic, "Gracias. Pasamos al cuarto del Crítico. Primera pregunta: \(criticFixed[0])")
        case .critic where !skip && answers(.critic) == 1:
            return mark(.critic, "Segunda: \(criticFixed[1])")
        case .critic where !skip && answers(.critic) == 2:
            return mark(.critic, "Última: \(bank)")
        case .critic:
            let least = [PlannerRoom.dreamer, .realist, .critic].min { (turns[$0] ?? 0) < (turns[$1] ?? 0) } ?? .dreamer
            let names: [PlannerRoom: String] = [.dreamer: "Soñador", .realist: "Realista", .critic: "Crítico"]
            let instinctLine = instinct.map {
                "**Tu instinto**: antes del Crítico dijiste «\($0.trimmingCharacters(in: .whitespacesAndNewlines))». Lo que contestaste después lo matiza, no lo contradice."
            } ?? "**Tu instinto**: no lo dijiste antes del Crítico."
            return mark(.plan, """
            **El sueño**: que este gancho sea algo que todos usan sin pensarlo.

            **El plan**:
            1. Esta semana: probar la versión más chica con 3 personas.
            2. Armar el mecanismo central con el primer hallazgo.
            3. Sumar el segundo como el detalle que lo hace distinto.
            4. Medir si vuelven solos.
            5. Decidir qué se corta y qué crece.

            **Los tres agujeros**:
            - Todavía no está claro el insight. Arreglo: escuchar a cinco personas antes de construir.
            - No está claro de quién es el problema. Arreglo: elegir una sola persona y diseñar para ella.
            - La pregunta del banco quedó abierta. Arreglo: volver a ella después de la primera prueba.

            \(instinctLine)

            **El cuarto que salteás**: el \(names[least] ?? "Soñador"). Volvé ahí la próxima vez antes de pasar al siguiente.
            """)
        case .plan:
            return mark(.plan, "Elegí una sola cosa del plan para esta semana y medí si cambia algo.")
        }
    }

    /// Las lentes con el formato de planner_lens.v2 (mismos títulos que el proveedor local del backend).
    static func lensReply(_ lens: PlannerLens, mode: PlannerMode) -> String {
        let body = switch lens {
        case .businessModel: """
            **Para quién**: quien hoy resuelve a mano lo que toca el primer hallazgo y lo sufre cada semana.
            **El problema**: hay algo valioso en esa idea y hoy no hay una forma simple de aprovecharlo.
            **La propuesta**: este gancho, una forma de usar eso con la regla del segundo hallazgo.
            **Por qué estos dos hallazgos**: uno pone el mecanismo y el otro el detalle que lo hace distinto. Juntos son difíciles de copiar.
            **Cómo llega**: una comunidad donde ya estén esas personas, un contenido que muestre el cruce y el boca a boca de las primeras diez.
            **Cómo cobra**: suscripción mensual que paga quien lo usa. Precio: supuesto a validar.
            **Qué cuesta**: tu tiempo para armar la primera versión y para hablar con las primeras personas.
            **El experimento**: ofrecerlo a cinco personas esta semana, a mano, y ver si alguna paga o deja una seña.
            """
        case .plot: """
            **Logline**: alguien que vive según el primer hallazgo descubre el segundo y tiene que elegir entre los dos antes de perder lo que más quiere.
            **El mundo**: un lugar chico, hoy, donde todos hacen las cosas como siempre.
            **Protagonista**: quiere que todo siga igual; necesita, aunque no lo sepa, que algo cambie.
            **El conflicto**: la regla del segundo hallazgo choca con todo lo que conoce.
            **Tres actos**:
            1. Planteo: la vida ordenada y la primera grieta.
            2. Confrontación: prueba la regla nueva y le sale caro.
            3. Desenlace: encuentra la forma de hacer las dos cosas a la vez.
            **El giro**: lo que parecía la amenaza era la otra mitad de la idea.
            **Primera escena**: abre en un día cualquiera, con un gesto repetido mil veces. Esta vez, algo no encaja.
            """
        case .post: """
            **Primera línea**: Junté dos ideas que no tenían nada que ver y no me lo esperaba.
            **El post**: Hace un tiempo guardé una idea sobre cómo las ciudades esconden capas de historia.

            Hace poco guardé otra sobre por qué una historia por capítulos retiene más que un dato suelto.

            Cruzándolas salió esto: un podcast que baja una capa de la ciudad por episodio.

            Todavía no sé si funciona, pero esta semana lo voy a probar en chico.
            **Cierre**: ¿Qué dos ideas tuyas, que no tienen nada que ver, cruzarías?
            **Otras dos primeras líneas**:
            - Dos ideas que no tenían nada que ver, y una tercera que no puedo dejar de pensar.
            - ¿Qué pasa si mirás un podcast con los ojos de un arqueólogo?
            """
        case .threePlaces: """
            **Lugar 1**: un producto. El gancho como algo que se usa todos los días; lo del primer hallazgo es lo que se toca.
            **Lugar 2**: un evento. Una noche donde la gente vive la regla del segundo hallazgo en el cuerpo, no en una pantalla.
            **Lugar 3**: una pieza de contenido. Una serie corta que muestra el cruce con un caso por semana.
            **Dónde se sostiene mejor**: en el evento la idea sigue siendo la misma sin forzarla; en el producto se achica a una función. Si solo funcionara en uno, sería una ejecución y no una idea.
            """
        case .pitch: """
            **La historia en 5 líneas**:
            1. Había una vez gente que vivía según el primer hallazgo.
            2. Todos los días hacían lo mismo, aunque algo no cerraba.
            3. Hasta que un día alguien probó la regla del segundo hallazgo.
            4. Por eso nació este gancho.
            5. Hasta que finalmente lo raro pasó a ser lo normal.
            **Las tres objeciones**:
            - «Ya existe algo parecido.» Respuesta: lo que existe toma uno de los dos hallazgos; esto toma los dos.
            - «¿Quién lo pide?» Respuesta: todavía es un supuesto a validar con cinco personas esta semana.
            - «Sale caro.» Respuesta: la primera versión se hace a mano, sin construir nada.
            **La frase para cerrar**: lo que pasa cuando dos ideas que no tenían nada que ver se cruzan.
            """
        }
        let deep = mode == .deep && lens != .post && lens != .pitch
            ? "\n\nPara la versión larga: elegí una sola pieza de esto y bajala a una prueba de esta semana."
            : ""
        return "[[lens:\(lens.rawValue)]]\n\n" + body + deep
    }

    static func plannerReply(to text: String, mode: PlannerMode) -> String {
        mode == .deep
            ? "Plan en tres etapas. Primero, validá el problema con 5 personas. Segundo, armá la versión más chica que lo resuelva en una semana. Tercero, medí si vuelven solos. El riesgo principal: que la idea sea linda pero nadie la necesite hoy."
            : "Buena pregunta. Arrancaría por lo más chico que puedas probar esta semana y lo mediría con una sola métrica."
    }

    static func normalized(_ name: String) -> String {
        name.split(whereSeparator: \.isWhitespace).joined(separator: " ")
            .folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
    }

    /// Próxima vez que llega la hora de la chispa, hoy o mañana.
    public static func nextOccurrence(of time: SparkTime, after now: Date = .now, calendar: Calendar = .current) -> Date {
        let today = calendar.date(bySettingHour: time.hour, minute: time.minute, second: 0, of: now) ?? now
        return today > now ? today : calendar.date(byAdding: .day, value: 1, to: today) ?? today
    }
}
#endif
