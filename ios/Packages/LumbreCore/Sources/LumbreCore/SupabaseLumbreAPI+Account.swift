import Foundation
import OSLog
import Supabase

// SupabaseLumbreAPI: la sesión, el perfil y la cuenta con email.

extension SupabaseLumbreAPI {
    // MARK: - Sesión y perfil

    public func profile() async throws -> Profile {
        try await perform {
            do {
                return try await loadProfile()
            } catch let error as PostgrestError where error.code == "PGRST116" {
                // La sesión guardada es de un usuario que ya no existe (por ejemplo, después de `supabase db reset`):
                // se descarta y se entra de nuevo.
                try await session.restart(client)
                return try await loadProfile()
            }
        }
    }

    private func loadProfile() async throws -> Profile {
        let user = try await client.auth.session.user
        let data = try await client.from("profiles")
            .select(QueryColumns.profile)
            .eq("id", value: user.id)
            .single()
            .execute()
            .data
        return try decode(ProfileRowDTO.self, data).model(email: user.email, isAnonymous: user.isAnonymous)
    }

    public func updateProfile(_ update: ProfileUpdate) async throws -> Profile {
        try await perform {
            var values: [String: AnyJSON] = [:]
            if let value = update.creativeProfiles { values["creative_profiles"] = .array(value.prefix(2).map { .string($0.rawValue) }) }
            if let value = update.sparkTime { values["spark_hour"] = .string(value.postgres) }
            if let value = update.timezone { values["timezone"] = .string(value) }
            if let value = update.locale { values["locale"] = .string(value) }
            if update.completeOnboarding { values["onboarded_at"] = .string(LumbreJSON.timestamp(.now)) }
            if let value = update.creativeRole {
                let role = String(value.trimmingCharacters(in: .whitespacesAndNewlines).prefix(200))
                values["creative_role"] = role.isEmpty ? .null : .string(role)
            }
            if let value = update.principles {
                values["principles"] = .array(ProfileUpdate.cleanPrinciples(value).map { .string($0) })
            }
            if update.markPrinciplesAsked { values["principles_asked_at"] = .string(LumbreJSON.timestamp(.now)) }
            if !values.isEmpty {
                let userID = try await client.auth.session.user.id
                try await client.from("profiles").update(values).eq("id", value: userID).execute()
            }
            return try await loadProfile()
        }
    }

    public func plannedIdeasCount() async throws -> Int {
        try await perform {
            let data = try await client.rpc("planned_ideas_count").execute().data
            return try decode(Int.self, data)
        }
    }

    public func credits() async throws -> [Credit] {
        try await perform {
            let data = try await client.rpc("credit_status").execute().data
            return try decode([CreditDTO].self, data).compactMap(\.model)
        }
    }

    public func signOut() async throws {
        await session.signOut(client)
    }

    public func deleteAccount() async throws {
        try await perform {
            try await client.rpc("delete_my_account").execute()
        }
        await session.signOut(client)
    }

    public func exportData() async throws -> Data {
        try await perform {
            try await client.rpc("export_my_data").execute().data
        }
    }

    public func registerPushToken(_ token: String, sandbox: Bool) async throws {
        try await perform {
            try await client.rpc("register_push_token", params: PushTokenParams(p_token: token, p_platform: "ios", p_sandbox: sandbox)).execute()
        }
    }

    /// `profiles.ai_consent_at`: la fecha del "Acepto", o null si no aceptó o lo revocó (las Edge Functions no mandan
    /// nada a la IA sin esa fecha). Mientras la columna no exista en la base (PGRST204), queda en los metadatos de Auth
    /// (`user_metadata.ai_consent`) para no perder la respuesta, y falla para que `AIConsent.sync` reintente.
    public func setAIConsent(_ granted: Bool) async throws {
        try await perform {
            let userID = try await client.auth.session.user.id
            let value: AnyJSON = granted ? .string(LumbreJSON.timestamp(.now)) : .null
            do {
                try await client.from("profiles").update(["ai_consent_at": value]).eq("id", value: userID).execute()
            } catch let error as PostgrestError where error.code == "PGRST204" {
                try await client.auth.update(user: UserAttributes(data: [
                    "ai_consent": .bool(granted),
                    "ai_consent_at": value,
                ]))
                // Falla igual para que la app lo vuelva a intentar (y llegue a `profiles` cuando exista la columna).
                throw LumbreAPIError.unexpected
            }
        }
    }

    // MARK: - Cuenta con email

    public func requestEmailCode(_ email: String, purpose: EmailCodePurpose) async throws {
        guard let email = EmailAccount.normalized(email) else { throw LumbreAPIError.invalidEmail }
        try await perform {
            switch purpose {
            case .createAccount:
                // El mismo usuario anónimo pasa a tener email: conserva sus neuronas, chispas y circuitos.
                try await client.auth.update(user: UserAttributes(email: email), redirectTo: EmailAccount.callbackURL)
            case .signIn:
                try await client.auth.signInWithOTP(email: email, redirectTo: EmailAccount.callbackURL, shouldCreateUser: true, data: SessionGate.deviceMetadata)
            }
        }
    }

    public func verifyEmailCode(_ code: String, email: String, purpose: EmailCodePurpose) async throws -> Profile {
        guard let email = EmailAccount.normalized(email) else { throw LumbreAPIError.invalidEmail }
        guard let code = EmailAccount.normalizedCode(code) else { throw LumbreAPIError.invalidCode }
        return try await perform {
            switch purpose {
            case .createAccount:
                try await client.auth.verifyOTP(email: email, token: code, type: .emailChange)
                // El token nuevo trae `is_anonymous = false`: con eso `effective_plan()` pasa de guest a free.
                _ = try? await client.auth.refreshSession()
            case .signIn:
                try await client.auth.verifyOTP(email: email, token: code, type: .email)
            }
            return try await loadProfile()
        }
    }

    public func completeEmailLink(_ url: URL) async throws -> Profile {
        try await perform {
            try await client.auth.session(from: url)
            _ = try? await client.auth.refreshSession()
            return try await loadProfile()
        }
    }
}
