import Foundation
import Testing
@testable import LumbreCore

/// Tu año en ganchos (flag `year_in_hooks`): cuáles van, qué año se cuenta y cuándo se ofrece en Hoy.
@Suite struct YearInHooksTests {
    private func spark(_ n: Int, aimed: Bool = false) -> Spark {
        let a = Concept(category: nil, title: "A\(n)", thesis: "a", sourceType: .text, createdAt: .now)
        let b = Concept(category: nil, title: "B\(n)", thesis: "b", sourceType: .text, createdAt: .now)
        return Spark(conceptA: a, conceptB: b, title: "Gancho \(n)", body: "Idea \(n)", status: .saved,
                     aimedProject: aimed ? ProjectRef(id: UUID(), name: "P") : nil, createdAt: .now)
    }

    @Test func picksThoseThatBitThenAimedThenRecent() {
        // Del más reciente al más viejo, como llegan.
        let saved = (1...9).map { spark($0, aimed: $0 == 4 || $0 == 8) }
        let done: Set<Spark.ID> = [saved[6].id, saved[2].id]
        let hooks = YearInHooks.pick(saved: saved, done: done)
        #expect(hooks.count == YearInHooks.maximum)
        #expect(hooks.map(\.title) == ["Gancho 3", "Gancho 7", "Gancho 4", "Gancho 8", "Gancho 1", "Gancho 2"])
        #expect(hooks.map(\.reason) == [.picked, .picked, .aimed, .aimed, .recent, .recent])
        #expect(hooks[0].conceptA == "A3" && hooks[0].conceptB == "B3")
    }

    @Test func withFewerThanThreeSavedItWaits() {
        let two = YearInHooks.make(year: 2026, saved: [spark(1), spark(2)], done: [])
        #expect(!two.hasEnough)
        #expect(two.hooks.count == 2)
        #expect(YearInHooks.make(year: 2026, saved: [spark(1), spark(2), spark(3)], done: []).hasEnough)
    }

    @Test func inJanuaryItTellsTheYearThatEnded() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/Argentina/Buenos_Aires")!
        let date = { (m: Int, d: Int) in calendar.date(from: DateComponents(year: 2027, month: m, day: d, hour: 10))! }
        #expect(YearInHooks.year(for: date(1, 20), calendar: calendar) == 2026)
        #expect(YearInHooks.year(for: date(12, 20), calendar: calendar) == 2027)
        #expect(YearInHooks.isSeason(date(12, 15), calendar: calendar))
        #expect(YearInHooks.isSeason(date(1, 31), calendar: calendar))
        #expect(!YearInHooks.isSeason(date(12, 14), calendar: calendar))
        #expect(!YearInHooks.isSeason(date(2, 1), calendar: calendar))
        let bounds = YearInHooks.bounds(of: 2026, calendar: calendar)!
        #expect(calendar.dateComponents([.year, .month, .day], from: bounds.start) == DateComponents(year: 2026, month: 1, day: 1))
        #expect(calendar.dateComponents([.year, .month, .day], from: bounds.end) == DateComponents(year: 2027, month: 1, day: 1))
    }

    @Test func theMockBringsAYearWithABite() async throws {
        let full = try await MockLumbreAPI(latency: .zero).yearInHooks(year: 2026)
        #expect(full.hasEnough)
        #expect(full.hooks.first?.reason == .picked)
        let few = try await MockLumbreAPI(latency: .zero, fewYearHooks: true).yearInHooks(year: 2026)
        #expect(!few.hasEnough)
    }

    @Test func flagAndEvents() {
        #expect(FeatureFlag(rawValue: "year_in_hooks") == .yearInHooks)
        #expect(FeatureFlag.yearInHooks.defaultValue)
        #expect(AnalyticsEvent.yearInHooksOpened(entry: "profile").name == "year_in_hooks_opened")
        let shared = AnalyticsEvent.yearInHooksShared(format: "print", hooks: 6)
        #expect(shared.name == "year_in_hooks_shared")
        #expect(shared.properties == ["format": .string("print"), "hooks": .int(6)])
    }
}
