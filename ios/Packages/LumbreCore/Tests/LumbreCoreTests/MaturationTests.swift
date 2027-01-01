import Foundation
import Testing
@testable import LumbreCore

/// El tiempo como ingrediente (flag `time_ingredient`).
@Suite struct MaturationTests {
    let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/Argentina/Buenos_Aires")!
        return calendar
    }()

    private func date(_ y: Int, _ m: Int, _ d: Int) -> Date {
        calendar.date(from: DateComponents(year: y, month: m, day: d, hour: 12))!
    }

    private func concept(_ saved: Date) -> Concept {
        Concept(category: nil, title: "Hallazgo", thesis: "Tesis.", sourceType: .text, createdAt: saved)
    }

    @Test func ageInMonthsThenYears() {
        let now = date(2026, 12, 31)
        #expect(Maturation.age(of: date(2026, 12, 10), now: now, calendar: calendar) == nil)
        #expect(Maturation.age(of: date(2026, 11, 30), now: now, calendar: calendar) == .months(1))
        #expect(Maturation.age(of: date(2025, 10, 15), now: now, calendar: calendar) == .months(14))
        #expect(Maturation.age(of: date(2025, 12, 31), now: now, calendar: calendar) == .months(12))
        #expect(Maturation.age(of: date(2024, 12, 31), now: now, calendar: calendar) == .years(2))
        #expect(Maturation.age(of: date(2024, 6, 1), now: now, calendar: calendar) == .years(2))
    }

    @Test func rowShowsOnlyAfterAboutThreeMonths() {
        let now = date(2026, 12, 31)
        #expect(Maturation.rowAge(of: date(2026, 10, 15), now: now, calendar: calendar) == nil)
        #expect(Maturation.rowAge(of: date(2026, 9, 20), now: now, calendar: calendar) == .months(3))
    }

    @Test func waitedWhenAnOldFindMeetsARecentOne() throws {
        let at = date(2026, 12, 31)
        let old = concept(date(2025, 10, 15)), recent = concept(date(2026, 12, 20))
        let spark = Spark(conceptA: recent, conceptB: old, title: "t", body: "b", createdAt: at)
        let waited = try #require(Maturation.waited(spark, calendar: calendar))
        #expect(waited.concept.id == old.id)
        #expect(waited.age == .months(14))
    }

    @Test func noWaitWhenBothAreFromTheSameTime() {
        let at = date(2026, 12, 31)
        // Los dos viejos: no es "uno viejo con uno reciente".
        let bothOld = Spark(conceptA: concept(date(2025, 1, 1)), conceptB: concept(date(2025, 3, 1)), title: "t", body: "b", createdAt: at)
        #expect(Maturation.waited(bothOld, calendar: calendar) == nil)
        // Los dos recientes.
        let bothNew = Spark(conceptA: concept(date(2026, 12, 1)), conceptB: concept(date(2026, 12, 20)), title: "t", body: "b", createdAt: at)
        #expect(Maturation.waited(bothNew, calendar: calendar) == nil)
        // El viejo no llega a seis meses.
        let almost = Spark(conceptA: concept(date(2026, 8, 1)), conceptB: concept(date(2026, 12, 20)), title: "t", body: "b", createdAt: at)
        #expect(Maturation.waited(almost, calendar: calendar) == nil)
    }

    @Test func flag() {
        #expect(FeatureFlag(rawValue: "time_ingredient") == .timeIngredient)
        #expect(FeatureFlag.timeIngredient.defaultValue)
    }
}
