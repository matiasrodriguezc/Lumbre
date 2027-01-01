import Foundation

// Solo en Debug (tests, previews y `-mock`): Release no puede usar los datos de prueba.

#if DEBUG
/// Estado del mock. Un actor para que las pantallas puedan pedir cosas en paralelo.
actor MockStore {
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
        guard weeklyEnabled, aiConsent != false, !profile.isGuest,
              var summary = MockData.weeklySummary(saved: sparks.filter { $0.status == .saved }, principles: profile.principles) else { return nil }
        summary.chosenSparkID = weeklyChoices[summary.id]
        return summary
    }

    /// Elecciones de "¿Con cuál seguirías vos?" por resumen, más las de semanas anteriores (`-mockChoices`).
    var weeklyChoices: [WeeklySummary.ID: Spark.ID] = [:]
    let weeklyChoicesBase: Int

    func chooseWeeklySpark(summaryID: WeeklySummary.ID, sparkID: Spark.ID) throws -> Int {
        guard let summary = weeklySummary(), summary.id == summaryID, summary.sparks.contains(where: { $0.sparkID == sparkID }) else {
            throw LumbreAPIError.unexpected
        }
        weeklyChoices[summaryID] = sparkID
        return weeklyChoicesBase + weeklyChoices.count
    }

    /// Lo que se anotó en los seguimientos (lo más nuevo primero).
    var followupAnswer: FollowupAnswer?
    var notes: [FollowupNote] = []

    func annotateFollowup(note: String?, reason: FollowupReason?) {
        guard let answer = followupAnswer, answer.closesIdea, let spark = sparks.first(where: { $0.status == .saved }) else { return }
        let reason = answer == .dropped ? reason : nil
        let note = note.flatMap(FollowupNote.clean)
        guard note != nil || reason != nil else { return }
        notes.insert(FollowupNote(sparkTitle: spark.title, answer: answer, note: note, reason: reason), at: 0)
    }

    /// `-mockTaste`: las palabras que más se repiten en lo que te gustó al guardar.
    let tasteEnabled: Bool

    func tasteEcho() -> [TasteTerm] {
        guard tasteEnabled else { return [] }
        let english = Locale.current.language.languageCode?.identifier == "en"
        return english ? [TasteTerm(term: "rhythm", mentions: 4), TasteTerm(term: "silence", mentions: 3)]
            : [TasteTerm(term: "ritmo", mentions: 4), TasteTerm(term: "silencio", mentions: 3)]
    }

    func pendingFollowup() -> IdeaFollowup? {
        guard weeklyEnabled, !followupAnswered, let spark = sparks.first(where: { $0.status == .saved }) else { return nil }
        return IdeaFollowup(id: UUID(uuidString: "D0000000-0000-4000-8000-000000000001")!, sparkID: spark.id, sparkTitle: spark.title, attempt: 1)
    }

    func answerFollowup(id: IdeaFollowup.ID, answer: FollowupAnswer) {
        followupAnswered = true
        followupAnswer = answer
    }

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
         firstSpark: Bool = false, aim: Bool = false, taste: Bool = false, weeklyChoices: Int = 0, aimChangesUsed: Int = 0) {
        runwayOverride = runwayDays
        aimChangesToday = aimChangesUsed
        tasteEnabled = taste
        weeklyChoicesBase = weeklyChoices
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

    /// Cambios de mira que rehicieron el gancho hoy (cupo `aim_change`: 3 por día, auditoría L1).
    var aimChangesToday = 0

    /// Como /today al cambiar la mira: el diario sin abrir se rehace para la mira nueva, hasta 3 veces por día.
    /// Devuelve true si no se pudo rehacer porque se usaron los 3 (la mira cambia igual).
    private func aimToday(_ project: Project?) -> Bool {
        guard let index = sparks.firstIndex(where: { $0.id == todaySpark?.id }), sparks[index].status == .pending,
              sparks[index].aimedProject?.id != project?.id else { return false }
        guard aimChangesToday < 3 else { return true }
        aimChangesToday += 1
        sparks[index] = Self.retarget(sparks[index], to: project)
        return false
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
        let limitReached: Bool
        switch change {
        case .project(let id):
            try setAim(id)
            aimSkipToday = false
            limitReached = aimToday(aimedProject)
        case .freeToday:
            aimSkipToday = true
            limitReached = aimToday(nil)
        }
        let state = today()
        return TodayState(spark: state.spark, quota: state.quota, extras: state.extras, runwayDays: state.runwayDays,
                          conceptCount: state.conceptCount, firstRetries: state.firstRetries, aimLimitReached: limitReached)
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
            body: MockData.hookBody(pair.0, pair.1, project: project),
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

    static func profile(_ profile: Profile, with plan: Plan) -> Profile {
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
        generateDailyIfNeeded()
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

    /// Como /today: si todavía no hay gancho de hoy y hay dos hallazgos de mundos distintos, lo hace en el momento.
    /// Así el onboarding con `-mockGuest` termina en Hoy con su primer gancho, como con el servidor.
    private func generateDailyIfNeeded() {
        guard profile.isOnboarded, todaySpark == nil else { return }
        let used = Set(sparks.map { Set([$0.conceptA.id, $0.conceptB.id]) })
        let candidates = concepts.flatMap { a in concepts.compactMap { b -> (Concept, Concept)? in
            a.id.uuidString < b.id.uuidString && a.category != b.category && !a.isSparkRelative(of: b) && !used.contains([a.id, b.id]) ? (a, b) : nil
        } }
        guard let pair = candidates.first else { return }
        let project = aimedProject.flatMap { aimSkipToday ? nil : $0 }
        sparks.insert(Spark(
            conceptA: pair.0, conceptB: pair.1,
            title: "\(pair.0.title) × \(pair.1.title)",
            body: MockData.hookBody(pair.0, pair.1, project: project),
            status: .pending, aimedProject: project?.ref,
            scheduledFor: Calendar.current.startOfDay(for: .now), createdAt: .now
        ), at: 0)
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
            body: MockData.hookBody(pair.0, pair.1),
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
            body: MockData.hookBody(pair.0, pair.1),
            mode: pick == nil ? .extra : .pick, status: .pending, createdAt: .now
        )
        sparks.insert(spark, at: 0)
        return spark
    }

    func update(conceptID: Concept.ID, _ update: ConceptUpdate) throws -> Concept {
        guard let index = concepts.firstIndex(where: { $0.id == conceptID }) else { throw LumbreAPIError.unexpected }
        if let title = update.title { concepts[index].title = title }
        if let thesis = update.thesis { concepts[index].thesis = thesis }
        if let principle = update.principle {
            let clean = ConceptUpdate.cleanPrinciple(principle)
            guard (clean?.count ?? 0) <= ConceptUpdate.principleLimit else { throw LumbreAPIError.invalidThesis }
            concepts[index].principle = clean
        }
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
#endif
