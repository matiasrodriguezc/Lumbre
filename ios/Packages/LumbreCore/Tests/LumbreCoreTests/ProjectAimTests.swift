import Foundation
import Testing
@testable import LumbreCore

/// Proyectos en la mira y "Estoy trabado" (paso 99).
@Suite struct ProjectAimTests {
    let decoder = LumbreJSON.decoder(dayTimeZone: TimeZone(identifier: "America/Argentina/Buenos_Aires")!)
    let concept = #"{ "id": "a0000000-0000-0000-0000-000000000001", "title": "Escasez", "thesis": "Limitar sube el valor.", "status": "ready", "distilled": false, "source_type": "text", "from_library": false, "created_at": "2026-10-08T10:00:00Z", "category": null }"#
    let otherConcept = #"{ "id": "a0000000-0000-0000-0000-000000000002", "title": "Onda verde", "thesis": "Sincronizar semáforos.", "status": "ready", "distilled": false, "source_type": "text", "from_library": false, "created_at": "2026-10-08T10:00:00Z", "category": null }"#

    @Test func projectDecodesProblemAndAim() throws {
        let json = """
        [{ "id": "d0000000-0000-0000-0000-000000000001", "name": "Revista", "created_at": "2026-10-01T00:00:00Z",
           "problem": "Que la lean", "audience": null, "constraints": "Sin plata", "aimed_at": "2026-12-31T10:00:00Z",
           "sparks": [{ "count": 2 }] },
         { "id": "d0000000-0000-0000-0000-000000000002", "name": "Viejo", "created_at": "2026-10-01T00:00:00Z", "sparks": [{ "count": 0 }] }]
        """
        let projects = try decoder.decode([ProjectDTO].self, from: Data(json.utf8)).map(\.model)
        #expect(projects[0].isAimed && projects[0].hasProblem)
        #expect(projects[0].constraints == "Sin plata")
        // Un proyecto de antes del paso 99 decodifica igual, sin problema y fuera de la mira.
        #expect(!projects[1].isAimed && !projects[1].hasProblem)
    }

    @Test func sparkDecodesAimedProjectFromPostgrestAndFunctions() throws {
        let postgrest = """
        { "id": "b0000000-0000-0000-0000-000000000002", "title": null, "body": null, "mode": "daily", "status": "pending",
          "feedback": null, "project_id": null, "project": null, "scheduled_for": null, "created_at": "2026-10-09T03:00:00Z",
          "aimed_project_id": "d0000000-0000-0000-0000-000000000001", "aimed": { "name": "Revista" },
          "concept_a": \(concept), "concept_b": \(otherConcept) }
        """
        let fromTable = try decoder.decode(SparkDTO.self, from: Data(postgrest.utf8)).model
        #expect(fromTable.aimedProject?.name == "Revista")
        let function = postgrest.replacingOccurrences(of: #""aimed_project_id": "d0000000-0000-0000-0000-000000000001", "aimed": { "name": "Revista" },"#,
                                                      with: #""aimed_project": { "id": "d0000000-0000-0000-0000-000000000001", "name": "Revista" },"#)
        let fromFunction = try decoder.decode(SparkDTO.self, from: Data(function.utf8)).model
        #expect(fromFunction.aimedProject == fromTable.aimedProject)
    }

    @Test func stuckDecodesPromptOrSpark() throws {
        let prompt = try decoder.decode(StuckDTO.self, from: Data(#"{ "prompt": { "id": "smallest_test" } }"#.utf8)).model
        #expect(prompt == .prompt(.smallestTest))
        let unknown = try decoder.decode(StuckDTO.self, from: Data(#"{ "prompt": { "id": "algo_nuevo" } }"#.utf8)).model
        #expect(unknown == nil)
    }

    @Test func mockAimRetargetsTodayAndFreeTodayClearsIt() async throws {
        let api = MockLumbreAPI(latency: .zero, aim: true)
        let aimed = try #require(try await api.projects().first(where: \.isAimed))
        let today = try await api.today()
        #expect(today.spark?.aimedProject?.id == aimed.id)
        let free = try await api.changeAim(.freeToday)
        #expect(free.spark?.aimedProject == nil)
    }

    /// Auditoría L1: 3 cambios por día rehacen el gancho; el cuarto cambia la mira y avisa que el gancho llega mañana.
    @Test func aimChangesRegenerateThreeTimesADayThenReportTheLimit() async throws {
        let api = MockLumbreAPI(latency: .zero, aim: true)
        let aimed = try #require(try await api.projects().first(where: \.isAimed))
        for change in [AimChange.freeToday, .project(aimed.id), .freeToday] {
            #expect(try await api.changeAim(change).aimLimitReached == false)
        }
        let fourth = try await api.changeAim(.project(aimed.id))
        #expect(fourth.aimLimitReached)
        #expect(fourth.spark?.aimedProject == nil, "el gancho de hoy queda como estaba")
    }

    @Test func todayDecodesTheAimResult() throws {
        let json = """
        { "spark": null, "quota": { "available": 0, "total": 1, "refills_at": "2026-10-10T11:00:00Z", "concepts_until_extra": 0, "extra_remaining": 0 },
          "extras": [], "runway_days": 9, "concept_count": 9, "aim": { "regenerated": false, "limit_reached": true } }
        """
        #expect(try decoder.decode(TodayDTO.self, from: Data(json.utf8)).model.aimLimitReached)
        let plain = json.replacingOccurrences(of: #", "aim": { "regenerated": false, "limit_reached": true }"#, with: "")
        #expect(try decoder.decode(TodayDTO.self, from: Data(plain.utf8)).model.aimLimitReached == false)
    }

    @Test func aimNeedsAProblemAndThereIsOnlyOne() async throws {
        let api = MockLumbreAPI(latency: .zero, plan: .pro)
        let first = try await api.createProject(ProjectDraft(name: "A", problem: "Resolver A"), aim: true)
        let second = try await api.createProject(ProjectDraft(name: "B", problem: "Resolver B"), aim: true)
        let projects = try await api.projects()
        #expect(projects.filter(\.isAimed).map(\.id) == [second.id])
        #expect(projects.contains { $0.id == first.id && !$0.isAimed })
        let noProblem = try await api.createProject(ProjectDraft(name: "C"), aim: true)
        #expect(try await api.projects().first { $0.id == noProblem.id }?.isAimed == false)
    }

    @Test func freeGetsOneStuckAWeek() async throws {
        let api = MockLumbreAPI(latency: .zero, aim: true)
        let aimed = try #require(try await api.projects().first(where: \.isAimed))
        _ = try await api.stuck(projectID: aimed.id, reason: .start, note: nil)
        await #expect(throws: LumbreAPIError.quotaExceeded) { _ = try await api.stuck(projectID: aimed.id, reason: .same, note: nil) }
    }

    @Test func proStuckGivesAHookForTheProject() async throws {
        let api = MockLumbreAPI(latency: .zero, plan: .pro, aim: true)
        let aimed = try #require(try await api.projects().first(where: \.isAimed))
        let result = try await api.stuck(projectID: aimed.id, reason: .same, note: nil)
        guard case .spark(let spark) = result else { Issue.record("esperaba un gancho"); return }
        #expect(spark.aimedProject?.id == aimed.id)
        // Pro puede volver a pedir el mismo día.
        _ = try await api.stuck(projectID: aimed.id, reason: .noneFit, note: nil)
    }

    @Test func stuckReasonsMatchTheServer() {
        #expect(StuckReason.allCases.map(\.rawValue) == ["start", "none_fit", "same", "other"])
        #expect(StuckPrompt.allCases.map(\.rawValue) == ["ten_bad", "smallest_test", "explain_two_lines", "steal_one", "worst_version", "one_person"])
    }
}
