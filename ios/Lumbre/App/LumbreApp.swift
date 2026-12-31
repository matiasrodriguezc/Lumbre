import LumbreCore
import LumbreDesign
import SwiftUI

@main
struct LumbreApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @AppStorage("theme") private var theme: ThemePreference = .light

    init() {
        LumbreAppearance.configure()
        if FeatureFlag.crowWorld.isEnabled && FeatureFlag.crowMotion.isEnabled {
            // Tirar para actualizar muestra la pluma (`crowRefreshable`): el indicador del sistema queda transparente.
            UIRefreshControl.appearance().tintColor = .clear
        }
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .extensionsBridge()
                .environment(\.api, appDelegate.api)
                .environment(\.purchases, appDelegate.purchases)
                .environment(appDelegate.appModel)
                .environment(\.neuralIdentity, FeatureFlag.neuralIdentity.isEnabled)
                .environment(\.growthCones, FeatureFlag.growthCones.isEnabled)
                .environment(\.crowWorld, FeatureFlag.crowWorld.isEnabled)
                .environment(\.forkHook, FeatureFlag.forkHook.isEnabled)
                .environment(\.crowMotion, FeatureFlag.crowMotion.isEnabled)
                .environment(\.quietScreens, FeatureFlag.quietScreens.isEnabled)
                .environment(\.crowCraft, FeatureFlag.crowWorld.isEnabled && FeatureFlag.crowCraft.isEnabled)
                .environment(\.brandButtons, FeatureFlag.crowWorld.isEnabled && FeatureFlag.brandButtons.isEnabled)
                .preferredColorScheme(theme.colorScheme)
                .tint(Palette.ink)
                // Sin rebote cuando el contenido entra en la pantalla: no hay nada que scrollear.
                // Las pantallas con "tirar para actualizar" lo vuelven a activar.
                .scrollBounceBehavior(.basedOnSize)
        }
    }

    /// Backend según `AppEnvironment` (`-mock`, `-mockGuest`, Supabase).
    static func makeAPI() -> any LumbreAPI {
        AppEnvironment.makeAPI()
    }

    /// StoreKit 2. En Debug, con `-mock` o `-mockGuest`, compras simuladas con los precios de plan.md §8
    /// (correr desde `simctl` no carga `Lumbre.storekit`; desde Xcode, el esquema sí).
    static func makePurchaseService(arguments: [String] = ProcessInfo.processInfo.arguments) -> any PurchaseService {
        #if DEBUG
        if arguments.contains("-mock") || arguments.contains("-mockGuest") {
            return PreviewPurchaseService()
        }
        #endif
        return StoreKitPurchaseService()
    }
}

extension EnvironmentValues {
    /// Backend de la app. Lo inyecta `LumbreApp` según `AppEnvironment`; las previews usan los datos de prueba.
    @Entry var api: any LumbreAPI = MockLumbreAPI()
    /// Cambia cada vez que se guarda algo, para que las pantallas vuelvan a cargar.
    @Entry var dataVersion: Int = 0
    /// Cuántas veces se entró a Hoy: el cuervo vuelve a llegar a la horquilla en cada visita (paso 95o).
    @Entry var todayVisits: Int = 0
}
