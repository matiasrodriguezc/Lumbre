// Solo en Debug (tests, previews y `-mock`).
#if DEBUG
import Foundation

extension MockLumbreAPI {
    /// El oficio con los datos de prueba: se cuenta lo que hay en el mock. `-mockCraftAll` abre las diez lecciones.
    public func craftProgress() async throws -> CraftProgress {
        if ProcessInfo.processInfo.arguments.contains("-mockCraftAll") {
            return CraftProgress(discoveries: 20, hooksOpened: 10, hooksSaved: 4, hooksLetGo: 3, plannedIdeas: 3, picks: 1, principles: 2)
        }
        async let concepts = self.concepts()
        async let recent = recentSparks()
        async let today = self.today()
        async let planned = plannedIdeasCount()
        async let profile = self.profile()
        let todays = try await today
        let sparks = try await recent + (todays.spark.map { [$0] } ?? []) + todays.extras
        var seen = Set<Spark.ID>()
        let unique = sparks.filter { seen.insert($0.id).inserted }
        return CraftProgress(
            discoveries: try await concepts.count,
            hooksOpened: unique.filter { !$0.isPending }.count,
            hooksSaved: unique.filter { $0.status == .saved }.count,
            hooksLetGo: unique.filter { $0.status == .discarded }.count,
            plannedIdeas: try await planned,
            picks: 0,
            principles: try await profile.principles.count
        )
    }
}
#endif
