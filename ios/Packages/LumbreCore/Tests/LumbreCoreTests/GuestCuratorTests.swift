import Foundation
import Testing
@testable import LumbreCore

/// Curadores invitados (flag `guest_curators`): algunos meses de Lo que juntó el cuervo los elige alguien de afuera.
@Suite struct GuestCuratorTests {
    private let item = #"{"title":"t","thesis":"th","principle":"p","field":"Arte","source":null}"#

    private func decode(_ extra: String) throws -> CrowCollection {
        let items = Array(repeating: item, count: 6).joined(separator: ",")
        let json = #"{"month":"2027-04-01","locale":"es","items":[\#(items)]\#(extra),"created_at":"2026-12-31T12:00:00Z"}"#
        return try LumbreJSON.decoder().decode(CrowCollectionDTO.self, from: Data(json.utf8)).model(locale: "es")
    }

    @Test func curatorComesFromTheRow() throws {
        let collection = try decode(#","curator_name":" Nombre Invitado ","curator_note":"Una línea en su voz.""#)
        #expect(collection.curator == CrowCurator(name: "Nombre Invitado", note: "Una línea en su voz."))
        #expect(collection.curator?.name == "Nombre Invitado")
    }

    @Test func noCuratorWhenNullOrMissingOrHalf() throws {
        #expect(try decode("").curator == nil)
        #expect(try decode(#","curator_name":null,"curator_note":null"#).curator == nil)
        #expect(try decode(#","curator_name":"Solo nombre","curator_note":null"#).curator == nil)
        #expect(try decode(#","curator_name":"  ","curator_note":"nota""#).curator == nil)
    }

    @Test func mockHasNoCuratorUnlessAsked() {
        // Sin `-mockCurator`, la colección de prueba la eligió el cuervo.
        #expect(MockData.crowCollections.allSatisfy { $0.curator == nil })
    }

    @Test func flag() {
        #expect(FeatureFlag(rawValue: "guest_curators") == .guestCurators)
        #expect(FeatureFlag.guestCurators.defaultValue)
    }
}
