import LumbreCore
import LumbreDesign
import SwiftUI

@main
struct LumbreApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @AppStorage("theme") private var theme: ThemePreference = .light
    @Environment(\.scenePhase) private var scenePhase

    init() {
        LumbreAppearance.configure()
        // Tirar para actualizar muestra la pluma (`crowRefreshable`): el indicador del sistema queda transparente.
        UIRefreshControl.appearance().tintColor = .clear
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .extensionsBridge()
                .environment(\.api, appDelegate.api)
                .environment(\.purchases, appDelegate.purchases)
                .environment(appDelegate.appModel)
                .preferredColorScheme(theme.colorScheme)
                .tint(Palette.ink)
                // Sin rebote cuando el contenido entra en la pantalla: no hay nada que scrollear.
                // Las pantallas con "tirar para actualizar" lo vuelven a activar.
                .scrollBounceBehavior(.basedOnSize)
                // Al volver de otra app (Safari), las barras ya creadas pueden perder Fraunces: se les vuelve a poner.
                .onChange(of: scenePhase) { _, phase in
                    if phase == .active { LumbreAppearance.reapply() }
                }
        }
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
    /// Backend de la app. Lo inyecta `LumbreApp` según `AppEnvironment`; en Debug, las previews usan los datos de prueba.
    #if DEBUG
    @Entry var api: any LumbreAPI = MockLumbreAPI()
    #else
    @Entry var api: any LumbreAPI = AppEnvironment.api
    #endif
    /// Cambia cada vez que se guarda algo, para que las pantallas vuelvan a cargar.
    @Entry var dataVersion: Int = 0
    /// Cuántas veces se entró a Hoy: el cuervo vuelve a llegar a la horquilla en cada visita (paso 95o).
    @Entry var todayVisits: Int = 0
}
