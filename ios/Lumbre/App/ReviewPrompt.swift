import LumbreCore
import StoreKit
import UIKit

/// El pedido de reseña de la App Store (plan.md §12; auditoría G8, flag `review_prompt`): después del tercer gancho
/// guardado o de "¡Picó!". Como mucho una vez por versión, nunca durante una animación ni después de un error: solo se
/// llama desde los caminos que salieron bien, y espera a que no haya ninguna hoja ni modal en pantalla.
@MainActor
enum ReviewPrompt {
    private static let savedKey = "review.savedSparks"
    private static let versionKey = "review.lastVersion"
    /// Hay un pedido esperando a que la pantalla quede quieta.
    private static var pending: Task<Void, Never>?

    /// Se guardó un gancho. Al tercero (y después, si todavía no se pidió en esta versión), pide la reseña.
    static func sparkSaved() {
        let count = UserDefaults.standard.integer(forKey: savedKey) + 1
        UserDefaults.standard.set(count, forKey: savedKey)
        if count >= 3 { request(trigger: "third_saved") }
    }

    /// Contestó "Sí, hice algo" en el seguimiento.
    static func picked() {
        request(trigger: "pico")
    }

    private static var currentVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0"
    }

    private static func request(trigger: String) {
        guard FeatureFlag.reviewPrompt.isEnabled,
              UserDefaults.standard.string(forKey: versionKey) != currentVersion,
              pending == nil else { return }
        pending = Task { @MainActor in
            defer { pending = nil }
            // Deja terminar el aviso de guardado o el tirón de "¡Picó!" (≈ 2 s) y espera hasta 20 s a que no haya
            // ninguna hoja ni modal arriba (el reveal es un modal a pantalla completa).
            try? await Task.sleep(for: .seconds(2.5))
            for _ in 0..<20 {
                if let scene = quietScene() {
                    try? await Task.sleep(for: .seconds(0.8))
                    guard quietScene() == scene, !Task.isCancelled else { continue }
                    UserDefaults.standard.set(currentVersion, forKey: versionKey)
                    Analytics.track(.reviewRequested(trigger: trigger))
                    AppStore.requestReview(in: scene)
                    return
                }
                try? await Task.sleep(for: .seconds(1))
            }
        }
    }

    /// La escena activa, si no tiene nada presentado encima.
    private static func quietScene() -> UIWindowScene? {
        let scene = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first { $0.activationState == .foregroundActive }
        guard let scene, let root = scene.keyWindow?.rootViewController, root.presentedViewController == nil else { return nil }
        return scene
    }
}
