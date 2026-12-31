import Testing
@testable import LumbreCore

@Suite struct MockLumbreAPITests {
    let api = MockLumbreAPI(latency: .zero)

    @Test func todaySparkCombinesTwoDifferentCategories() async throws {
        let spark = try #require(try await api.today().spark)
        #expect(spark.conceptA.category != spark.conceptB.category)
        #expect(spark.title.contains(" × "))
    }

    @Test func revealingTheDailySparkUsesItInTheCounter() async throws {
        let before = try await api.today()
        let spark = try #require(before.spark)
        #expect(spark.isPending)
        #expect(before.sparksToIgnite == 1 + before.quota.extraRemaining)
        try await api.revealSpark(id: spark.id)
        let after = try await api.today()
        // El mock (como `/today`) sigue contando la revelada en `quota.available`; el contador no.
        #expect(after.quota.available == before.quota.available)
        #expect(after.sparksToIgnite == after.quota.extraRemaining)
        // Si el servidor ya la descuenta, no se resta dos veces.
        let fixed = SparkQuota(available: after.quota.extraRemaining, total: after.quota.total, refillsAt: after.quota.refillsAt,
                               conceptsUntilExtra: after.quota.conceptsUntilExtra, extraRemaining: after.quota.extraRemaining)
        #expect(TodayState(spark: after.spark, quota: fixed, runwayDays: 10, conceptCount: 8).sparksToIgnite == after.quota.extraRemaining)
    }

    @Test func everyConceptBelongsToAKnownCategory() async throws {
        let categories = Set(try await api.categories())
        #expect(try await api.concepts().allSatisfy { $0.category.map(categories.contains) ?? false })
    }

    @Test func captureReusesAnExistingCategoryIgnoringAccentsAndCase() async throws {
        #expect(try await api.capture(thesis: "Idea", category: "ECONOMIA", source: .text).categoryCreated == false)
        #expect(try await api.capture(thesis: "Idea", category: "Astronomía", source: .text).categoryCreated == true)
    }

    @Test func capturedConceptsShowUpInTheVault() async throws {
        let result = try await api.capture(thesis: "Una idea nueva", category: "Música", source: .voice)
        #expect(try await api.concepts().contains { $0.id == result.conceptID })
    }

    @Test func savedSparkBecomesANeuronThatNeverMeetsItsParents() async throws {
        let spark = try #require(try await api.today().spark)
        let before = try await api.today()
        try await api.saveSpark(id: spark.id, projectID: nil)
        let neurons = try await api.concepts().filter { $0.sourceType == .spark }
        let neuron = try #require(neurons.first)
        #expect(neurons.count == 1)
        #expect(neuron.title == spark.title && neuron.originSparkID == spark.id)
        #expect(Set(neuron.originConceptIDs) == [spark.conceptA.id, spark.conceptB.id])
        // Mover la chispa no crea otra, y guardar chispas no da chispas extra.
        try await api.saveSpark(id: spark.id, projectID: nil)
        #expect(try await api.concepts().filter { $0.sourceType == .spark }.count == 1)
        let after = try await api.today()
        #expect(after.quota.extraRemaining == before.quota.extraRemaining)
        #expect(after.quota.conceptsUntilExtra == before.quota.conceptsUntilExtra)
        // Combinarla a mano con uno de sus padres no se puede.
        try await api.setPlanForDevelopment(.pro)
        await #expect(throws: LumbreAPIError.self) {
            _ = try await api.requestSpark(pick: (neuron.id, spark.conceptA.id))
        }
    }

    @Test func guestStartsEmptyAndNotOnboarded() async throws {
        let guest = MockLumbreAPI(latency: .zero, onboarded: false)
        let profile = try await guest.profile()
        #expect(profile.isGuest && !profile.isOnboarded)
        #expect(try await guest.concepts().isEmpty)
    }

    /// Free tiene la prueba del planificador (paso 103) en modo rápido; el plan profundo sigue siendo Pro.
    @Test func deepPlannerRequiresPro() async throws {
        let spark = try #require(try await api.today().spark)
        await #expect(throws: LumbreAPIError.proRequired) {
            for try await _ in api.sendPlannerMessage(sparkID: spark.id, text: "Hola", mode: .deep) {}
        }
        try await api.setPlanForDevelopment(.pro)
        var reply = ""
        for try await chunk in api.sendPlannerMessage(sparkID: spark.id, text: "Hola", mode: .deep) { reply += chunk }
        #expect(!reply.isEmpty)
        #expect(try await api.plannerMessages(sparkID: spark.id).count == 2)
    }

    @Test func freeHasOneProject() async throws {
        await #expect(throws: LumbreAPIError.tooManyProjects) { _ = try await api.createProject(name: "Otro") }
    }

    @Test func serverErrorsMapToFriendlyErrors() {
        #expect(LumbreAPIError(serverMessage: "quota_exceeded") == .quotaExceeded)
        #expect(LumbreAPIError(serverMessage: "pro_required") == .proRequired)
        #expect(LumbreAPIError(serverMessage: "algo_raro") == nil)
    }

    @Test func feedbackRawValuesMatchTheSchema() {
        #expect(SparkFeedback.allCases.map(\.rawValue) == ["obvious", "too_far", "irrelevant", "already_had"])
    }

    @Test func sparkTimeRoundTripsPostgres() {
        #expect(SparkTime(postgres: "09:30:00") == SparkTime(hour: 9, minute: 30))
        #expect(SparkTime(hour: 7, minute: 5).postgres == "07:05:00")
    }

    @Test func eventsNeverCarryFreeText() {
        let event = AnalyticsEvent.captureSubmitted(entry: "fab", sourceType: .link, distillRequested: true, offline: false, words: 45)
        #expect(event.name == "capture_submitted")
        #expect(event.properties["length_bucket"] == .string("30-199"))
    }

    // MARK: Volver sin culpa (paso 96)

    @Test func missedSparksShowAtMostThreeNewestFirst() async throws {
        let api = MockLumbreAPI(latency: .zero, missedSparks: true)
        let recent = try await api.recentSparks()
        let missed = TodayState.missedDailySparks(in: recent)
        #expect(missed.count == 3)
        #expect(missed.allSatisfy { $0.isPending && $0.mode == .daily })
        let days = missed.compactMap(\.scheduledFor)
        #expect(days == days.sorted(by: >))
        // La cuarta, la más vieja, sigue en la lista de anteriores.
        #expect(recent.filter { $0.isPending && $0.mode == .daily }.count == 4)
    }

    @Test func todaysDailyAndOpenedSparksAreNotMissed() {
        let today = MockData.todaySpark
        let opened = MockData.recentSparks
        #expect(TodayState.missedDailySparks(in: [today] + opened).isEmpty)
    }

    @Test func lettingASparkGoTakesItOutOfTheReview() async throws {
        let api = MockLumbreAPI(latency: .zero, missedSparks: true)
        let first = try #require(TodayState.missedDailySparks(in: try await api.recentSparks()).first)
        try await api.revealSpark(id: first.id)
        let after = TodayState.missedDailySparks(in: try await api.recentSparks())
        #expect(!after.contains { $0.id == first.id })
        #expect(after.count == 3)
    }

    @Test func catchUpEventsCarryNoContent() {
        let shown = AnalyticsEvent.catchUpShown(count: 3)
        #expect(shown.name == "catch_up_shown")
        #expect(shown.properties == ["count": .int(3)])
        let action = AnalyticsEvent.catchUpAction(action: "skipped", position: 2)
        #expect(action.name == "catch_up_action")
        #expect(action.properties == ["action": .string("skipped"), "position": .int(2)])
    }

    /// Auditoría P5: el principio se corrige; vacío lo borra y los espacios se colapsan como en /concept.
    @Test func thePrincipleCanBeCorrected() async throws {
        let api = MockLumbreAPI(latency: .zero)
        let concept = try #require(try await api.concepts().first)
        let fixed = try await api.updateConcept(id: concept.id, ConceptUpdate(principle: "  Lo escaso  se cuida más. "))
        #expect(fixed.principle == "Lo escaso se cuida más.")
        let cleared = try await api.updateConcept(id: concept.id, ConceptUpdate(principle: "  "))
        #expect(cleared.principle == nil)
        #expect(ConceptUpdate.cleanPrinciple("a\n b") == "a b")
    }
}
