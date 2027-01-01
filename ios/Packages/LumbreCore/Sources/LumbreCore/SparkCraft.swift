import Foundation

/// "Cómo se talló" (flag `craft_story`): lo que se puede contar del oficio de un gancho sin IA. Las dos ramitas, lo
/// que tomó de cada una (el principio de cada hallazgo) y qué tan lejos estaban, según lo que guardó el emparejamiento.
public enum SparkCraft {
    /// Qué tan lejos estaban los dos hallazgos entre los pares de la colección. Sale de `distance_percentile`: el
    /// percentil de la distancia del par entre todos los pares posibles de esa persona (más alto, más lejos).
    public enum Distance: Hashable, Sendable {
        /// Por debajo del percentil 15.
        case closest
        /// "Más lejos que n de cada 10 pares" (n de 2 a 8).
        case tenths(Int)
        /// Del percentil 85 para arriba.
        case farthest
    }

    /// Nil si el gancho no guardó la distancia (los viejos, los elegidos a mano).
    public static func distance(percentile: Int?) -> Distance? {
        guard let percentile else { return nil }
        let p = min(max(percentile, 0), 100)
        if p < 15 { return .closest }
        if p >= 85 { return .farthest }
        return .tenths(Int((Double(p) / 10).rounded()))
    }

    /// Lo que el gancho tomó de un hallazgo: su principio, si lo tiene. Sin principio no se inventa nada.
    public static func principle(of concept: Concept) -> String? {
        guard let principle = concept.principle.flatMap(ConceptUpdate.cleanPrinciple) else { return nil }
        return principle
    }
}
