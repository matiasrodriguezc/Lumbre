import Foundation
import Supabase

extension SupabaseLumbreAPI {
    /// El oficio (flag `craft_levels`): `craft_progress()` cuenta con RLS lo que la persona ya hizo. Sin fila (sin
    /// sesión), todo en cero.
    public func craftProgress() async throws -> CraftProgress {
        try await perform {
            let data = try await client.rpc("craft_progress").execute().data
            return try decode([CraftProgress].self, data).first ?? .empty
        }
    }
}
