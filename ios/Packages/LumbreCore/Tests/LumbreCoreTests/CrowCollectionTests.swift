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
        let collection = try JSONDecoder().decode(CrowCollectionDTO.self, from: Data(json.utf8)).model(locale: "es")
        #expect(collection.id == "2027-02")
        #expect(collection.reference(to: 1) == CrowFindRef(month: "2027-02-01", locale: "es", index: 1))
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

    @Test func eachCollectionIsADropThatOnlySavesDuringItsMonth() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/Argentina/Buenos_Aires")!
        let january = CrowCollection(month: "2027-01-01", locale: "es", finds: [])
        let lastDay = calendar.date(from: DateComponents(year: 2027, month: 1, day: 31, hour: 23, minute: 59))!
        let nextDay = calendar.date(from: DateComponents(year: 2027, month: 2, day: 1, hour: 0, minute: 1))!
        #expect(january.isOpen(on: lastDay, calendar: calendar))
        #expect(!january.isOpen(on: nextDay, calendar: calendar))
    }

    @Test func theMockBringsThisMonthOpenAndLastMonthToRead() async throws {
        let api = MockLumbreAPI(latency: .zero, plan: .free)
        let collections = try await api.crowCollections()
        #expect(collections.count == 2)
        let current = try #require(collections.first)
        #expect(current.isOpen())
        #expect(!collections[1].isOpen())
        for collection in collections {
            #expect(collection.finds.count == 6)
            #expect(Set(collection.finds.map(\.field)).count >= 5)
            #expect(collection.finds.allSatisfy { !$0.principle.isEmpty })
        }
        // Como el servidor: de la pasada no se guarda.
        let past = collections[1]
        await #expect(throws: LumbreAPIError.crowCollectionClosed) {
            _ = try await api.capture(CaptureRequest(thesis: past.finds[0].thesis, category: past.finds[0].field, source: .text,
                                                     crowFind: past.reference(to: 0)))
        }
        let saved = try await api.capture(CaptureRequest(thesis: current.finds[0].thesis, category: current.finds[0].field,
                                                         source: .text, crowFind: current.reference(to: 0)))
        #expect(saved.concepts.first?.thesis == current.finds[0].thesis)
    }

    @Test func theCaptureCarriesTheFindAndTheServerErrorIsKnown() throws {
        let request = CaptureRequest(thesis: "t", category: "Arte", source: .text,
                                     crowFind: CrowFindRef(month: "2027-03-01", locale: "en", index: 4))
        let data = try LumbreJSON.encoder().encode(CaptureBody(request, attachment: nil))
        let json = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        let find = try #require(json["crow_find"] as? [String: Any])
        #expect(find["month"] as? String == "2027-03-01")
        #expect(find["locale"] as? String == "en")
        #expect(find["index"] as? Int == 4)
        let plain = try LumbreJSON.encoder().encode(CaptureBody(CaptureRequest(thesis: "t", category: "Arte", source: .text), attachment: nil))
        #expect(!String(decoding: plain, as: UTF8.self).contains("crow_find"))
        #expect(LumbreAPIError(serverMessage: "crow_collection_closed") == .crowCollectionClosed)
        #expect(LumbreAPIError.crowCollectionClosed.analyticsCode == "crow_collection_closed")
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
