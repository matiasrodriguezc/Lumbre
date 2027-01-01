import Foundation
import Testing
@testable import LumbreCore

@Suite struct CraftTests {
    @Test func tenLessonsInThreeLevelsInOrder() {
        #expect(CraftLesson.allCases.count == 10)
        #expect(CraftLesson.allCases.map(\.number) == Array(1...10))
        // Los niveles no retroceden a lo largo del camino.
        let levels = CraftLesson.allCases.map(\.level.rawValue)
        #expect(levels == levels.sorted())
        #expect(Set(levels) == [1, 2, 3])
        // Ids estables para analytics: minúsculas y guiones bajos.
        for lesson in CraftLesson.allCases {
            #expect(lesson.id.allSatisfy { $0.isLowercase || $0 == "_" })
        }
    }

    /// Se abren haciendo, no con el tiempo (las reglas del pedido: la 2 con 5 hallazgos, la 4 con 7 ganchos abiertos,
    /// la 6 con el planificador y la 8 con un ¡Picó!).
    @Test func unlockRules() {
        #expect(CraftLesson.rawMaterial.requirement == .none)
        #expect(CraftLesson.principle.requirement == .discoveries(5))
        #expect(CraftLesson.incubation.requirement == .hooksOpened(7))
        #expect(CraftLesson.smallestTest.requirement == .plannedIdeas(1))
        #expect(CraftLesson.critique.requirement == .picks(1))
    }

    @Test func newPersonOnlyHasTheFirstLesson() {
        let path = CraftPath(progress: .empty, read: [])
        #expect(path.unlocked == [.rawMaterial])
        #expect(path.state(of: .rawMaterial) == .open)
        #expect(path.state(of: .principle) == .locked)
        #expect(path.isStarted(.gather))
        #expect(!path.isStarted(.test))
        // La primera está desde el día uno: no se anuncia en Hoy.
        #expect(path.toAnnounce(announced: []) == nil)
    }

    @Test func statesAndRemaining() {
        let progress = CraftProgress(discoveries: 5, hooksOpened: 3)
        let path = CraftPath(progress: progress, read: [.rawMaterial])
        #expect(path.state(of: .rawMaterial) == .done)
        #expect(path.state(of: .principle) == .open)
        #expect(path.state(of: .distantFields) == .open)
        #expect(path.state(of: .incubation) == .locked)
        #expect(CraftLesson.incubation.requirement.remaining(in: progress) == 4)
        #expect(CraftLesson.principle.requirement.remaining(in: progress) == 0)
        #expect(CraftLesson.taste.requirement.remaining(in: progress) == 10)
    }

    /// Hoy anuncia una lección nueva una sola vez: la primera abierta que no se leyó ni se anunció.
    @Test func announceOncePerLesson() {
        let progress = CraftProgress(discoveries: 6, hooksOpened: 1)
        var path = CraftPath(progress: progress, read: [])
        #expect(path.toAnnounce(announced: []) == .principle)
        #expect(path.toAnnounce(announced: [.principle]) == .distantFields)
        #expect(path.toAnnounce(announced: [.principle, .distantFields]) == nil)
        // Leída desde Perfil antes de anunciarse: tampoco.
        path = CraftPath(progress: progress, read: [.principle])
        #expect(path.toAnnounce(announced: []) == .distantFields)
    }

    @Test func storedSetsRoundTrip() {
        let lessons: Set<CraftLesson> = [.taste, .rawMaterial, .letGo]
        let stored = CraftPath.encode(lessons)
        #expect(stored == "raw_material,taste,let_go")
        #expect(CraftPath.decode(stored) == lessons)
        #expect(CraftPath.decode("") == [])
        #expect(CraftPath.decode("raw_material,lo_que_sea") == [.rawMaterial])
    }

    @Test func progressDecodesFromTheRPC() throws {
        let json = #"[{"discoveries":12,"hooks_opened":8,"hooks_saved":2,"hooks_let_go":1,"planned_ideas":1,"picks":0,"principles":2}]"#
        let rows = try LumbreJSON.decoder().decode([CraftProgress].self, from: Data(json.utf8))
        #expect(rows.first == CraftProgress(discoveries: 12, hooksOpened: 8, hooksSaved: 2, hooksLetGo: 1, plannedIdeas: 1, picks: 0, principles: 2))
    }

    @Test func flagAndEvents() {
        #expect(FeatureFlag(rawValue: "craft_levels") == .craftLevels)
        #expect(FeatureFlag.craftLevels.defaultValue)
        let opened = AnalyticsEvent.craftLessonOpened(lesson: "taste", entry: "today")
        #expect(opened.name == "craft_lesson_opened")
        #expect(opened.properties["lesson"] == .string("taste"))
        let exercise = AnalyticsEvent.craftExerciseTapped(lesson: "taste", place: "capture")
        #expect(exercise.name == "craft_exercise_tapped")
        #expect(exercise.properties["place"] == .string("capture"))
    }

    @Test func mockCountsWhatItHas() async throws {
        let api = MockLumbreAPI(latency: .zero)
        let progress = try await api.craftProgress()
        #expect(progress.discoveries == MockData.concepts.count)
        #expect(progress.hooksOpened > 0)
    }
}
