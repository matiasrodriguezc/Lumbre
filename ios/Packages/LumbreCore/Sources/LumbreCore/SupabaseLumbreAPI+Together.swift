import Foundation

extension SupabaseLumbreAPI {
    public func createSharedHookInvite(conceptID: Concept.ID, name: String?) async throws -> SharedHookInvite {
        try await perform {
            let body = SharedHookBody(action: "create", conceptId: conceptID, name: name.flatMap(SharedHookLink.cleanName))
            let envelope: SharedHookInviteEnvelope = try await functions.call("shared-hook", body: body, timeout: 30)
            return envelope.invite
        }
    }

    public func sharedHookPreview(token: String) async throws -> SharedHookPreview {
        try await perform {
            let envelope: SharedHookPreviewEnvelope = try await functions.call("shared-hook", body: SharedHookBody(action: "preview", token: token),
                                                                               timeout: 30)
            return envelope.preview
        }
    }

    public func acceptSharedHook(token: String, conceptID: Concept.ID, name: String?) async throws -> SharedHook {
        try await perform {
            let body = SharedHookBody(action: "accept", conceptId: conceptID, name: name.flatMap(SharedHookLink.cleanName), token: token)
            let envelope: SharedHookEnvelope = try await functions.call("shared-hook", body: body, timeout: 90)
            return envelope.hook
        }
    }

    public func sharedHooks() async throws -> [SharedHook] {
        try await perform {
            let envelope: SharedHookListEnvelope = try await functions.call("shared-hook", body: SharedHookBody(action: "list"), timeout: 30)
            return envelope.hooks
        }
    }

    public func reportSharedHook(id: SharedHook.ID, reason: ReportReason, note: String?) async throws {
        try await perform {
            try await functions.send("shared-hook", body: SharedHookBody(action: "report", id: id, reason: reason.rawValue, note: note))
        }
    }
}
