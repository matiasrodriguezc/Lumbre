import Foundation
import Testing
@testable import LumbreCore

/// Lo que juntó el cuervo (flag `crow_collection`): seis hallazgos curados por mes.
@Suite struct CrowCollectionTests {
    @Test func theRowDecodesIntoSixFinds() throws {
        let json = #"""
        { "month": "2027-02-01", "items": [
          { "title": "Los diques de los castores", "thesis": "Un dique cambia el río.", "principle": "Lo chico cambia lo grande.",
            "field": "Naturaleza", "source": null },
          { "title": "Las Variaciones Goldberg", "thesis": "Treinta variaciones sobre un bajo.", "principle": "Una base fija libera.",
            "field": "Música", "source": "Johann Sebastian Bach, 1741" }
        ] }
        """#
        let collection = try JSONDecoder().decode(CrowCollectionDTO.self, from: Data(json.utf8)).model
        #expect(collection.id == "2027-02")
        #expect(collection.finds.count == 2)
        #expect(collection.finds[0].source == nil)
        #expect(collection.finds[1].source == "Johann Sebastian Bach, 1741")
        #expect(collection.finds[1].field == "Música")
        let month = Calendar(identifier: .gregorian).dateComponents([.year, .month], from: try #require(collection.date))
        #expect(month.year == 2027 && month.month == 2)
    }

    @Test func theAppAsksForTheLatestMonthUpToToday() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/Argentina/Buenos_Aires")!
        let date = calendar.date(from: DateComponents(year: 2027, month: 3, day: 31, hour: 23))!
        #expect(CrowCollection.monthKey(for: date, calendar: calendar) == "2027-03-01")
    }

    @Test func theMockBringsSixFromDifferentFields() async throws {
        let api = MockLumbreAPI(latency: .zero, plan: .free)
        let collection = try #require(try await api.crowCollection())
        #expect(collection.finds.count == 6)
        #expect(Set(collection.finds.map(\.field)).count >= 5)
        #expect(collection.finds.allSatisfy { !$0.principle.isEmpty })
    }

    @Test func flagAndEvents() {
        #expect(FeatureFlag(rawValue: "crow_collection") == .crowCollection)
        #expect(FeatureFlag.crowCollection.defaultValue)
        let opened = AnalyticsEvent.crowCollectionOpened(entry: "vault")
        #expect(opened.name == "crow_collection_opened")
        #expect(opened.properties == ["entry": .string("vault")])
        let saved = AnalyticsEvent.crowFindSaved(position: 3)
        #expect(saved.name == "crow_find_saved")
        #expect(saved.properties == ["position": .int(3)])
    }
}
