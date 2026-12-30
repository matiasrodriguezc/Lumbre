import Foundation
import Testing
@testable import LumbreCore

/// Principios propios (paso 101): se guardan limpios, se marca que se pidieron y se cuentan las ideas con plan.
@Suite struct PrinciplesTests {
    @Test func cleansPrinciplesBeforeSaving() {
        let long = String(repeating: "x", count: 200)
        let cleaned = ProfileUpdate.cleanPrinciples(["  Nada que no pueda explicar  ", "", "   ", long, "Cuarto"])
        #expect(cleaned == ["Nada que no pueda explicar", String(repeating: "x", count: 140), "Cuarto"])
        #expect(ProfileUpdate.cleanPrinciples(["a", "b", "c", "d"]).count == 3)
    }

    @Test func mockSavesPrinciplesAndMarksThemAsked() async throws {
        let api = MockLumbreAPI(latency: .zero, plan: .pro)
        let before = try await api.profile()
        #expect(before.principles.isEmpty)
        #expect(!before.principlesAsked)

        let dismissed = try await api.updateProfile(ProfileUpdate(markPrinciplesAsked: true))
        #expect(dismissed.principlesAsked)
        #expect(dismissed.principles.isEmpty)

        let saved = try await api.updateProfile(ProfileUpdate(principles: [" Primero lo que se prueba esta semana ", ""]))
        #expect(saved.principles == ["Primero lo que se prueba esta semana"])
    }

    @Test func plannedIdeasCountOnlySavedSparksWithAPlannerReply() async throws {
        let api = MockLumbreAPI(latency: .zero, plan: .pro)
        let start = try await api.plannedIdeasCount()
        let spark = try #require(try await api.today().spark)
        for try await _ in api.sendPlannerMessage(sparkID: spark.id, text: "Armame un plan", mode: .quick) {}
        #expect(try await api.plannedIdeasCount() == start, "sin guardar no cuenta")
        try await api.saveSpark(id: spark.id, projectID: nil)
        #expect(try await api.plannedIdeasCount() == start + 1)
    }

    @Test func mockCanStartWithPlannedIdeas() async throws {
        let api = MockLumbreAPI(latency: .zero, plan: .pro, plannedIdeas: 3)
        #expect(try await api.plannedIdeasCount() >= 3)
    }

    @Test func cachedProfileWithoutPrinciplesStillDecodes() throws {
        let json = #"{"creativeProfiles":[],"sparkTime":"08:00:00","timezone":"UTC","locale":"es","plan":"free","email":null,"isOnboarded":true,"creativeRole":null}"#
        let dto = try JSONDecoder().decode(ProfileDTO.self, from: Data(json.utf8))
        #expect(dto.model.principles.isEmpty)
        #expect(!dto.model.principlesAsked)
    }
}
