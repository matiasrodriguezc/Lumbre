import Foundation
import Testing
@testable import LumbreCore

/// Prueba del planificador en free (paso 103): la fila de `planner_trial`, el modelo, el mock y los eventos.
@Suite struct PlannerTrialTests {
    let a = UUID(uuidString: "A0000000-0000-4000-8000-0000000000A1")!
    let b = UUID(uuidString: "A0000000-0000-4000-8000-0000000000B1")!

    @Test func decodesTheTrialRow() throws {
        let unused = try JSONDecoder().decode([PlannerTrialDTO].self, from: Data(#"[{"spark_id": null, "spark_title": null, "remaining": 10, "total": 10}]"#.utf8))
        #expect(unused.first?.model == PlannerTrial(sparkID: nil, sparkTitle: nil, remaining: 10, total: 10))
        let used = try JSONDecoder().decode([PlannerTrialDTO].self, from: Data(#"[{"spark_id": "a0000000-0000-4000-8000-0000000000a1", "spark_title": "Podcast × ruinas", "remaining": 0, "total": 10}]"#.utf8))
        #expect(used.first?.model.sparkID == a)
        #expect(used.first?.model.isExhausted == true)
        // Pro no tiene fila.
        #expect(try JSONDecoder().decode([PlannerTrialDTO].self, from: Data("[]".utf8)).first == nil)
    }

    @Test func coversOnlyTheFirstSpark() {
        let unused = PlannerTrial(sparkID: nil, sparkTitle: nil, remaining: 10, total: 10)
        #expect(unused.isUnused)
        #expect(unused.covers(a) && unused.covers(b))
        let started = unused.consumed(by: a)
        #expect(started.sparkID == a && started.remaining == 9)
        #expect(started.covers(a))
        #expect(!started.covers(b))
        #expect(PlannerTrial(sparkID: a, sparkTitle: nil, remaining: 1, total: 10).consumed(by: a).isExhausted)
    }

    private func send(_ api: MockLumbreAPI, _ spark: UUID, mode: PlannerMode = .quick) async throws {
        for try await _ in api.sendPlannerMessage(sparkID: spark, text: "Hola", mode: mode, method: .free, lens: nil) {}
    }

    @Test func mockGivesFreeOneThreadOfTenMessages() async throws {
        let api = MockLumbreAPI(latency: .zero, plan: .free)
        #expect(try await api.plannerTrial()?.isUnused == true)
        await #expect(throws: LumbreAPIError.proRequired) { try await send(api, a, mode: .deep) }
        try await send(api, a)
        let trial = try #require(try await api.plannerTrial())
        #expect(trial.sparkID == a && trial.remaining == 9)
        await #expect(throws: LumbreAPIError.proRequired) { try await send(api, b) }
        for _ in 0..<9 { try await send(api, a) }
        #expect(try await api.plannerTrial()?.isExhausted == true)
        await #expect(throws: LumbreAPIError.quotaExceeded) { try await send(api, a) }
        #expect(try await api.credits().first { $0.kind == .planner }?.period == "total")
    }

    @Test func proHasNoTrial() async throws {
        let api = MockLumbreAPI(latency: .zero, plan: .pro)
        #expect(try await api.plannerTrial() == nil)
        try await send(api, a)
        try await send(api, b)
    }

    @Test func trialEventsAndFlag() {
        #expect(FeatureFlag.freePlannerTrial.rawValue == "free_planner_trial")
        #expect(AnalyticsEvent.plannerTrialNoticeShown.name == "planner_trial_notice_shown")
        #expect(AnalyticsEvent.plannerTrialNoticeShown.properties.isEmpty)
        #expect(AnalyticsEvent.plannerTrialEnded(sparkMessages: 10).name == "planner_trial_ended")
        #expect(AnalyticsEvent.plannerTrialEnded(sparkMessages: 10).properties["messages"] == .int(10))
    }
}
