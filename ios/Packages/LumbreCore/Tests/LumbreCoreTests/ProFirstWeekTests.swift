import Foundation
import Testing
@testable import LumbreCore

/// Pro cierra el ciclo (flag `pro_close_loop`): qué tarjeta toca cada día de la primera semana de Pro.
@Suite(.serialized) struct ProFirstWeekTests {
    let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/Argentina/Buenos_Aires")!
        return calendar
    }()

    func date(_ day: Int, hour: Int = 10) -> Date {
        calendar.date(from: DateComponents(year: 2027, month: 1, day: day, hour: hour))!
    }

    @Test func triggersMapToTheReason() {
        #expect(ProFirstWeek.Use(trigger: "planner_trial_end") == .planner)
        #expect(ProFirstWeek.Use(trigger: "settings") == .planner)
        #expect(ProFirstWeek.Use(trigger: "stuck") == .stuck)
        #expect(ProFirstWeek.Use(trigger: "combine_with") == .pick)
        #expect(ProFirstWeek.Use(trigger: "extra_sparks") == .extra)
        #expect(ProFirstWeek.Use(trigger: "distill") == .distill)
        #expect(ProFirstWeek.Use(trigger: "import_notes") == .imports)
        #expect(ProFirstWeek.Use(trigger: "projects") == .projects)
    }

    /// Días de calendario: comprar a las 23 y abrir a las 9 del otro día ya es el día 2.
    @Test func daysAreCalendarDays() {
        let state = ProFirstWeek.State(startedAt: date(4, hour: 23), trigger: "planner")
        #expect(ProFirstWeek.day(of: state, now: date(4, hour: 23), calendar: calendar) == 1)
        #expect(ProFirstWeek.day(of: state, now: date(5, hour: 9), calendar: calendar) == 2)
        #expect(ProFirstWeek.day(of: state, now: date(11), calendar: calendar) == 8)
    }

    @Test func reasonOnDaysTwoToThreeAndSixToSeven() {
        let state = ProFirstWeek.State(startedAt: date(1), trigger: "stuck")
        func card(_ day: Int) -> ProFirstWeek.Card? { ProFirstWeek.card(for: state, used: [], now: date(day), calendar: calendar) }
        #expect(card(1) == nil)
        #expect(card(2) == .init(stage: .reason, use: .stuck, reason: .stuck))
        #expect(card(3)?.stage == .reason)
        #expect(card(6) == .init(stage: .reasonAgain, use: .stuck, reason: .stuck))
        #expect(card(7)?.stage == .reasonAgain)
        #expect(card(8) == nil)
    }

    /// Entre medio, otro uso de Pro: el primero que no probó y que no es el motivo (ni su familia).
    @Test func otherUseIsOneNotTriedYet() {
        let planner = ProFirstWeek.State(startedAt: date(1), trigger: "planner")
        #expect(ProFirstWeek.card(for: planner, used: [], now: date(4), calendar: calendar)?.use == .pick)
        #expect(ProFirstWeek.card(for: planner, used: [.pick], now: date(5), calendar: calendar)?.use == .projects)
        let stuck = ProFirstWeek.State(startedAt: date(1), trigger: "stuck")
        #expect(ProFirstWeek.card(for: stuck, used: [.planner, .pick], now: date(4), calendar: calendar)?.use == .distill)
        let all: Set<ProFirstWeek.Use> = [.pick, .projects, .distill, .extra]
        #expect(ProFirstWeek.card(for: planner, used: all, now: date(4), calendar: calendar) == nil)
    }

    @Test func eachStageShowsOnce() {
        var state = ProFirstWeek.State(startedAt: date(1), trigger: "distill")
        #expect(ProFirstWeek.card(for: state, used: [], now: date(2), calendar: calendar) != nil)
        state.shown.insert(.reason)
        #expect(ProFirstWeek.card(for: state, used: [], now: date(3), calendar: calendar) == nil)
        #expect(ProFirstWeek.card(for: nil, used: [], now: date(3), calendar: calendar) == nil)
    }

    /// Los usos se leen de los eventos que ya existen, sin contenido del usuario.
    @Test func usesComeFromEvents() {
        #expect(ProFirstWeek.use(of: .plannerOpened(entry: "spark_detail")) == .planner)
        #expect(ProFirstWeek.use(of: .sparkExtraRequested(mode: .pick, source: "pro")) == .pick)
        #expect(ProFirstWeek.use(of: .sparkExtraRequested(mode: .extra, source: "pro")) == .extra)
        #expect(ProFirstWeek.use(of: .sparkExtraRequested(mode: .extra, source: "earned")) == nil)
        #expect(ProFirstWeek.use(of: .captureSubmitted(entry: "fab", sourceType: .link, distillRequested: true, offline: false, words: 3)) == .distill)
        #expect(ProFirstWeek.use(of: .captureSubmitted(entry: "fab", sourceType: .text, distillRequested: false, offline: false, words: 3)) == nil)
        #expect(ProFirstWeek.use(of: .projectSaved(created: true, hasProblem: true, aimed: false)) == .projects)
        #expect(FeatureFlag(rawValue: "pro_close_loop") == .proCloseLoop)
        #expect(FeatureFlag.proCloseLoop.defaultValue)
    }

    @Test func startAndMarkShownPersist() {
        let keys = [ProFirstWeek.stateKey, ProFirstWeek.usedKey]
        let saved = keys.map { UserDefaults.standard.object(forKey: $0) }
        defer { for (key, value) in zip(keys, saved) { UserDefaults.standard.set(value, forKey: key) } }

        ProFirstWeek.start(trigger: "combine_with", at: date(1))
        #expect(ProFirstWeek.state?.reason == .pick)
        ProFirstWeek.markShown(.reason)
        #expect(ProFirstWeek.state?.shown == [.reason])
        UserDefaults.standard.removeObject(forKey: ProFirstWeek.usedKey)
        ProFirstWeek.note(screen: "stuck")
        #expect(ProFirstWeek.used == [.stuck])
    }
}
