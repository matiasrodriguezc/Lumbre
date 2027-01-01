import SwiftUI
import UIKit

public enum LumbreAppearance {
    /// Configura lo que SwiftUI no expone: los títulos de navegación (grande y chico) en Fraunces. Se llama al
    /// arrancar (para las barras que se crean después, vía el proxy de apariencia) y cada vez que la escena vuelve a
    /// estar activa (`reapply()`), para las barras que ya existen.
    @MainActor
    public static func configure() {
        let (large, inline) = titleAttributes()
        let navigationBar = UINavigationBar.appearance()
        navigationBar.largeTitleTextAttributes = large
        // El título chico (pantallas que se abren desde otra, hojas) también en Fraunces, como el grande de Hoy.
        navigationBar.titleTextAttributes = inline
    }

    /// Vuelve a poner Fraunces en las barras de navegación que ya están en pantalla.
    ///
    /// El proxy de `configure()` solo se aplica cuando una barra entra en una ventana. Si después la barra rearma su
    /// apariencia (al volver de otra app, con el cambio de rasgos que hace iOS para las capturas del selector de apps,
    /// o cuando SwiftUI le pone un `UINavigationBarAppearance` nuevo), el título puede quedar en la fuente del
    /// sistema. Acá se escriben los atributos en cada barra y en sus apariencias, copiándolas para no tocar el fondo.
    @MainActor
    public static func reapply() {
        configure()
        let (large, inline) = titleAttributes()
        for scene in UIApplication.shared.connectedScenes {
            guard let windowScene = scene as? UIWindowScene else { continue }
            for window in windowScene.windows {
                for bar in navigationBars(in: window) {
                    bar.largeTitleTextAttributes = large
                    bar.titleTextAttributes = inline
                    bar.standardAppearance = styled(bar.standardAppearance, large: large, inline: inline)
                    if let edge = bar.scrollEdgeAppearance {
                        bar.scrollEdgeAppearance = styled(edge, large: large, inline: inline)
                    }
                    if let compact = bar.compactAppearance {
                        bar.compactAppearance = styled(compact, large: large, inline: inline)
                    }
                }
            }
        }
    }

    @MainActor
    private static func titleAttributes() -> (large: [NSAttributedString.Key: Any], inline: [NSAttributedString.Key: Any]) {
        let ink = UIColor(named: PaletteName.ink, in: .module, compatibleWith: nil) ?? .label
        let largeTitle = UIFontMetrics(forTextStyle: .largeTitle).scaledFont(for: LumbreFont.uiDisplay(.title1, size: DisplayStyle.title1.size))
        let inlineTitle = UIFontMetrics(forTextStyle: .headline).scaledFont(for: LumbreFont.uiDisplay(.title2, size: 20))
        return ([.font: largeTitle, .foregroundColor: ink], [.font: inlineTitle, .foregroundColor: ink])
    }

    @MainActor
    private static func styled(_ appearance: UINavigationBarAppearance, large: [NSAttributedString.Key: Any],
                               inline: [NSAttributedString.Key: Any]) -> UINavigationBarAppearance {
        let copy = appearance.copy()
        copy.largeTitleTextAttributes = large
        copy.titleTextAttributes = inline
        return copy
    }

    @MainActor
    private static func navigationBars(in view: UIView) -> [UINavigationBar] {
        if let bar = view as? UINavigationBar { return [bar] }
        return view.subviews.flatMap { navigationBars(in: $0) }
    }
}

/// Tema elegido en Perfil. El gris es el de marca y el default; el grafito es el oscuro.
public enum ThemePreference: String, CaseIterable, Identifiable, Sendable {
    case light
    case dark
    case system

    public var id: String { rawValue }

    public var colorScheme: ColorScheme? {
        switch self {
        case .dark: return .dark
        case .light: return .light
        case .system: return nil
        }
    }
}
