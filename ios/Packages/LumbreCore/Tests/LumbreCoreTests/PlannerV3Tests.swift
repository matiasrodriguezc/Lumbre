import Foundation
import Testing
@testable import LumbreCore

/// Planificador v3 (paso 100): núcleo de la idea, versiones opuestas, "Tu opinión" antes del Crítico y un Crítico
/// que pregunta. El mock sigue la misma lógica que el proveedor local del backend.
@Suite struct PlannerV3Tests {
    private func send(_ api: MockLumbreAPI, _ sparkID: Spark.ID, _ text: String) async throws -> String {
        var reply = ""
        for try await chunk in api.sendPlannerMessage(sparkID: sparkID, text: text, mode: .quick, method: .disneyV3, lens: nil) {
            reply += chunk
        }
        return reply
    }

    @Test func walksTheFiveStepsWithOneQuestionPerMessage() async throws {
        let api = MockLumbreAPI(latency: .zero, plan: .pro)
        let spark = try #require(try await api.today().spark)
        let answers = ["Empecemos", "Un país entero", "Todos los barrios", "Para chicos, un juego; para expertos, un archivo",
                       "Un productor y poca plata", "Grabo un piloto", "Me entusiasma, aunque es un nicho",
                       "Es una observación", "De los vecinos", "Que cuente una sola capa"]
        var rooms: [PlannerRoom?] = []
        for answer in answers {
            let reply = try await send(api, spark.id, answer)
            let (room, text) = PlannerRoom.split(reply)
            rooms.append(room)
            let questions = text.filter { $0 == "?" }.count
            #expect(questions == (room == .plan ? 0 : 1), "\(text.prefix(60))")
        }
        #expect(rooms == [.dreamer, .dreamer, .dreamer, .realist, .realist, .instinct, .critic, .critic, .critic, .plan])
        let synthesis = try await api.plannerMessages(sparkID: spark.id).last?.displayText ?? ""
        #expect(synthesis.contains("**Tu instinto**"))
        #expect(synthesis.contains("Me entusiasma, aunque es un nicho"))
    }

    @Test func theOpeningBringsTheCoreOfTheIdeaWithoutTheInsight() async throws {
        let api = MockLumbreAPI(latency: .zero, plan: .pro)
        let spark = try #require(try await api.today().spark)
        let opening = PlannerRoom.split(try await send(api, spark.id, "Empecemos")).text
        for title in ["La idea en una frase", "Qué toma de cada hallazgo"] {
            #expect(opening.contains("**\(title)**"), "\(title)")
        }
        // planner.v3.1 (auditoría P2): el insight no lo escribe el planificador; se lo pregunta el Crítico.
        #expect(!opening.localizedCaseInsensitiveContains("insight"))
        #expect(!opening.localizedCaseInsensitiveContains("observación"))
    }

    @Test func yourTakeCannotBeSkipped() async throws {
        let api = MockLumbreAPI(latency: .zero, plan: .pro)
        let spark = try #require(try await api.today().spark)
        for answer in ["Empecemos", "Pasemos al siguiente cuarto", "Pasemos al siguiente cuarto"] {
            _ = try await send(api, spark.id, answer)
        }
        #expect(PlannerRoom.split(try await send(api, spark.id, "Pasemos al Crítico")).room == .instinct)
        #expect(PlannerRoom.split(try await send(api, spark.id, "Me gusta")).room == .critic)
    }

    @Test func theCriticAsksTheTwoFixedQuestionsFirst() async throws {
        let api = MockLumbreAPI(latency: .zero, plan: .pro)
        let spark = try #require(try await api.today().spark)
        for answer in ["Empecemos", "Pasemos", "Pasemos"] { _ = try await send(api, spark.id, answer) }
        let first = try await send(api, spark.id, "Me gusta")
        let second = try await send(api, spark.id, "Es una observación")
        #expect(first.contains(MockData.criticFixed[0]))
        #expect(second.contains(MockData.criticFixed[1]))
        let third = try await send(api, spark.id, "De los vecinos")
        #expect(MockData.criticBank.contains { third.contains($0) })
    }

    @Test func stepsShowYourTakeOnlyWithTheV3Method() {
        #expect(PlannerRoom.steps(for: .disneyV3) == [.dreamer, .realist, .instinct, .critic, .plan])
        #expect(PlannerRoom.steps(for: .disney) == [.dreamer, .realist, .critic, .plan])
        #expect(PlannerRoom.split("[[room:instinct]]\n\nHola").room == .instinct)
        #expect(PlannerMethod.disneyV3.rawValue == "disney_v3")
        #expect(PlannerLens.threePlaces.rawValue == "three_places")
    }
}
