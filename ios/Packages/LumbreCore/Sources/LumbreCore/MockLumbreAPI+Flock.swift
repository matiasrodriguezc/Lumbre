// Solo en Debug (tests, previews y `-mock`).
#if DEBUG
import Foundation

extension MockLumbreAPI {
    /// `-mockFounder` hace a la persona de prueba miembro de la Primera bandada.
    public func claimFoundingMember() async throws -> Bool {
        ProcessInfo.processInfo.arguments.contains("-mockFounder")
    }

    /// Nombres inventados para ver la pantalla de créditos. `-mockNoCredits` la deja vacía.
    public func foundingCredits() async throws -> [FoundingCredit] {
        if ProcessInfo.processInfo.arguments.contains("-mockNoCredits") { return [] }
        return MockData.foundingCredits
    }
}

extension MockData {
    /// Ficticios (de prueba): ninguno es una persona real de la fila.
    static let foundingCredits: [FoundingCredit] = [
        "Ana Prueba", "Beto Ejemplo", "Caro M.", "Dani de Rosario", "Eli Bosque", "Fede Ruiz", "Gabi T.",
        "Hugo Bianchi", "Iara", "Juli Cuervo", "Kai N.", "Lu Fernández", "Mora S.", "Nico P.",
    ].enumerated().map { FoundingCredit(name: $1, place: $0 + 1) }
}
#endif
