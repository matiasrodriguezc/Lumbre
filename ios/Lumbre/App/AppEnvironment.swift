import Foundation
import LumbreCore

/// A qué backend se conecta la app.
///
/// - Debug: el Supabase local (`cd backend && supabase start`) por defecto; `-remote` usa `lumbre-dev`.
///   `-mock`, `-mockPro` y `-mockGuest`: los datos de prueba, sin red (solo existen en Debug).
/// - Release: el proyecto que dicen las claves `LumbreBackendURL` y `LumbreBackendPublishableKey` de
///   `Config/Release-Info.plist`. Hoy apuntan a `lumbre-dev`; el paso 41 las cambia por el proyecto de producción.
///
/// El cliente real va envuelto en `CachedLumbreAPI`: sin red, las pantallas muestran lo último que cargaron.
enum AppEnvironment {
    struct Backend: Equatable {
        let url: URL
        /// Las claves publicables son públicas por diseño: el acceso lo controla RLS.
        let publishableKey: String

        /// La local es la fija de la CLI de Supabase (`supabase status`), igual en todas las máquinas.
        static let local = Backend(url: URL(string: "http://127.0.0.1:55521")!, publishableKey: "sb_publishable_ACJWlzQHlZjBrEguHvfOxg_3BJgxAaH")
        /// `lumbre-dev`, para `-remote` en Debug.
        static let dev = Backend(url: URL(string: "https://udewtaksxfnnchuhydnr.supabase.co")!, publishableKey: "sb_publishable_ADEMGV9zODm5gMuz4MDXmg_9Z0by8-m")

        /// El backend de Release, leído del Info.plist (`LumbreBackendURL` y `LumbreBackendPublishableKey`).
        static var configured: Backend {
            guard
                let url = (Bundle.main.object(forInfoDictionaryKey: "LumbreBackendURL") as? String).flatMap(URL.init(string:)),
                let key = Bundle.main.object(forInfoDictionaryKey: "LumbreBackendPublishableKey") as? String, !key.isEmpty
            else { fatalError("Faltan LumbreBackendURL y LumbreBackendPublishableKey en el Info.plist de Release") }
            return Backend(url: url, publishableKey: key)
        }
    }

    /// El backend de la app, creado una sola vez. `AppDelegate` lo inyecta en el entorno.
    static let api: any LumbreAPI = makeAPI()

    /// Argumentos de arranque (esquema → Run → Arguments, o `xcrun simctl launch … <arg>`):
    /// `-mock`, `-mockPro`, `-mockGuest`, `-remote`, `-resetSession` y `-seedUser` (ver `ios/README.md`).
    static func makeAPI(arguments: [String] = ProcessInfo.processInfo.arguments) -> any LumbreAPI {
        #if DEBUG
        if let mock = makeMockAPI(arguments: arguments) {
            // Sin backend, la Share Extension y los atajos solo encolan; el widget igual muestra la chispa de prueba.
            LumbreShared.backend = nil
            return CachedLumbreAPI(wrapping: mock, storage: .inMemory, sharesWithExtensions: true)
        }
        let backend: Backend = arguments.contains("-remote") ? .dev : .local
        // `-resetSession`: arranca sin sesión, para probar el primer login sin borrar el Keychain del simulador.
        let resetSession = arguments.contains("-resetSession")
        #else
        let backend = Backend.configured
        let resetSession = false
        #endif
        let api = SupabaseLumbreAPI(
            url: backend.url,
            publishableKey: backend.publishableKey,
            devCredentials: devCredentials(for: backend, arguments: arguments),
            resetSession: resetSession,
            keychainAccessGroup: LumbreShared.keychainAccessGroup
        )
        // Las extensiones mandan al mismo backend con la sesión que la app deja en el Keychain compartido.
        LumbreShared.backend = .init(url: backend.url, publishableKey: backend.publishableKey)
        // La caché del backend local va aparte, para no mezclar usuarios de dos bases distintas.
        let storage: CachedLumbreAPI.Storage = backend == .local
            ? .file(LumbreShared.containerURL.appending(path: "Cache-local.store"))
            : .shared
        return CachedLumbreAPI(wrapping: api, storage: storage)
    }

    #if DEBUG
    private static func makeMockAPI(arguments: [String]) -> MockLumbreAPI? {
        // `-mockProWeek planner -mockProDay 2` (con `-mockPro`): la primera semana de Pro, comprada desde ese paywall.
        ProFirstWeek.applyLaunchArguments(arguments)
        // `-mockRunwayDays 3`: pocos pares buenos en Hoy (el aviso de capturar más y los temas puente).
        let runway = arguments.firstIndex(of: "-mockRunwayDays").flatMap { arguments.indices.contains($0 + 1) ? Int(arguments[$0 + 1]) : nil }
        if arguments.contains("-mockGuest") { return MockLumbreAPI(onboarded: false) }
        // `-mockMissed`: cuatro chispas diarias de días anteriores sin abrir (Volver sin culpa).
        let missed = arguments.contains("-mockMissed")
        // `-mockPlannedIdeas`: arranca con 3 ideas con plan, para ver el pedido de principios propios en el planificador.
        let planned = arguments.contains("-mockPlannedIdeas") ? 3 : 0
        // `-mockWeekly`: resumen semanal con las chispas guardadas y una pregunta de seguimiento en Hoy.
        let weekly = arguments.contains("-mockWeekly")
        // `-mockFirstSpark`: solo el gancho de hoy, sin anteriores, para ver la segunda chance (paso 104).
        let firstSpark = arguments.contains("-mockFirstSpark")
        // `-mockAim`: el proyecto tiene problema y está en la mira; el gancho de hoy es para él (paso 99).
        let aim = arguments.contains("-mockAim")
        // `-mockTaste`: las palabras que más se repiten en "¿Qué te gustó?" (la tarjeta de tu gusto en Hoy).
        let taste = arguments.contains("-mockTaste")
        // `-mockChoices`: dos semanas ya elegidas en Tu semana; la tercera pide los principios.
        let choices = arguments.contains("-mockChoices") ? 2 : 0
        // `-mockAimLimit` (con `-mockAim`): ya se usaron los 3 cambios de mira del día; el próximo muestra el aviso.
        let aimChanges = arguments.contains("-mockAimLimit") ? 3 : 0
        // `-mockFewHooks`: solo dos ganchos guardados en el año (Tu año en ganchos muestra el estado tranquilo).
        let fewHooks = arguments.contains("-mockFewHooks")
        if arguments.contains("-mockPro") {
            return MockLumbreAPI(plan: .pro, runwayDays: runway, missedSparks: missed, plannedIdeas: planned, weekly: weekly, firstSpark: firstSpark,
                                 aim: aim, taste: taste, weeklyChoices: choices, aimChangesUsed: aimChanges, fewYearHooks: fewHooks)
        }
        if arguments.contains("-mock") {
            return MockLumbreAPI(runwayDays: runway, missedSparks: missed, plannedIdeas: planned, weekly: weekly, firstSpark: firstSpark, aim: aim,
                                 taste: taste, weeklyChoices: choices, aimChangesUsed: aimChanges, fewYearHooks: fewHooks)
        }
        return nil
    }
    #endif

    /// Login de desarrollo, solo en Debug. Sin credenciales, la app entra como invitado.
    /// - Remoto: `Resources/DevCredentials.plist` (fuera del repo) con `email` y `password`.
    /// - Local: con `-seedUser`, Ana, la usuaria de `backend/supabase/seed.sql` (su contraseña está en el seed y solo existe en local).
    private static func devCredentials(for backend: Backend, arguments: [String]) -> SupabaseLumbreAPI.DevCredentials? {
        #if DEBUG
        if backend == .local {
            guard arguments.contains("-seedUser") else { return nil }
            return .init(email: "ana@lumbre.test", password: "lumbre-dev-local")
        } else {
            guard
                let url = Bundle.main.url(forResource: "DevCredentials", withExtension: "plist"),
                let data = try? Data(contentsOf: url),
                let plist = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: String],
                let email = plist["email"], let password = plist["password"]
            else { return nil }
            return .init(email: email, password: password)
        }
        #else
        return nil
        #endif
    }
}
