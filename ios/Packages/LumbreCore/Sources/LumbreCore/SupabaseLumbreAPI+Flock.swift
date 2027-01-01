import Foundation

extension SupabaseLumbreAPI {
    /// Primera bandada: `claim_founding_member()` marca el perfil si el email verificado está confirmado en la fila.
    public func claimFoundingMember() async throws -> Bool {
        try await perform {
            let data = try await client.rpc("claim_founding_member").execute().data
            return try decode(Bool.self, data)
        }
    }

    /// Los nombres de los créditos (vista `founding_credits`). Nunca emails.
    public func foundingCredits() async throws -> [FoundingCredit] {
        try await perform {
            let data = try await client.from("founding_credits")
                .select("name,place")
                .order("place", ascending: true)
                .limit(5000)
                .execute().data
            return try decode([FoundingCredit].self, data)
        }
    }
}
