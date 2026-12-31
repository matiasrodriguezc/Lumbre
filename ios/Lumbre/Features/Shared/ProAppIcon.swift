import LumbreCore
import UIKit

/// El ícono Pro: el cuervo con el ala abierta, el mismo logo Pro de la app (flag `pro_app_icon`).
/// Se pone solo al pasar a Pro y vuelve al de siempre si el plan se termina; no se le pregunta al usuario.
/// iOS avisa siempre el cambio de ícono con su propio cartel, que no se puede evitar.
enum ProAppIcon {
    static let name = "AppIcon-Pro"
    /// El último plan conocido, para lo que aparece antes de cargar el perfil (el splash).
    static let lastKnownProKey = "lastKnownPro"

    @MainActor
    static func sync(isPro: Bool) {
        let app = UIApplication.shared
        guard FeatureFlag.proAppIcon.isEnabled, app.supportsAlternateIcons else { return }
        let wanted: String? = isPro ? name : nil
        guard app.alternateIconName != wanted else { return }
        Task { try? await app.setAlternateIconName(wanted) }
    }
}
