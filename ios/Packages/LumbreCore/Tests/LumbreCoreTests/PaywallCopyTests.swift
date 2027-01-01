import Foundation
import Testing
@testable import LumbreCore

/// Paywall sin urgencias (flag `calm_paywall`, `docs/diseno-app.md` F1): el copy de Pro (el paywall, los avisos que
/// llevan a Pro y la primera semana de Pro) no usa descuentos, ofertas, apuros ni faltantes, en español ni en inglés.
/// Lee `design/copy/copy.json`, la fuente de los textos de las dos apps.
@Suite struct PaywallCopyTests {
    struct Entry {
        let id: String
        let es: String
        let en: String
    }

    /// Lo que no se dice cerca de Pro, en minúscula. Se busca desde el principio de una palabra (así "descuento"
    /// también encuentra "descuentos").
    static let bannedES: [String] = [
        "descuento", "oferta", "promo", "rebaja", "solo hoy", "sólo hoy", "por hoy nomás", "último día",
        "últimos días", "última oportunidad", "últimos lugares", "quedan pocos", "tiempo limitado", "apurate", "apúrate",
        "no te lo pierdas", "te lo estás perdiendo", "antes de que sea tarde", "cuenta regresiva", "precio especial",
        "ahorrá", "ahorro", "gratis para siempre", "urgente", "ya mismo", "expira", "vence",
    ]
    static let bannedEN: [String] = [
        "discount", "offer", "deal", "sale", "promo", "today only", "only today", "last chance", "last day", "hurry",
        "limited time", "limited-time", "don't miss", "don’t miss", "missing out", "countdown", "special price",
        "save up to", "% off", "expires", "ends soon", "act now", "before it's too late", "before it’s too late",
    ]

    /// Con el flag apagado vuelve el "Ahorrás X %" de antes: es la base del experimento, no el paywall de hoy.
    static let legacy: Set<String> = ["paywall.save_pct"]

    static func isProCopy(_ id: String) -> Bool {
        if id.hasPrefix("paywall.") || id.hasPrefix("hoy.pro_week.") { return true }
        // Los avisos que llevan a Pro: `comun.see_pro`, `neurona.combine_pro`, `circuitos.stuck_pro`, `perfil.pro_pitch`…
        let parts = id.split(whereSeparator: { $0 == "." || $0 == "_" })
        return parts.contains("pro") || id.hasPrefix("planificador.trial.") || id.hasPrefix("capturar.trials.")
    }

    static func load() throws -> [Entry] {
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent() // LumbreCoreTests
            .deletingLastPathComponent() // Tests
            .deletingLastPathComponent() // LumbreCore
            .deletingLastPathComponent() // Packages
            .deletingLastPathComponent() // ios
            .deletingLastPathComponent() // el repo
            .appending(path: "design/copy/copy.json")
        let json = try #require(try JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any])
        let screens = try #require(json["screens"] as? [[String: Any]])
        return screens.flatMap { screen in
            (screen["strings"] as? [[String: Any]] ?? []).compactMap { item in
                guard let id = item["id"] as? String else { return nil }
                return Entry(id: id, es: item["es"] as? String ?? "", en: item["en"] as? String ?? "")
            }
        }
    }

    static func hits(in text: String, _ banned: [String]) -> [String] {
        let lower = text.lowercased()
        var found = banned.filter { word in
            lower.range(of: "(?<![\\p{L}])\(NSRegularExpression.escapedPattern(for: word))", options: .regularExpression) != nil
        }
        // Un porcentaje literal (%% en el copy) huele a descuento.
        if text.replacingOccurrences(of: "%%", with: "¤").contains("¤") { found.append("%") }
        return found
    }

    @Test func proCopyHasNoUrgencyOrDiscounts() throws {
        let entries = try Self.load().filter { Self.isProCopy($0.id) && !Self.legacy.contains($0.id) }
        #expect(entries.count > 40, "tiene que encontrar el copy del paywall")
        for entry in entries {
            #expect(Self.hits(in: entry.es, Self.bannedES).isEmpty, "\(entry.id) (es): \(Self.hits(in: entry.es, Self.bannedES))")
            #expect(Self.hits(in: entry.en, Self.bannedEN).isEmpty, "\(entry.id) (en): \(Self.hits(in: entry.en, Self.bannedEN))")
        }
    }

    /// El escáner encuentra lo que tiene que encontrar (y deja pasar la prueba gratis dicha tal cual).
    @Test func scannerCatchesPressure() {
        #expect(Self.hits(in: "Ofertas: solo hoy", Self.bannedES) == ["oferta", "solo hoy"])
        #expect(Self.hits(in: "Big discounts, today only", Self.bannedEN) == ["discount", "today only"])
        #expect(Self.hits(in: "Ahorrás %lld%%", Self.bannedES) == ["ahorrá", "%"])
        #expect(Self.hits(in: "Tenés %lld días gratis. Si cancelás antes de que terminen, no se te cobra nada.", Self.bannedES).isEmpty)
        #expect(Self.hits(in: "Then %@ a year. Cancel anytime.", Self.bannedEN).isEmpty)
        #expect(Self.hits(in: "Save a link and you're done", Self.bannedEN).isEmpty)
        #expect(Self.hits(in: "Te convence", Self.bannedES).isEmpty)
    }
}
