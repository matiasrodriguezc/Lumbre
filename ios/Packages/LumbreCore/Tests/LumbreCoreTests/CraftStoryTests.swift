import Foundation
import Testing
@testable import LumbreCore

/// "Cómo se talló" (flag `craft_story`): la distancia que guardó el emparejamiento y lo que tomó de cada hallazgo.
@Suite struct CraftStoryTests {
    let decoder = LumbreJSON.decoder(dayTimeZone: TimeZone(identifier: "America/Argentina/Buenos_Aires")!)

    @Test func theDistanceComesFromThePercentileAndOldHooksShowNothing() {
        #expect(SparkCraft.distance(percentile: nil) == nil)
        #expect(SparkCraft.distance(percentile: 0) == .closest)
        #expect(SparkCraft.distance(percentile: 14) == .closest)
        #expect(SparkCraft.distance(percentile: 15) == .tenths(2))
        #expect(SparkCraft.distance(percentile: 64) == .tenths(6))
        #expect(SparkCraft.distance(percentile: 84) == .tenths(8))
        #expect(SparkCraft.distance(percentile: 85) == .farthest)
        #expect(SparkCraft.distance(percentile: 140) == .farthest)
    }

    @Test func theSparkBringsItsPercentileWhenTheServerSendsIt() throws {
        let json = #"""
        { "id": "b0000000-0000-0000-0000-000000000001", "title": "A × B", "body": "Cuerpo", "mode": "daily", "status": "revealed",
          "created_at": "2026-12-30T03:00:00Z", "distance_percentile": 61,
          "concept_a": { "id": "c0000000-0000-0000-0000-000000000001", "title": "A", "thesis": "a", "principle": "  Lo  de A  ", "status": "ready",
                         "distilled": true, "source_type": "text", "from_library": false, "created_at": "2026-12-01T03:00:00Z" },
          "concept_b": { "id": "c0000000-0000-0000-0000-000000000002", "title": "B", "thesis": "b", "status": "ready",
                         "distilled": false, "source_type": "text", "from_library": false, "created_at": "2026-12-01T03:00:00Z" } }
        """#
        let spark = try decoder.decode(SparkDTO.self, from: Data(json.utf8)).model
        #expect(spark.distancePercentile == 61)
        #expect(SparkCraft.principle(of: spark.conceptA) == "Lo de A")
        #expect(SparkCraft.principle(of: spark.conceptB) == nil)
        // Sin el campo (ganchos viejos o elegidos a mano), no hay distancia.
        let old = json.replacingOccurrences(of: #""distance_percentile": 61,"#, with: "")
        #expect(try decoder.decode(SparkDTO.self, from: Data(old.utf8)).model.distancePercentile == nil)
        // La caché la conserva.
        #expect(SparkDTO(spark).model.distancePercentile == 61)
    }

    @Test func flagAndEvent() {
        #expect(FeatureFlag(rawValue: "craft_story") == .craftStory)
        #expect(FeatureFlag.craftStory.defaultValue)
        let event = AnalyticsEvent.craftOpened(context: "reveal")
        #expect(event.name == "craft_opened")
        #expect(event.properties == ["context": .string("reveal")])
    }
}
