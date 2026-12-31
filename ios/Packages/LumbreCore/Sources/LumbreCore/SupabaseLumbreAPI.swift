import Foundation
import OSLog
import Supabase

/// Backend real (Supabase local o remoto): lee y edita directo con la sesión del usuario y RLS;
/// lo que crea contenido o gasta IA va por las Edge Functions (`backend/openapi.yaml`).
public struct SupabaseLumbreAPI: LumbreAPI {
    /// Credenciales del login de desarrollo. Solo se usan en Debug y nunca van al repo.
    public struct DevCredentials: Sendable {
        public let email: String
        public let password: String

        public init(email: String, password: String) {
            self.email = email
            self.password = password
        }
    }

    let client: SupabaseClient
    let session: SessionGate
    let functions: EdgeFunctions

    /// - Parameters:
    ///   - resetSession: cierra la sesión guardada antes del primer pedido (para probar el primer login).
    ///   - keychainAccessGroup: guarda la sesión en ese grupo de Keychain para que la usen la Share Extension y los
    ///     App Intents (`LumbreShared.keychainAccessGroup`). Si el proceso no tiene el entitlement, queda en el Keychain propio.
    public init(url: URL, publishableKey: String, devCredentials: DevCredentials? = nil, resetSession: Bool = false, keychainAccessGroup: String? = nil) {
        var storage: (any AuthLocalStorage)?
        if let keychainAccessGroup, SharedKeychain.isAvailable(group: keychainAccessGroup) {
            SharedKeychain.migrateSession(key: SharedKeychain.storageKey(for: url), to: keychainAccessGroup)
            storage = KeychainLocalStorage(accessGroup: keychainAccessGroup)
        }
        self.init(url: url, publishableKey: publishableKey, devCredentials: devCredentials, resetSession: resetSession, authStorage: storage)
    }

    /// Para la Share Extension y los App Intents: usa la sesión que guardó la app en el Keychain compartido, sin renovarla
    /// ni abrir otra (la app es la única dueña del refresh token, que el servidor rota). Si no hay sesión o le quedan
    /// menos de cinco minutos, cada pedido falla con `.offline` y el que llama encola la captura para que la mande la app.
    public static func borrowingSharedSession(url: URL, publishableKey: String, keychainAccessGroup: String = LumbreShared.keychainAccessGroup) -> SupabaseLumbreAPI {
        SupabaseLumbreAPI(url: url, publishableKey: publishableKey, devCredentials: nil, resetSession: false,
                          authStorage: KeychainLocalStorage(accessGroup: keychainAccessGroup), mode: .borrowed)
    }

    /// - Parameter authStorage: dónde guarda Auth la sesión. nil = el Keychain (lo normal); los tests usan memoria.
    init(url: URL, publishableKey: String, devCredentials: DevCredentials?, resetSession: Bool, authStorage: (any AuthLocalStorage)?, mode: SessionMode = .owner) {
        let storageKey = SharedKeychain.storageKey(for: url)
        let autoRefresh = mode == .owner
        let auth: SupabaseClientOptions.AuthOptions = if let authStorage {
            .init(storage: authStorage, storageKey: storageKey, autoRefreshToken: autoRefresh, emitLocalSessionAsInitialSession: true)
        } else {
            .init(storageKey: storageKey, autoRefreshToken: autoRefresh, emitLocalSessionAsInitialSession: true)
        }
        let client = SupabaseClient(supabaseURL: url, supabaseKey: publishableKey, options: SupabaseClientOptions(auth: auth))
        self.client = client
        session = SessionGate(devCredentials: devCredentials, resetFirst: resetSession, mode: mode)
        // App Attest solo en la app (dueña de la sesión, Keychain real); los tests usan memoria y la extensión toma prestada la sesión.
        let attests = mode == .owner && (authStorage == nil || authStorage is KeychainLocalStorage)
        functions = EdgeFunctions(supabaseURL: url, publishableKey: publishableKey, attestor: attests ? .shared : nil) {
            try await client.auth.session.accessToken
        }
    }

    // MARK: - Desarrollo

    public func setPlanForDevelopment(_ plan: Plan) async throws {
        guard plan != .guest else { throw LumbreAPIError.unexpected }
        try await perform {
            try await functions.send("dev-plan", body: ["plan": plan.rawValue])
        }
    }

    // MARK: - Soporte

    /// Asegura la sesión, corre el pedido y traduce los errores a `LumbreAPIError`. Muchas escrituras no usan el
    /// resultado del pedido.
    @discardableResult
    func perform<T>(_ operation: () async throws -> T) async throws -> T {
        do {
            try await session.ensure(client)
            return try await operation()
        } catch {
            throw Self.map(error)
        }
    }

    func decode<T: Decodable>(_ type: T.Type, _ data: Data) throws -> T {
        try LumbreJSON.decoder().decode(type, from: data)
    }

    /// Sin red → `.offline`. Los códigos del servidor (Edge Functions y mensajes de PostgREST) → su caso.
    /// Lo demás → `.unexpected`, y se anota el tipo en el log (nunca el contenido).
    static func map(_ error: any Error) -> any Error {
        switch error {
        case is LumbreAPIError, is CancellationError:
            return error
        case _ where isOffline(error):
            return LumbreAPIError.offline
        case let error as URLError where error.code == .cancelled:
            return CancellationError()
        case let error as PostgrestError:
            if let mapped = LumbreAPIError(serverMessage: error.message) { return mapped }
            logger.error("PostgREST: \(error.code ?? "sin código", privacy: .public)")
            return LumbreAPIError.unexpected
        case let error as AuthError:
            switch error.errorCode {
            case .emailExists, .userAlreadyExists: return LumbreAPIError.emailInUse
            case .otpExpired: return LumbreAPIError.invalidCode
            case .validationFailed: return LumbreAPIError.invalidEmail
            case .overEmailSendRateLimit, .overRequestRateLimit: return LumbreAPIError.quotaExceeded
            default:
                logger.error("Auth: \(error.errorCode.rawValue, privacy: .public)")
                return LumbreAPIError.unexpected
            }
        case let error as StorageError:
            logger.error("Storage: \(error.statusCode ?? "sin estado", privacy: .public)")
            return LumbreAPIError.unexpected
        default:
            logger.error("Error inesperado: \(String(describing: type(of: error)), privacy: .public)")
            return LumbreAPIError.unexpected
        }
    }

    /// Errores de conectividad, también cuando vienen envueltos (Auth y Storage a veces envuelven el URLError).
    static func isOffline(_ error: any Error) -> Bool {
        let offlineCodes: Set<URLError.Code> = [
            .notConnectedToInternet, .networkConnectionLost, .cannotFindHost, .cannotConnectToHost,
            .timedOut, .dnsLookupFailed, .dataNotAllowed, .internationalRoamingOff, .callIsActive,
        ]
        var current: (any Error)? = error
        var depth = 0
        while let candidate = current, depth < 5 {
            if let urlError = candidate as? URLError, offlineCodes.contains(urlError.code) { return true }
            let nsError = candidate as NSError
            if nsError.domain == NSURLErrorDomain, offlineCodes.contains(URLError.Code(rawValue: nsError.code)) { return true }
            current = nsError.userInfo[NSUnderlyingErrorKey] as? any Error
            depth += 1
        }
        return false
    }

    static let logger = Logger(subsystem: "com.matiasrodriguezc.lumbre", category: "api")

    // MARK: - Fechas

    /// Día local como lo guarda `sparks.scheduled_for`.
    static func localDay(_ date: Date) -> String {
        LumbreJSON.day(date)
    }

    /// Próxima vez que llega la hora de la chispa ("08:00:00"), hoy o mañana.
    static func nextOccurrence(of time: String, after now: Date = .now, calendar: Calendar = .current) -> Date {
        let parts = time.split(separator: ":").compactMap { Int($0) }
        let hour = parts.first ?? 8
        let minute = parts.dropFirst().first ?? 0
        let today = calendar.date(bySettingHour: hour, minute: minute, second: 0, of: now) ?? now
        return today > now ? today : calendar.date(byAdding: .day, value: 1, to: today) ?? today
    }
}

// MARK: - Sesión

/// Quién maneja la sesión.
enum SessionMode: Sendable {
    /// La app: entra, renueva el token y guarda la sesión.
    case owner
    /// Extensiones y atajos: usan la sesión guardada tal como está, sin renovarla ni crear otra.
    case borrowed
}

/// Un solo inicio de sesión a la vez: varias pantallas cargan en paralelo y comparten el que está en curso.
/// (El actor solo no alcanza: mientras un llamado espera el login, otros entran y abrirían más sesiones.)
actor SessionGate {
    private let devCredentials: SupabaseLumbreAPI.DevCredentials?
    let mode: SessionMode
    private var inFlight: Task<Void, Error>?
    private var resetFirst: Bool
    /// Después de cerrar sesión o borrar la cuenta, el próximo pedido entra como invitado nuevo, no con el login de desarrollo.
    private var useDevCredentials = true

    /// Margen mínimo de vigencia del access token para usar una sesión prestada: así nunca hace falta renovarla a mitad del pedido.
    static let borrowedMargin: TimeInterval = 300

    init(devCredentials: SupabaseLumbreAPI.DevCredentials?, resetFirst: Bool, mode: SessionMode = .owner) {
        self.devCredentials = devCredentials
        self.resetFirst = resetFirst
        self.mode = mode
    }

    /// Usa la sesión guardada en el Keychain; si no hay, entra con el login de desarrollo o como invitado.
    /// Con una sesión prestada, solo la usa si sigue vigente; si no, `.offline` (el que llama encola).
    func ensure(_ client: SupabaseClient) async throws {
        if mode == .borrowed {
            guard let current = client.auth.currentSession,
                  Date(timeIntervalSince1970: current.expiresAt).timeIntervalSinceNow > Self.borrowedMargin
            else { throw LumbreAPIError.offline }
            return
        }
        if let inFlight {
            return try await inFlight.value
        }
        let reset = resetFirst
        resetFirst = false
        let credentials = useDevCredentials ? devCredentials : nil
        let task = Task {
            if reset {
                try? await client.auth.signOut(scope: .local)
            } else {
                do {
                    _ = try await client.auth.session
                    return
                } catch AuthError.sessionMissing {
                    // Primera vez, o después de cerrar sesión.
                } catch let AuthError.api(_, _, _, response) where (400..<500).contains(response.statusCode) {
                    // El servidor ya no acepta la sesión guardada (usuario borrado, refresh token vencido).
                }
                // Cualquier otro error (sin red, servidor caído) se propaga: entrar de nuevo
                // crearía otro invitado y se perdería la bóveda del actual.
            }
            try await Self.signIn(client, credentials: credentials)
        }
        inFlight = task
        defer { inFlight = nil }
        try await task.value
    }

    /// Descarta la sesión guardada y entra de nuevo.
    func restart(_ client: SupabaseClient) async throws {
        guard mode == .owner else { throw LumbreAPIError.offline }
        try? await client.auth.signOut(scope: .local)
        try await ensure(client)
    }

    /// Cierra la sesión en este dispositivo. No falla: si el servidor no responde, igual se borra la local.
    func signOut(_ client: SupabaseClient) async {
        guard mode == .owner else { return }
        useDevCredentials = false
        try? await client.auth.signOut(scope: .local)
    }

    static func signIn(_ client: SupabaseClient, credentials: SupabaseLumbreAPI.DevCredentials?) async throws {
        if let credentials {
            try await client.auth.signIn(email: credentials.email, password: credentials.password)
        } else {
            try await client.auth.signInAnonymously(data: deviceMetadata)
        }
    }

    /// Zona horaria e idioma del teléfono: el trigger `on_auth_user_created` arma el perfil con esto.
    static var deviceMetadata: [String: AnyJSON] {
        [
            "timezone": .string(TimeZone.current.identifier),
            "locale": .string(Locale.current.language.languageCode?.identifier == "en" ? "en" : "es"),
        ]
    }
}

