import Foundation
import Testing
@testable import LumbreCore

/// Segunda chance del primer gancho (paso 104): la regla, el contrato y el mock.
@Suite struct FirstSparkRetryTests {
    @Test func followsTheBackendRule() {
        #expect(TodayState.firstRetries(statuses: []) == 0)
        #expect(TodayState.firstRetries(statuses: [.discarded]) == 2)
        #expect(TodayState.firstRetries(statuses: [.discarded, .discarded]) == 1)
        #expect(TodayState.firstRetries(statuses: [.discarded, .discarded, .discarded]) == 0)
        #expect(TodayState.firstRetries(statuses: [.saved]) == 0)
        #expect(TodayState.firstRetries(statuses: [.discarded, .pending]) == 0)
    }

    @Test func offersFromTheFirstHookOnwards() {
        #expect(TodayState.offeredRetries(statuses: [.pending]) == 2)
        #expect(TodayState.offeredRetries(statuses: [.discarded]) == 2)
        #expect(TodayState.offeredRetries(statuses: [.pending, .discarded]) == 1)
        #expect(TodayState.offeredRetries(statuses: [.saved]) == 0)
        #expect(TodayState.offeredRetries(statuses: [.pending, .saved]) == 0)
        #expect(TodayState.offeredRetries(statuses: [.pending, .discarded, .discarded]) == 0)
    }

    @Test func decodesFirstRetriesAndDefaultsToZero() throws {
        let quota = #""quota": {"available": 0, "total": 1, "refills_at": "2026-12-31T11:00:00Z", "concepts_until_extra": 0, "extra_remaining": 0}"#
        let with = try LumbreJSON.decoder().decode(TodayDTO.self, from: Data(#"{"spark": null, \#(quota), "extras": [], "runway_days": 9, "concept_count": 12, "first_retries": 2}"#.utf8))
        #expect(with.model.firstRetries == 2)
        let without = try LumbreJSON.decoder().decode(TodayDTO.self, from: Data(#"{"spark": null, \#(quota), "extras": [], "runway_days": 9, "concept_count": 12}"#.utf8))
        #expect(without.model.firstRetries == 0)
    }

    @Test func mockGivesTwoMoreAfterTheFirstIsDiscarded() async throws {
        let api = MockLumbreAPI(latency: .zero, firstSpark: true)
        let first = try #require(try await api.today().spark)
        #expect(try await api.today().firstRetries == 2)
        await #expect(throws: LumbreAPIError.self) { try await api.requestFirstSparkRetry() }
        try await api.sendFeedback(sparkID: first.id, feedback: .obvious)
        #expect(try await api.today().firstRetries == 2)

        let second = try await api.requestFirstSparkRetry()
        #expect(second.mode == .extra)
        #expect(try await api.today().firstRetries == 1)
        try await api.sendFeedback(sparkID: second.id, feedback: .irrelevant)
        #expect(try await api.today().firstRetries == 1)

        let third = try await api.requestFirstSparkRetry()
        try await api.sendFeedback(sparkID: third.id, feedback: .obvious)
        #expect(try await api.today().firstRetries == 0)
        await #expect(throws: LumbreAPIError.self) { try await api.requestFirstSparkRetry() }
    }
}
