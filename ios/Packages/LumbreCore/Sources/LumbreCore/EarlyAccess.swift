import Foundation

/// Primera bandada (flag `first_flock`, `docs/diseno-app.md` E3): quienes se anotaron en la lista de espera antes del
/// lanzamiento y entraron a la app con ese mismo email verificado. Ven algunas cosas antes que todos.
///
/// Cómo se le da algo primero a la bandada: se suma el flag a `flockFirst` y en PostHog se deja apagado para el resto.
/// Para la bandada queda prendido igual; cuando sale para todos, se prende en PostHog y se saca de acá.
/// Un `-flag.<nombre> NO` de arranque le gana a esto (para probar).
public enum EarlyAccess {
    /// Los flags que la Primera bandada ve primero.
    public static let flockFirst: Set<FeatureFlag> = [.timeIngredient]

    static let memberKey = "earlyAccess.foundingMember"

    /// Lo último que dijo el servidor (`claim_founding_member`), guardado para el próximo arranque.
    public static var isFoundingMember: Bool {
        UserDefaults.standard.bool(forKey: memberKey)
    }

    public static func setFoundingMember(_ value: Bool) {
        UserDefaults.standard.set(value, forKey: memberKey)
    }

    /// Si el flag está prendido para esta persona por ser de la bandada. `first_flock` nunca se abre a sí mismo.
    static func opensEarly(_ flag: FeatureFlag) -> Bool {
        guard flag != .firstFlock, flockFirst.contains(flag), isFoundingMember else { return false }
        return FeatureFlag.firstFlock.isEnabled
    }
}
