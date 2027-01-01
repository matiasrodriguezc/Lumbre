import Foundation

/// Primera bandada (flag `first_flock`): quienes se anotaron en la fila antes del lanzamiento. Tres cosas, sin
/// descuentos: su nombre en los créditos (si quisieron), acceso temprano a lo nuevo (`EarlyAccess`) y un canal directo
/// con quien hace Lumbre.
public enum FirstFlock {
    /// El mail del canal directo ("Escribile a Matías").
    /// PENDIENTE: la dirección de soporte no está decidida (`plan.md`). Mientras esté vacía, la fila no se muestra.
    public static let supportEmail = ""

    /// El link para escribir, o nil si todavía no hay dirección.
    public static func mailURL(subject: String) -> URL? {
        var address = supportEmail.trimmingCharacters(in: .whitespaces)
        #if DEBUG
        // Para ver la fila en el simulador: `-mockSupportEmail nombre@example.com` (un dominio reservado para ejemplos).
        if address.isEmpty, let mock = UserDefaults.standard.string(forKey: "mockSupportEmail") { address = mock }
        #endif
        guard !address.isEmpty, address.contains("@") else { return nil }
        var components = URLComponents()
        components.scheme = "mailto"
        components.path = address
        components.queryItems = [URLQueryItem(name: "subject", value: subject)]
        return components.url
    }

    /// Pregunta al servidor si la persona es de la bandada y lo guarda para el próximo arranque (los flags "bandada
    /// primero" se leen sin red). Si falla (sin red, base sin migrar), queda lo último que se supo.
    @discardableResult
    public static func refresh(api: any LumbreAPI) async -> Bool {
        await refresh { try await api.claimFoundingMember() }
    }

    static func refresh(claim: () async throws -> Bool) async -> Bool {
        guard FeatureFlag.firstFlock.isEnabled else { return false }
        do {
            let member = try await claim()
            EarlyAccess.setFoundingMember(member)
            return member
        } catch {
            return EarlyAccess.isFoundingMember
        }
    }
}

/// Un nombre de los créditos de la Primera bandada (vista `founding_credits`: solo nombres, en orden de llegada).
public struct FoundingCredit: Identifiable, Hashable, Sendable, Decodable {
    public let name: String
    public let place: Int
    public var id: Int { place }

    public init(name: String, place: Int) {
        self.name = name
        self.place = place
    }
}
