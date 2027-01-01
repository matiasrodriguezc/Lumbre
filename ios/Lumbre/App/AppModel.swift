import LumbreCore
import Observation
import SwiftUI

enum AppTab: Hashable {
    case today, vault, projects, profile
    /// No es un destino: abre la sheet de Capturar.
    case capture
}

/// Lo que abre un link profundo, una push, el widget o un App Intent.
enum AppRoute: Hashable {
    case today
    /// `entry` llega hasta `spark_revealed`: `app`, `push` o `widget`.
    case spark(Spark.ID, entry: String = "app")
    /// El planificador de una chispa, apilado sobre su detalle.
    case planner(Spark.ID)
    case concept(Concept.ID)
    case capture(entry: String)
    case paywall(trigger: String)
}

/// Estado global de la app: sesión, perfil, navegación y paywall.
/// `LumbreApp` lo crea y lo inyecta con `.environment(appModel)`; las pantallas lo leen con `@Environment(AppModel.self)`.
@MainActor
@Observable
final class AppModel {
    /// nil mientras carga el primer perfil.
    private(set) var profile: Profile?
    private(set) var profileError: Error?

    var selectedTab: AppTab = .today
    /// Ruta pendiente: la pantalla correspondiente la consume y la vuelve a nil.
    var pendingRoute: AppRoute?

    /// Paywall abierto, con el `trigger` de `paywall_shown` (`planner`, `distill`, `extra_sparks`, `settings`…).
    var paywallTrigger: String?
    /// Sheet de Capturar abierta, con el `entry` de `capture_opened`.
    var captureEntry: String?
    /// Sheet de crear cuenta abierta, con el `trigger` de `account_prompt_shown` (`extra_sparks`, `planner`…).
    var accountTrigger: String?
    /// Sheet "Tus ideas y la IA" abierta (cuando algo que usa IA no tiene permiso).
    var isAskingAIConsent = false
    /// Hoja de importar notas abierta (flag `import_notes`): vacía o con las notas que mandó el atajo.
    var importRequest: ImportRequest?

    /// Cambia cada vez que se guarda algo, para que las pantallas vuelvan a cargar.
    private(set) var dataVersion = 0
    /// Cambia al cerrar sesión o borrar la cuenta: `RootView` vuelve a cargar el perfil desde cero.
    private(set) var sessionVersion = 0
    /// Solo Debug ("Volver a ver el onboarding"): muestra el onboarding aunque el perfil ya lo haya terminado.
    private(set) var isReplayingOnboarding = false

    var isPro: Bool { profile?.isPro ?? false }
    var isGuest: Bool { profile?.isGuest ?? true }
    var needsOnboarding: Bool {
        guard let profile else { return false }
        return !profile.isOnboarded || isReplayingOnboarding
    }

    func loadProfile(api: any LumbreAPI) async {
        do {
            profile = try await api.profile()
            profileError = nil
        } catch {
            profileError = error
        }
        // Sin frenar el arranque: es una llamada aparte y, si falla, queda lo último que se supo.
        Task { await refreshFoundingMember(api: api) }
    }

    /// Primera bandada (flag `first_flock`): si la persona es miembro. Se guarda en el teléfono para que los flags
    /// "bandada primero" (`EarlyAccess`) se lean sin red en el próximo arranque. Un invitado nunca lo es.
    private(set) var isFoundingMember = EarlyAccess.isFoundingMember

    func refreshFoundingMember(api: any LumbreAPI) async {
        guard let profile, !profile.isGuest else {
            if profile?.isGuest == true { EarlyAccess.setFoundingMember(false) }
            isFoundingMember = EarlyAccess.isFoundingMember && FeatureFlag.firstFlock.isEnabled
            return
        }
        isFoundingMember = await FirstFlock.refresh(api: api)
    }

    func setProfile(_ profile: Profile) {
        self.profile = profile
    }

    /// Último paso del onboarding: guarda el perfil y cae en Hoy.
    func completeOnboarding(with profile: Profile) {
        self.profile = profile
        isReplayingOnboarding = false
        selectedTab = .today
        dataVersion += 1
    }

    /// Solo Debug: vuelve a mostrar el onboarding sin borrar nada.
    func replayOnboarding() {
        isReplayingOnboarding = true
    }

    /// Avisa a las pantallas que hay datos nuevos.
    func dataChanged() {
        dataVersion += 1
    }

    /// Abre el paywall.
    func presentPaywall(trigger: String) {
        paywallTrigger = trigger
    }

    /// Le pide la cuenta a un invitado (por ejemplo, cuando el servidor responde `account_required`).
    func presentAccount(trigger: String) {
        guard isGuest else { return }
        Analytics.track(.accountPromptShown(trigger: trigger))
        accountTrigger = trigger
    }

    /// Vuelve a mostrar el pedido de consentimiento para IA.
    func presentAIConsent() {
        isAskingAIConsent = true
    }

    /// Después de crear la cuenta o entrar a otra: el perfil nuevo y las pantallas vuelven a cargar.
    /// Si entró a otra cuenta ya configurada, cae en Hoy sin pasar por el onboarding.
    func accountChanged(to profile: Profile, purpose: EmailCodePurpose) {
        self.profile = profile
        profileError = nil
        if purpose == .signIn {
            selectedTab = .today
            pendingRoute = nil
            isReplayingOnboarding = false
        }
        dataVersion += 1
    }

    /// Abre la hoja de importar notas. Con `notes` (las del atajo de Apple Notes) va directo a la vista previa.
    func presentImport(notes: [ImportNote]? = nil, origin: ImportOrigin? = nil) {
        guard FeatureFlag.importNotes.isEnabled else { return }
        importRequest = ImportRequest(notes: notes, origin: origin)
    }

    func presentCapture(entry: String = "fab") {
        captureEntry = entry
    }

    /// Un aviso corto ("Hallazgo guardado") sobre la pantalla de abajo. Las hojas se cierran primero y el aviso sale
    /// recién cuando terminó de bajar la hoja (paso 95j), así se entiende.
    private(set) var toast: AppToast?

    func showToast(_ message: String, art: AppToast.Art = .twig, after delay: Duration = .milliseconds(400),
                   for duration: Duration = .milliseconds(1800)) {
        let toast = AppToast(message: message, art: art)
        Task { @MainActor in
            try? await Task.sleep(for: delay)
            self.toast = toast
            AccessibilityNotification.Announcement(message).post()
            try? await Task.sleep(for: duration)
            if self.toast?.id == toast.id { self.toast = nil }
        }
    }

    func open(_ route: AppRoute) {
        switch route {
        case .today, .spark, .planner:
            selectedTab = .today
            pendingRoute = route
        case .concept:
            selectedTab = .vault
            pendingRoute = route
        case .capture(let entry):
            presentCapture(entry: entry)
        case .paywall(let trigger):
            presentPaywall(trigger: trigger)
        }
    }

    /// Después de cerrar sesión o borrar la cuenta: vuelve al onboarding.
    func reset() {
        profile = nil
        profileError = nil
        selectedTab = .today
        pendingRoute = nil
        paywallTrigger = nil
        captureEntry = nil
        accountTrigger = nil
        isAskingAIConsent = false
        importRequest = nil
        // Las huellas de lo importado son de esta cuenta.
        ImportHistory().clear()
        isReplayingOnboarding = false
        dataVersion += 1
        sessionVersion += 1
    }
}

struct AppToast: Identifiable, Equatable {
    /// El dibujo que acompaña al aviso, uno por momento del catálogo de movimiento (paso 95e).
    enum Art: Equatable {
        /// Hallazgo guardado: el cuervo pisa la ramita.
        case twig
        /// Idea guardada: el cuervo queda parado sobre el gancho.
        case hookKept
        /// Idea guardada en un proyecto: el gancho entra en el hueco del tronco.
        case hookStashed
        /// No me sirve: la ramita cae.
        case twigDrop
        /// Proyecto creado: la herramienta escalonada.
        case projectTool
    }

    let id = UUID()
    let message: String
    var art: Art = .twig
}
