import Foundation
import Testing
@testable import LumbreCore

/// Auditoría del 31/12/2026, producto: la elección propia en Tu semana (P7, P9), qué pasó y por qué en el seguimiento
/// (P8) y las palabras de tu gusto (P11).
@Suite struct ProductAuditTests {
    let decoder = LumbreJSON.decoder(dayTimeZone: TimeZone(identifier: "America/Argentina/Buenos_Aires")!)

    @Test func theSummaryBringsTheOwnChoiceOnlyIfItIsInTheList() throws {
        func json(chosen: String) -> String {
            """
            { "summary": { "id": "c0000000-0000-4000-8000-000000000001", "week_of": "2026-12-27",
              "sparks": [{ "spark_id": "a0000000-0000-4000-8000-000000000001", "title": "Uno", "insight": "i", "idea": "i", "pieces": "p", "distinct": "d" },
                         { "spark_id": "a0000000-0000-4000-8000-000000000002", "title": "Dos", "insight": "i", "idea": "i", "pieces": "p", "distinct": "d" }],
              "recommendation": { "spark_id": "a0000000-0000-4000-8000-000000000001", "reasons": ["Una.", "Dos."] },
              "chosen_spark_id": \(chosen),
              "created_at": "2026-12-27T12:00:00Z" } }
            """
        }
        let chosen = try #require(try decoder.decode(WeeklyEnvelopeDTO.self, from: Data(json(chosen: #""a0000000-0000-4000-8000-000000000002""#).utf8)).summary?.model)
        #expect(chosen.chosen?.title == "Dos")
        let none = try #require(try decoder.decode(WeeklyEnvelopeDTO.self, from: Data(json(chosen: "null").utf8)).summary?.model)
        #expect(none.chosenSparkID == nil)
        let foreign = try #require(try decoder.decode(WeeklyEnvelopeDTO.self, from: Data(json(chosen: #""a0000000-0000-4000-8000-000000000009""#).utf8)).summary?.model)
        #expect(foreign.chosenSparkID == nil)
    }

    @Test func choosingCountsTheWeeksAndShowsUpInTheSummary() async throws {
        let api = MockLumbreAPI(latency: .zero, weekly: true, weeklyChoices: 2)
        let summary = try #require(try await api.weeklySummary())
        let other = try #require(summary.sparks.last)
        #expect(try await api.chooseWeeklySpark(summaryID: summary.id, sparkID: other.sparkID) == 3)
        // Cambiar de idea la misma semana no suma otra.
        #expect(try await api.chooseWeeklySpark(summaryID: summary.id, sparkID: other.sparkID) == 3)
        #expect(try await api.weeklySummary()?.chosenSparkID == other.sparkID)
        await #expect(throws: LumbreAPIError.self) { try await api.chooseWeeklySpark(summaryID: summary.id, sparkID: UUID()) }
    }

    @Test func notesAndReasonsAreKeptForThePrinciples() async throws {
        let api = MockLumbreAPI(latency: .zero, weekly: true)
        let followup = try #require(try await api.pendingFollowup())
        try await api.answerFollowup(id: followup.id, answer: .dropped)
        try await api.annotateFollowup(id: followup.id, note: "  Era  más grande de lo que creía. ", reason: .tooBig)
        let notes = try await api.followupNotes()
        #expect(notes.count == 1)
        #expect(notes.first?.note == "Era más grande de lo que creía.")
        #expect(notes.first?.reason == .tooBig)
    }

    @Test func doneDoesNotCarryAReasonAndEmptyNotesAreNotKept() async throws {
        let api = MockLumbreAPI(latency: .zero, weekly: true)
        let followup = try #require(try await api.pendingFollowup())
        try await api.answerFollowup(id: followup.id, answer: .done)
        try await api.annotateFollowup(id: followup.id, note: "   ", reason: nil)
        #expect(try await api.followupNotes().isEmpty)
        try await api.annotateFollowup(id: followup.id, note: "Lo probé con amigos.", reason: .noTime)
        #expect(try await api.followupNotes().first?.reason == nil)
    }

    @Test func notesAreCleanedAndCapped() {
        #expect(FollowupNote.clean("  hola \n  mundo ") == "hola mundo")
        #expect(FollowupNote.clean("   ") == nil)
        #expect(FollowupNote.clean(String(repeating: "a", count: 400))?.count == FollowupNote.noteLimit)
        #expect(FollowupReason.allCases.map(\.rawValue) == ["no_time", "lost_interest", "too_big", "found_better", "other"])
    }

    @Test func decodesNotesAndTaste() throws {
        let notes = """
        [{ "spark_title": "Podcast × ruinas", "answer": "dropped", "note": null, "reason": "found_better", "answered_at": "2026-12-27T12:00:00Z" },
         { "spark_title": "Otra", "answer": "weird", "note": "x", "reason": null, "answered_at": null }]
        """
        let decoded = try decoder.decode([FollowupNoteDTO].self, from: Data(notes.utf8)).compactMap(\.model)
        #expect(decoded.count == 1)
        #expect(decoded.first?.reason == .foundBetter)
        let taste = try decoder.decode([TasteTermDTO].self, from: Data(#"[{ "term": "ritmo", "mentions": 4 }]"#.utf8))
        #expect(taste.first?.mentions == 4)
    }

    @Test func tasteOnlyWithTheArgument() async throws {
        #expect(try await MockLumbreAPI(latency: .zero).tasteEcho().isEmpty)
        #expect(try await MockLumbreAPI(latency: .zero, taste: true).tasteEcho().first?.mentions == 4)
    }

    @Test func newFlagsAndEvents() {
        #expect(FeatureFlag.oneSecondaryCard.rawValue == "one_secondary_card")
        #expect(FeatureFlag.widgetInvite.rawValue == "widget_invite")
        #expect(FeatureFlag.weeklyChoiceFirst.rawValue == "weekly_choice_first")
        #expect(FeatureFlag.followupNotes.rawValue == "followup_notes")
        #expect(FeatureFlag.tasteEcho.rawValue == "taste_echo")
        #expect(AnalyticsEvent.secondaryCardShown(kind: "taste").properties == ["kind": .string("taste")])
        #expect(AnalyticsEvent.secondaryCardAction(kind: "widget", action: "dismissed").name == "secondary_card_action")
    }
}
