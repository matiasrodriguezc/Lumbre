import Foundation
import Testing
@testable import LumbreCore

@Suite struct SharedHookTests {
    @Test func deepLinkRoundTripAndRejectsBadTokens() throws {
        let link = LumbreDeepLink.sharedHook("AbC_123-xyz456789012")
        #expect(link.url.absoluteString == "lumbre://hook-with/AbC_123-xyz456789012")
        #expect(LumbreDeepLink(url: link.url) == link)
        #expect(LumbreDeepLink(url: URL(string: "lumbre://gancho-con/AbC_123-xyz456789012")!) == link)
        // Tokens que el servidor nunca emite: cortos, con caracteres raros o sin token.
        #expect(LumbreDeepLink(url: URL(string: "lumbre://hook-with/corto")!) == nil)
        #expect(LumbreDeepLink(url: URL(string: "lumbre://hook-with/abc.def$ghi%20jkl0000")!) == nil)
        #expect(LumbreDeepLink(url: URL(string: "lumbre://hook-with")!) == nil)
        // El widget nunca abre un link de gancho con alguien: no cuenta como toque del widget.
        #expect(LumbreDeepLink.widgetTap(in: link.url) == nil)
    }

    @Test func tokenRulesMatchTheTableCheck() {
        #expect(SharedHookLink.isValidToken(String(repeating: "a", count: 16)))
        #expect(SharedHookLink.isValidToken(String(repeating: "Z", count: 64)))
        #expect(!SharedHookLink.isValidToken(String(repeating: "a", count: 15)))
        #expect(!SharedHookLink.isValidToken(String(repeating: "a", count: 65)))
        #expect(!SharedHookLink.isValidToken("ñandúñandúñandúñandú"))
    }

    @Test func nameIsOptionalShortAndOneLine() {
        #expect(SharedHookLink.cleanName("  Ana   María ") == "Ana María")
        #expect(SharedHookLink.cleanName("   ") == nil)
        #expect(SharedHookLink.cleanName("<b>Leo</b>") == "b Leo /b")
        #expect(SharedHookLink.cleanName("Leo\nPérez") == "Leo Pérez")
        #expect(SharedHookLink.cleanName(String(repeating: "x", count: 40))?.count == SharedHookLink.nameLimit)
    }

    @Test func shareTextCarriesBothLinksButNoTitle() {
        let text = SharedHookLink.shareText(
            link: LumbreDeepLink.sharedHook("tokentokentoken123").url,
            storeLink: URL(string: "https://apps.apple.com/app/id0?ct=shared_hook")!,
            intro: "Hagamos un gancho", storeLine: "¿No tenés Lumbre?"
        )
        #expect(text.contains("lumbre://hook-with/tokentokentoken123"))
        #expect(text.contains("ct=shared_hook"))
        #expect(text.hasPrefix("Hagamos un gancho"))
    }

    /// Las respuestas de POST /shared-hook tal como las arma la función (snake_case).
    @Test func decodesServerEnvelopes() throws {
        let decoder = LumbreJSON.decoder()
        let invite = try decoder.decode(SharedHookInviteEnvelope.self, from: Data("""
        {"invite":{"id":"6c0e4d6e-0000-4000-8000-000000000001","token":"AbC_123-xyz456789012","expires_at":"2027-01-07T12:00:00.000Z"}}
        """.utf8)).invite
        #expect(invite.link == LumbreDeepLink.sharedHook("AbC_123-xyz456789012").url)

        let preview = try decoder.decode(SharedHookPreviewEnvelope.self, from: Data("""
        {"preview":{"title":"Pulpos","name":null,"expires_at":"2027-01-07T12:00:00Z","state":"joined","hook_id":"6c0e4d6e-0000-4000-8000-000000000002"}}
        """.utf8)).preview
        #expect(preview.state == .joined)
        #expect(preview.hookID == UUID(uuidString: "6c0e4d6e-0000-4000-8000-000000000002"))
        #expect(preview.name == nil)

        let hooks = try decoder.decode(SharedHookListEnvelope.self, from: Data("""
        {"hooks":[
          {"id":"6c0e4d6e-0000-4000-8000-000000000003","role":"invitee","status":"ready","title":"A × B","body":"Cuerpo.",
           "mine":{"title":"A","principle":"Pa","name":"Leo"},"theirs":{"title":"B","principle":null,"name":"Ana"},"token":null,
           "created_at":"2026-12-31T12:00:00Z","accepted_at":"2026-12-31T12:01:00Z","expires_at":"2027-01-07T12:00:00Z"},
          {"id":"6c0e4d6e-0000-4000-8000-000000000004","role":"inviter","status":"waiting","title":null,"body":null,
           "mine":{"title":"C","principle":null,"name":null},"theirs":null,"token":"AbC_123-xyz456789012",
           "created_at":"2026-12-31T12:00:00Z","accepted_at":null,"expires_at":"2027-01-07T12:00:00Z"}
        ]}
        """.utf8)).hooks
        #expect(hooks.count == 2)
        #expect(hooks[0].isReady)
        #expect(hooks[0].theirs?.name == "Ana")
        #expect(hooks[0].inviteLink == nil)
        #expect(!hooks[1].isReady)
        #expect(hooks[1].inviteLink == LumbreDeepLink.sharedHook("AbC_123-xyz456789012").url)
    }

    /// El cuerpo que sale de la app: solo lo que la acción necesita, en snake_case.
    @Test func encodesRequestBodies() throws {
        let id = UUID(uuidString: "6c0e4d6e-0000-4000-8000-000000000005")!
        let data = try LumbreJSON.encoder().encode(SharedHookBody(action: "accept", conceptId: id, name: "Leo", token: "AbC_123-xyz456789012"))
        let json = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
        #expect(json["action"] as? String == "accept")
        #expect((json["concept_id"] as? String)?.lowercased() == id.uuidString.lowercased())
        #expect(json["token"] as? String == "AbC_123-xyz456789012")
        #expect(json["note"] == nil, "lo que no se manda no va ni como null")
    }

    /// Los dos lados con el mock: invitar deja un link esperando; el otro lado ve el título, elige y sale el gancho.
    @Test func mockFlowBothSides() async throws {
        let api = MockLumbreAPI(latency: .zero)
        let concept = try #require(try await api.concepts().first { $0.principle != nil })
        let invite = try await api.createSharedHookInvite(conceptID: concept.id, name: " Ana ")
        var list = try await api.sharedHooks()
        #expect(list.first?.status == .waiting)
        #expect(list.first?.mine?.name == "Ana")
        #expect(try await api.sharedHookPreview(token: invite.token).state == .own)

        let open = try await api.sharedHookPreview(token: MockSharedHooks.openToken)
        #expect(open.state == .open)
        #expect(open.name == "Ana")
        let hook = try await api.acceptSharedHook(token: MockSharedHooks.openToken, conceptID: concept.id, name: nil)
        #expect(hook.isReady)
        #expect(hook.role == .invitee)
        #expect(hook.mine?.title == concept.title)
        #expect(hook.theirs?.principle != nil)
        #expect(try await api.sharedHookPreview(token: MockSharedHooks.openToken).state == .joined)
        list = try await api.sharedHooks()
        #expect(list.count == 2)

        #expect(try await api.sharedHookPreview(token: MockSharedHooks.expiredToken).state == .expired)
        #expect(try await api.sharedHookPreview(token: MockSharedHooks.takenToken).state == .taken)
        await #expect(throws: LumbreAPIError.self) {
            _ = try await api.acceptSharedHook(token: MockSharedHooks.takenToken, conceptID: concept.id, name: nil)
        }
    }

    @Test func mockGuestNeedsAnAccount() async throws {
        let api = MockLumbreAPI(latency: .zero, onboarded: false)
        await #expect(throws: LumbreAPIError.accountRequired) {
            _ = try await api.createSharedHookInvite(conceptID: UUID(), name: nil)
        }
        await #expect(throws: LumbreAPIError.accountRequired) {
            _ = try await api.acceptSharedHook(token: MockSharedHooks.openToken, conceptID: UUID(), name: nil)
        }
    }

    @Test func flagAndEventsCarryNoContent() {
        #expect(FeatureFlag.sharedHook.rawValue == "shared_hook")
        #expect(FeatureFlag.sharedHook.defaultValue)
        #expect(AnalyticsEvent.sharedHookInviteCreated(withName: true).name == "shared_hook_invite_created")
        #expect(AnalyticsEvent.sharedHookLinkOpened(state: "open").properties["state"] == .string("open"))
        #expect(AnalyticsEvent.sharedHookMade(withName: false).properties == ["with_name": .bool(false)])
        #expect(AnalyticsEvent.sharedHookOpened(role: "inviter").name == "shared_hook_opened")
        #expect(AppAttestor.protectedFunctions.contains("shared-hook"))
    }
}
