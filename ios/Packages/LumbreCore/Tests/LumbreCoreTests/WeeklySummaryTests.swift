import Foundation
import Testing
@testable import LumbreCore

/// Resumen semanal y seguimiento (paso 102): la respuesta de `/weekly-summary`, las filas de `pending_followup`,
/// el mock y los eventos.
@Suite struct WeeklySummaryTests {
    let decoder = LumbreJSON.decoder(dayTimeZone: TimeZone(identifier: "America/Argentina/Buenos_Aires")!)

    private func item(_ id: String, _ title: String) -> String {
        """
        { "spark_id": "\(id)", "title": "\(title)", "insight": "Hay insight.", "idea": "Es una idea.",
          "pieces": "Un piloto y un mapa.", "distinct": "Se distingue." }
        """
    }

    @Test func decodesTheWeeklySummary() throws {
        let json = """
        { "summary": {
            "id": "c0000000-0000-4000-8000-000000000001",
            "week_of": "2026-12-27",
            "sparks": [\(item("a0000000-0000-4000-8000-000000000001", "Podcast × ruinas")), \(item("a0000000-0000-4000-8000-000000000002", "Huerta × bitácora"))],
            "recommendation": { "spark_id": "a0000000-0000-4000-8000-000000000002",
                                "reasons": ["Va con tu principio.", "Da para más piezas.", "Se distingue.", "Una cuarta que sobra."] },
            "created_at": "2026-12-27T12:00:00.123456+00:00"
        } }
        """
        let summary = try #require(try decoder.decode(WeeklyEnvelopeDTO.self, from: Data(json.utf8)).summary?.model)
        #expect(summary.weekOf == "2026-12-27")
        #expect(summary.sparks.map(\.title) == ["Podcast × ruinas", "Huerta × bitácora"])
        #expect(summary.recommended?.title == "Huerta × bitácora")
        #expect(summary.recommendation.reasons.count == 3)
    }

    @Test func nullOrIncompleteSummariesShowNothing() throws {
        #expect(try decoder.decode(WeeklyEnvelopeDTO.self, from: Data(#"{ "summary": null }"#.utf8)).summary == nil)
        // La recomendada no está entre las chispas.
        let foreign = """
        { "summary": { "id": "c0000000-0000-4000-8000-000000000002", "week_of": "2026-12-27",
          "sparks": [\(item("a0000000-0000-4000-8000-000000000001", "Uno")), \(item("a0000000-0000-4000-8000-000000000002", "Dos"))],
          "recommendation": { "spark_id": "a0000000-0000-4000-8000-000000000009", "reasons": ["Una.", "Dos."] },
          "created_at": "2026-12-27T12:00:00Z" } }
        """
        #expect(try decoder.decode(WeeklyEnvelopeDTO.self, from: Data(foreign.utf8)).summary?.model == nil)
        // Una sola chispa no se compara.
        let single = """
        { "summary": { "id": "c0000000-0000-4000-8000-000000000003", "week_of": "2026-12-27",
          "sparks": [\(item("a0000000-0000-4000-8000-000000000001", "Uno"))],
          "recommendation": { "spark_id": "a0000000-0000-4000-8000-000000000001", "reasons": ["Una.", "Dos."] },
          "created_at": "2026-12-27T12:00:00Z" } }
        """
        #expect(try decoder.decode(WeeklyEnvelopeDTO.self, from: Data(single.utf8)).summary?.model == nil)
    }

    @Test func decodesThePendingFollowup() throws {
        let json = """
        [{ "id": "d0000000-0000-4000-8000-000000000001", "spark_id": "a0000000-0000-4000-8000-000000000001",
           "spark_title": "Podcast × ruinas", "attempt": 2, "due_at": "2026-12-27T12:00:00Z" }]
        """
        let followup = try #require(try decoder.decode([IdeaFollowupDTO].self, from: Data(json.utf8)).first?.model)
        #expect(followup.sparkTitle == "Podcast × ruinas")
        #expect(followup.attempt == 2)
    }

    @Test func answersAndWhichOnesCloseTheIdea() {
        #expect(FollowupAnswer.allCases.map(\.rawValue) == ["done", "not_yet", "dropped"])
        #expect(FollowupAnswer.done.closesIdea)
        #expect(FollowupAnswer.dropped.closesIdea)
        #expect(!FollowupAnswer.notYet.closesIdea)
    }

    @Test func mockWeeklyRecommendsASavedSparkAndAnsweringClearsTheFollowup() async throws {
        let api = MockLumbreAPI(latency: .zero, weekly: true)
        let summary = try #require(try await api.weeklySummary())
        #expect(summary.sparks.count >= 2)
        #expect(summary.recommended != nil)
        #expect(summary.recommendation.reasons.count >= 2)

        let followup = try #require(try await api.pendingFollowup())
        #expect(followup.attempt == 1)
        try await api.answerFollowup(id: followup.id, answer: .done)
        #expect(try await api.pendingFollowup() == nil)
    }

    @Test func mockWithoutTheArgumentOrWithoutAIConsentHasNothing() async throws {
        let plain = MockLumbreAPI(latency: .zero)
        #expect(try await plain.weeklySummary() == nil)
        #expect(try await plain.pendingFollowup() == nil)
        let noConsent = MockLumbreAPI(latency: .zero, weekly: true)
        try await noConsent.setAIConsent(false)
        #expect(try await noConsent.weeklySummary() == nil)
    }

    @Test func eventsCarryCountsAndNeverContent() {
        #expect(AnalyticsEvent.weeklySummaryShown(sparks: 3).name == "weekly_summary_shown")
        #expect(AnalyticsEvent.weeklySummaryOpened(sparks: 3).properties["sparks"] == .int(3))
        #expect(AnalyticsEvent.weeklySummarySparkOpened(recommended: true).properties["recommended"] == .bool(true))
        #expect(AnalyticsEvent.ideaFollowupShown(attempt: 2).properties == ["attempt": .int(2)])
        #expect(FeatureFlag.weeklySummary.rawValue == "weekly_summary")
    }
}
