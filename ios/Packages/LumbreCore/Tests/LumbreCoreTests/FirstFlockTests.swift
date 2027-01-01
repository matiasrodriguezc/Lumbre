import Foundation
import Testing
@testable import LumbreCore

/// Primera bandada (flag `first_flock`): acceso temprano, créditos y el canal directo.
@Suite(.serialized) struct FirstFlockTests {
    private func reset() {
        EarlyAccess.setFoundingMember(false)
        FeatureFlags.update([:])
        for flag in [FeatureFlag.firstFlock, .timeIngredient, .guestCurators] {
            UserDefaults.standard.removeObject(forKey: "flag.\(flag.rawValue)")
        }
    }

    @Test func flagNames() {
        #expect(FeatureFlag(rawValue: "first_flock") == .firstFlock)
        #expect(FeatureFlag.firstFlock.defaultValue)
        #expect(AnalyticsEvent.firstFlockCreditsOpened.name == "first_flock_credits_opened")
        #expect(AnalyticsEvent.firstFlockMailOpened.name == "first_flock_mail_opened")
        #expect(AnalyticsEvent.firstFlockMailOpened.properties.isEmpty)
    }

    @Test func flockFirstFlagsOpenForMembersBeforeEveryone() {
        reset()
        defer { reset() }
        // PostHog lo apaga para todos...
        FeatureFlags.update([FeatureFlag.timeIngredient.rawValue: false, FeatureFlag.guestCurators.rawValue: false])
        #expect(!FeatureFlag.timeIngredient.isEnabled)
        // ...pero la bandada lo ve primero. Solo los flags de `flockFirst`.
        EarlyAccess.setFoundingMember(true)
        #expect(EarlyAccess.flockFirst.contains(.timeIngredient))
        #expect(FeatureFlag.timeIngredient.isEnabled)
        #expect(!FeatureFlag.guestCurators.isEnabled)
    }

    @Test func earlyAccessFollowsFirstFlockAndOverrides() {
        reset()
        defer { reset() }
        FeatureFlags.update([FeatureFlag.timeIngredient.rawValue: false, FeatureFlag.firstFlock.rawValue: false])
        EarlyAccess.setFoundingMember(true)
        // Con la bandada apagada no hay acceso temprano, y first_flock no se abre a sí mismo.
        #expect(!FeatureFlag.timeIngredient.isEnabled)
        #expect(!EarlyAccess.opensEarly(.firstFlock))
        // Un override local le gana (para probar).
        FeatureFlags.update([FeatureFlag.timeIngredient.rawValue: true])
        UserDefaults.standard.set(false, forKey: "flag.\(FeatureFlag.timeIngredient.rawValue)")
        #expect(!FeatureFlag.timeIngredient.isEnabled)
    }

    @Test func refreshKeepsLastKnownOnFailure() async {
        reset()
        defer { reset() }
        struct Down: Error {}
        #expect(await FirstFlock.refresh { true })
        #expect(EarlyAccess.isFoundingMember)
        // Sin red o con la base sin migrar, queda lo último que se supo.
        #expect(await FirstFlock.refresh { throw Down() })
        #expect(await FirstFlock.refresh { false } == false)
        #expect(!EarlyAccess.isFoundingMember)
    }

    @Test func mailRowNeedsAnAddress() {
        // PENDIENTE: sin dirección de soporte decidida, la fila "Escribile a Matías" no aparece.
        #expect(FirstFlock.supportEmail.isEmpty)
        UserDefaults.standard.removeObject(forKey: "mockSupportEmail")
        #expect(FirstFlock.mailURL(subject: "Primera bandada") == nil)
    }

    @Test func creditsDecodeOnlyNames() throws {
        let json = #"[{"name":"Ana","place":1},{"name":"Beto","place":2}]"#
        let credits = try JSONDecoder().decode([FoundingCredit].self, from: Data(json.utf8))
        #expect(credits.map(\.name) == ["Ana", "Beto"])
        #expect(credits.map(\.id) == [1, 2])
    }
}
