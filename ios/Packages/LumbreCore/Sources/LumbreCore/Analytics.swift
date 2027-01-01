import Foundation
import os

/// Eventos de la app (fuente A de `docs/analytics.md` §5). Los del servidor los emite el backend.
/// Nunca llevan contenido del usuario: solo tipos, rangos, slugs e ids.
public enum AnalyticsEvent: Sendable, Equatable {
    // Onboarding y cuenta
    case onboardingStarted
    case onboardingStepCompleted(step: String, index: Int)
    case seedIdeaAdded(index: Int, input: String)
    case sparkHourSet(hour: Int, isDefault: Bool, context: String)
    case pushPermissionPrompted(context: String)
    case pushPermissionResponded(granted: Bool, systemPromptShown: Bool)
    case guestEntered
    case accountPromptShown(trigger: String)
    /// Entra a una cuenta que ya existía (`account_linked`, cuando un invitado crea la suya, lo manda el servidor).
    case signedIn(method: String)
    case aiConsentResponded(granted: Bool)
    case onboardingCompleted(durationSeconds: Int, profilesCount: Int, seedsCount: Int)
    // Captura
    case captureOpened(entry: String)
    case captureSubmitted(entry: String, sourceType: SourceType, distillRequested: Bool, offline: Bool, words: Int)
    case captureFailed(reason: String)
    case ocrCompleted(kind: String, success: Bool, words: Int)
    case offlineQueueFlushed(count: Int)
    case distillFallbackShown(reason: String)
    case conceptDraftResolved(action: String)
    case conceptCategoryChanged(context: String)
    // Importar notas (paso 89). `source`: `markdown_files`, `obsidian_folder`, `apple_notes`.
    case importPreviewed(source: String, notes: Int, alreadyImported: Int)
    case importSubmitted(source: String, selected: Int, discarded: Int, categories: Int)
    // Chispa
    case notificationOpened(type: String, minutesAfterSent: Int?)
    case sparkRevealed(mode: SparkMode, isFirst: Bool, entry: String, reduceMotion: Bool)
    case sparkExtraRequested(mode: SparkMode, source: String)
    /// Swipe en el reveal (flag `reveal_swipe`): `direction` es `save` o `dismiss`; `input`, `gesture` o `accessibility_action`.
    case sparkSwiped(mode: SparkMode, direction: String, input: String)
    case sparkEmptyStateShown(reason: String)
    /// Volver sin culpa (flag `return_no_guilt`): Hoy muestra el repaso de las diarias sin abrir. `count` es 1 a 3.
    case catchUpShown(count: Int)
    /// En el repaso: `saved`, `skipped` (dejar pasar) u `opened` (abrir la chispa entera). `position` empieza en 1.
    case catchUpAction(action: String, position: Int)
    /// `format`: `story` (1080 × 1920) o `feed` (1080 × 1350).
    case shareCardCreated(mode: SparkMode, format: String)
    case sparkShared(activityType: String?)
    /// La tarjeta de "¡Picó!" (flag `done_share`): `format` como en `share_card_created`.
    case doneCardCreated(format: String)
    /// Se pidió la reseña de la App Store (flag `review_prompt`): `trigger` es `third_saved` o `pico`.
    case reviewRequested(trigger: String)
    case aiContentReported(object: String, reason: ReportReason)
    /// "Cómo se talló" (flag `craft_story`): se abrió el pliegue del reveal (`reveal`) o se vio en el detalle (`detail`).
    case craftOpened(context: String)
    /// Lo que juntó el cuervo (flag `crow_collection`): se abrió la hoja desde `today` o `vault`, y se guardó uno
    /// (`position` empieza en 1).
    case crowCollectionOpened(entry: String)
    case crowFindSaved(position: Int)
    /// Tu año en ganchos: `entry` es `profile` o `today`; al compartir, el formato (`story`, `print`) y cuántos ganchos.
    case yearInHooksOpened(entry: String)
    case yearInHooksShared(format: String, hooks: Int)
    /// Primera bandada (flag `first_flock`): se abrieron los créditos desde Perfil y se tocó "Escribile a Matías".
    case firstFlockCreditsOpened
    case firstFlockMailOpened
    /// El oficio (flag `craft_levels`): se abrió el camino (`entry`: `profile`), una lección (`entry`: `path` o `today`)
    /// y su ejercicio (`place`: capture, collection, today, planner o principles).
    case craftPathOpened(entry: String, unlocked: Int)
    case craftLessonOpened(lesson: String, entry: String)
    case craftExerciseTapped(lesson: String, place: String)
    /// Hacé gancho con alguien (flag `shared_hook`): se creó el link (`with_name`: si firmó con un nombre), se abrió un
    /// link (`state`: open, expired, taken, own o joined), se hizo el gancho y se abrió uno desde "Con alguien" (`role`).
    /// Nunca títulos, principios ni nombres.
    case sharedHookInviteCreated(withName: Bool)
    case sharedHookLinkOpened(state: String)
    case sharedHookMade(withName: Bool)
    case sharedHookOpened(role: String)
    // Bóveda
    case vaultSearched(words: Int, results: Int)
    case vaultFiltered(domain: String)
    case conceptOpened(entry: String)
    /// Desde una neurona que nació de una chispa, abre la chispa original (flag `spark_neuron`).
    case sparkOriginOpened
    /// Temas puente (flag `bridge_topics`): la tarjeta se vio en `vault` o `today`. Los dominios son slugs de la lista cerrada.
    case bridgeTopicsShown(screen: String, topicsCount: Int, domainA: String, domainB: String)
    /// Tocó un tema: `search` (buscar en la web) o `copy`. `index` empieza en 1.
    case bridgeTopicTapped(screen: String, index: Int, action: String)
    // Planificador, proyectos y export
    case plannerOpened(entry: String)
    case plannerLensUsed(lens: PlannerLens, mode: PlannerMode, method: PlannerMethod)
    /// Principios propios: `source` es `prompt` (el pedido después de 3 ideas con plan) o `profile`.
    case principlesPromptShown(plannedIdeas: Int)
    case principlesSaved(count: Int, source: String)
    case principlesDismissed(plannedIdeas: Int)
    /// Resumen semanal (flag `weekly_summary`): la tarjeta se vio en Hoy, se abrió el detalle, y desde el detalle se
    /// abrió una chispa (`recommended`: si era la recomendada). La respuesta al seguimiento la manda el servidor
    /// (`idea_followup_answered`).
    case weeklySummaryShown(sparks: Int)
    case weeklySummaryOpened(sparks: Int)
    case weeklySummarySparkOpened(recommended: Bool)
    case ideaFollowupShown(attempt: Int)
    /// Hoy con una sola tarjeta secundaria (flag `one_secondary_card`): `kind` es catch_up, followup, weekly, bridge,
    /// widget o taste. `action` en las que se pueden cerrar: dismissed, opened o saved.
    case secondaryCardShown(kind: String)
    case secondaryCardAction(kind: String, action: String)
    case plannerTrialNoticeShown
    case plannerTrialEnded(sparkMessages: Int)
    /// "Cómo funciona" (paso 95g): `context` es `onboarding` o `profile`.
    case howItWorksClosed(context: String, cardsSeen: Int, skipped: Bool)
    /// Proyectos en la mira (paso 99): crear o editar un proyecto, y cambiar cuál está en la mira (`context`:
    /// `form`, `list` o `today`; `free_today` es "Libre por hoy").
    case projectSaved(created: Bool, hasProblem: Bool, aimed: Bool)
    case projectAimChanged(aimed: Bool, context: String)
    case markdownExported(object: String)
    // Pro
    case paywallShown(trigger: String, variant: String)
    case paywallDismissed(trigger: String, variant: String, secondsVisible: Int)
    case purchaseStarted(product: String, trigger: String, variant: String)
    case purchaseRestored(found: Bool)
    // Widget, perfil y privacidad
    case widgetTapped(action: String, size: String)
    case settingsChanged(setting: String)
    case errorShown(screen: String, code: String)

    public var name: String {
        switch self {
        case .onboardingStarted: "onboarding_started"
        case .onboardingStepCompleted: "onboarding_step_completed"
        case .seedIdeaAdded: "seed_idea_added"
        case .sparkHourSet: "spark_hour_set"
        case .pushPermissionPrompted: "push_permission_prompted"
        case .pushPermissionResponded: "push_permission_responded"
        case .guestEntered: "guest_entered"
        case .accountPromptShown: "account_prompt_shown"
        case .signedIn: "signed_in"
        case .aiConsentResponded: "ai_consent_responded"
        case .onboardingCompleted: "onboarding_completed"
        case .captureOpened: "capture_opened"
        case .captureSubmitted: "capture_submitted"
        case .captureFailed: "capture_failed"
        case .ocrCompleted: "ocr_completed"
        case .offlineQueueFlushed: "offline_queue_flushed"
        case .distillFallbackShown: "distill_fallback_shown"
        case .conceptDraftResolved: "concept_draft_resolved"
        case .conceptCategoryChanged: "concept_category_changed"
        case .importPreviewed: "import_previewed"
        case .importSubmitted: "import_submitted"
        case .notificationOpened: "notification_opened"
        case .sparkRevealed: "spark_revealed"
        case .sparkExtraRequested: "spark_extra_requested"
        case .sparkSwiped: "spark_swiped"
        case .sparkEmptyStateShown: "spark_empty_state_shown"
        case .catchUpShown: "catch_up_shown"
        case .catchUpAction: "catch_up_action"
        case .shareCardCreated: "share_card_created"
        case .sparkShared: "spark_shared"
        case .doneCardCreated: "done_card_created"
        case .reviewRequested: "review_requested"
        case .aiContentReported: "ai_content_reported"
        case .craftOpened: "craft_opened"
        case .crowCollectionOpened: "crow_collection_opened"
        case .crowFindSaved: "crow_find_saved"
        case .yearInHooksOpened: "year_in_hooks_opened"
        case .yearInHooksShared: "year_in_hooks_shared"
        case .firstFlockCreditsOpened: "first_flock_credits_opened"
        case .firstFlockMailOpened: "first_flock_mail_opened"
        case .craftPathOpened: "craft_path_opened"
        case .craftLessonOpened: "craft_lesson_opened"
        case .craftExerciseTapped: "craft_exercise_tapped"
        case .sharedHookInviteCreated: "shared_hook_invite_created"
        case .sharedHookLinkOpened: "shared_hook_link_opened"
        case .sharedHookMade: "shared_hook_made"
        case .sharedHookOpened: "shared_hook_opened"
        case .vaultSearched: "vault_searched"
        case .vaultFiltered: "vault_filtered"
        case .bridgeTopicsShown: "bridge_topics_shown"
        case .bridgeTopicTapped: "bridge_topic_tapped"
        case .conceptOpened: "concept_opened"
        case .sparkOriginOpened: "spark_origin_opened"
        case .plannerOpened: "planner_opened"
        case .plannerLensUsed: "planner_lens_used"
        case .principlesPromptShown: "principles_prompt_shown"
        case .principlesSaved: "principles_saved"
        case .principlesDismissed: "principles_dismissed"
        case .weeklySummaryShown: "weekly_summary_shown"
        case .weeklySummaryOpened: "weekly_summary_opened"
        case .weeklySummarySparkOpened: "weekly_summary_spark_opened"
        case .ideaFollowupShown: "idea_followup_shown"
        case .secondaryCardShown: "secondary_card_shown"
        case .secondaryCardAction: "secondary_card_action"
        case .plannerTrialNoticeShown: "planner_trial_notice_shown"
        case .plannerTrialEnded: "planner_trial_ended"
        case .howItWorksClosed: "how_it_works_closed"
        case .projectSaved: "project_saved"
        case .projectAimChanged: "project_aim_changed"
        case .markdownExported: "markdown_exported"
        case .paywallShown: "paywall_shown"
        case .paywallDismissed: "paywall_dismissed"
        case .purchaseStarted: "purchase_started"
        case .purchaseRestored: "purchase_restored"
        case .widgetTapped: "widget_tapped"
        case .settingsChanged: "settings_changed"
        case .errorShown: "error_shown"
        }
    }

    /// Propiedades del evento, con los nombres y valores de `docs/analytics.md`.
    public var properties: [String: AnalyticsValue] {
        switch self {
        case .onboardingStarted, .guestEntered, .sparkOriginOpened, .plannerTrialNoticeShown, .firstFlockCreditsOpened,
             .firstFlockMailOpened:
            [:]
        case let .onboardingStepCompleted(step, index):
            ["step": .string(step), "step_index": .int(index)]
        case let .seedIdeaAdded(index, input):
            ["index": .int(index), "input": .string(input)]
        case let .sparkHourSet(hour, isDefault, context):
            ["hour": .int(hour), "is_default": .bool(isDefault), "context": .string(context)]
        case let .pushPermissionPrompted(context):
            ["context": .string(context)]
        case let .pushPermissionResponded(granted, shown):
            ["granted": .bool(granted), "system_prompt_shown": .bool(shown)]
        case let .accountPromptShown(trigger):
            ["trigger": .string(trigger)]
        case let .signedIn(method):
            ["method": .string(method)]
        case let .aiConsentResponded(granted):
            ["granted": .bool(granted)]
        case let .onboardingCompleted(duration, profiles, seeds):
            ["duration_s": .int(duration), "profiles_count": .int(profiles), "seeds_count": .int(seeds)]
        case let .captureOpened(entry):
            ["entry": .string(entry)]
        case let .captureSubmitted(entry, sourceType, distill, offline, words):
            ["entry": .string(entry), "source_type": .string(sourceType.rawValue), "distill_requested": .bool(distill),
             "offline": .bool(offline), "length_bucket": .string(Self.lengthBucket(words))]
        case let .captureFailed(reason):
            ["reason": .string(reason)]
        case let .ocrCompleted(kind, success, words):
            ["kind": .string(kind), "success": .bool(success), "length_bucket": .string(Self.lengthBucket(words))]
        case let .offlineQueueFlushed(count):
            ["count": .int(count)]
        case let .distillFallbackShown(reason):
            ["reason": .string(reason)]
        case let .conceptDraftResolved(action):
            ["action": .string(action)]
        case let .conceptCategoryChanged(context):
            ["context": .string(context)]
        case let .importPreviewed(source, notes, alreadyImported):
            ["source": .string(source), "notes_bucket": .string(Self.countBucket(notes)), "already_imported": .int(alreadyImported)]
        case let .importSubmitted(source, selected, discarded, categories):
            ["source": .string(source), "selected": .int(selected), "discarded": .int(discarded), "categories_count": .int(categories)]
        case let .notificationOpened(type, minutes):
            ["type": .string(type), "minutes_after_sent": minutes.map(AnalyticsValue.int) ?? .null]
        case let .sparkRevealed(mode, isFirst, entry, reduceMotion):
            ["mode": .string(mode.rawValue), "is_first": .bool(isFirst), "entry": .string(entry), "reduce_motion": .bool(reduceMotion)]
        case let .sparkExtraRequested(mode, source):
            ["mode": .string(mode.rawValue), "source": .string(source)]
        case let .sparkSwiped(mode, direction, input):
            ["mode": .string(mode.rawValue), "direction": .string(direction), "input": .string(input)]
        case let .sparkEmptyStateShown(reason):
            ["reason": .string(reason)]
        case let .catchUpShown(count):
            ["count": .int(count)]
        case let .catchUpAction(action, position):
            ["action": .string(action), "position": .int(position)]
        case let .shareCardCreated(mode, format):
            ["mode": .string(mode.rawValue), "format": .string(format)]
        case let .doneCardCreated(format):
            ["format": .string(format)]
        case let .reviewRequested(trigger):
            ["trigger": .string(trigger)]
        case let .craftOpened(context):
            ["context": .string(context)]
        case let .crowCollectionOpened(entry):
            ["entry": .string(entry)]
        case let .crowFindSaved(position):
            ["position": .int(position)]
        case let .yearInHooksOpened(entry):
            ["entry": .string(entry)]
        case let .yearInHooksShared(format, hooks):
            ["format": .string(format), "hooks": .int(hooks)]
        case let .craftPathOpened(entry, unlocked):
            ["entry": .string(entry), "unlocked": .int(unlocked)]
        case let .craftLessonOpened(lesson, entry):
            ["lesson": .string(lesson), "entry": .string(entry)]
        case let .craftExerciseTapped(lesson, place):
            ["lesson": .string(lesson), "place": .string(place)]
        case let .sharedHookInviteCreated(withName), let .sharedHookMade(withName):
            ["with_name": .bool(withName)]
        case let .sharedHookLinkOpened(state):
            ["state": .string(state)]
        case let .sharedHookOpened(role):
            ["role": .string(role)]
        case let .sparkShared(activityType):
            ["activity_type": activityType.map(AnalyticsValue.string) ?? .null]
        case let .aiContentReported(object, reason):
            ["object": .string(object), "reason": .string(reason.rawValue)]
        case let .vaultSearched(words, results):
            ["query_length_bucket": .string(words <= 2 ? "1-2" : words <= 5 ? "3-5" : "6+"),
             "results_bucket": .string(results == 0 ? "0" : results <= 5 ? "1-5" : "6+")]
        case let .bridgeTopicsShown(screen, count, domainA, domainB):
            ["screen": .string(screen), "topics_count": .int(count), "domain_a": .string(domainA), "domain_b": .string(domainB)]
        case let .bridgeTopicTapped(screen, index, action):
            ["screen": .string(screen), "index": .int(index), "action": .string(action)]
        case let .vaultFiltered(domain):
            ["domain": .string(domain)]
        case let .conceptOpened(entry):
            ["entry": .string(entry)]
        case let .plannerOpened(entry):
            ["entry": .string(entry)]
        case let .plannerLensUsed(lens, mode, method):
            ["lens": .string(lens.rawValue), "mode": .string(mode.rawValue), "method": .string(method.rawValue)]
        case let .principlesPromptShown(plannedIdeas), let .principlesDismissed(plannedIdeas):
            ["planned_ideas": .int(plannedIdeas)]
        case let .principlesSaved(count, source):
            ["count": .int(count), "source": .string(source)]
        case let .weeklySummaryShown(sparks), let .weeklySummaryOpened(sparks):
            ["sparks": .int(sparks)]
        case let .weeklySummarySparkOpened(recommended):
            ["recommended": .bool(recommended)]
        case let .ideaFollowupShown(attempt):
            ["attempt": .int(attempt)]
        case let .secondaryCardShown(kind):
            ["kind": .string(kind)]
        case let .secondaryCardAction(kind, action):
            ["kind": .string(kind), "action": .string(action)]
        case let .plannerTrialEnded(sparkMessages):
            ["messages": .int(sparkMessages)]
        case let .howItWorksClosed(context, cardsSeen, skipped):
            ["context": .string(context), "cards_seen": .int(cardsSeen), "skipped": .bool(skipped)]
        case let .projectSaved(created, hasProblem, aimed):
            ["created": .bool(created), "has_problem": .bool(hasProblem), "aimed": .bool(aimed)]
        case let .projectAimChanged(aimed, context):
            ["aimed": .bool(aimed), "context": .string(context)]
        case let .markdownExported(object):
            ["object": .string(object)]
        case let .paywallShown(trigger, variant):
            ["trigger": .string(trigger), "variant": .string(variant)]
        case let .paywallDismissed(trigger, variant, seconds):
            ["trigger": .string(trigger), "variant": .string(variant), "seconds_visible": .int(seconds)]
        case let .purchaseStarted(product, trigger, variant):
            ["product": .string(product), "trigger": .string(trigger), "variant": .string(variant)]
        case let .purchaseRestored(found):
            ["found": .bool(found)]
        case let .widgetTapped(action, size):
            ["action": .string(action), "size": .string(size)]
        case let .settingsChanged(setting):
            ["setting": .string(setting)]
        case let .errorShown(screen, code):
            ["screen": .string(screen), "code": .string(code)]
        }
    }

    /// `1-10`, `11-50`, `51-200`, `201+` notas.
    static func countBucket(_ count: Int) -> String {
        switch count {
        case ...10: "1-10"
        case 11...50: "11-50"
        case 51...200: "51-200"
        default: "201+"
        }
    }

    /// `<30`, `30-199`, `200-999`, `1000+` palabras.
    static func lengthBucket(_ words: Int) -> String {
        switch words {
        case ..<30: "<30"
        case 30..<200: "30-199"
        case 200..<1000: "200-999"
        default: "1000+"
        }
    }
}

public enum AnalyticsValue: Sendable, Equatable {
    case string(String)
    case int(Int)
    case bool(Bool)
    case null
}

/// Destino de los eventos: PostHog cuando haya clave (paso 44), la consola mientras tanto.
public protocol AnalyticsSink: Sendable {
    func track(_ name: String, properties: [String: AnalyticsValue])
    func screen(_ name: String)
    func identify(userID: String, properties: [String: AnalyticsValue])
    func reset()
}

/// Escribe los eventos en el log del sistema (categoría `analytics`), sin contenido del usuario.
public struct ConsoleAnalyticsSink: AnalyticsSink {
    private let logger = Logger(subsystem: "com.matiasrodriguezc.lumbre", category: "analytics")

    public init() {}

    public func track(_ name: String, properties: [String: AnalyticsValue]) {
        logger.debug("event \(name, privacy: .public) \(String(describing: properties), privacy: .public)")
    }

    public func screen(_ name: String) {
        logger.debug("screen \(name, privacy: .public)")
    }

    public func identify(userID: String, properties: [String: AnalyticsValue]) {
        logger.debug("identify \(userID, privacy: .private)")
    }

    public func reset() {
        logger.debug("reset")
    }
}

/// Punto único para mandar eventos. La app lo configura al arrancar.
public enum Analytics {
    private static let lock = OSAllocatedUnfairLock<any AnalyticsSink>(initialState: ConsoleAnalyticsSink())

    public static func configure(_ sink: any AnalyticsSink) {
        lock.withLock { $0 = sink }
    }

    public static func track(_ event: AnalyticsEvent) {
        let sink = lock.withLock { $0 }
        sink.track(event.name, properties: event.properties)
        ProFirstWeek.note(event)
    }

    /// Nombres de pantalla de `docs/analytics.md` §6.
    public static func screen(_ name: String) {
        let sink = lock.withLock { $0 }
        sink.screen(name)
        ProFirstWeek.note(screen: name)
    }

    public static func identify(userID: UUID, profile: Profile) {
        let sink = lock.withLock { $0 }
        sink.identify(userID: userID.uuidString.lowercased(), properties: [
            "plan": .string(profile.plan == .guest ? "free" : profile.plan.rawValue),
            "is_guest": .bool(profile.isGuest),
            "spark_hour": .string(String(format: "%02d:%02d", profile.sparkTime.hour, profile.sparkTime.minute)),
            "timezone": .string(profile.timezone),
        ])
    }

    public static func reset() {
        let sink = lock.withLock { $0 }
        sink.reset()
    }
}

/// Feature flags (plan.md §11: todo lo nuevo detrás de un flag de PostHog).
/// Mientras no haya PostHog, valen los defaults de acá; en Debug se pueden pisar con `-flag.<nombre> YES|NO`.
public enum FeatureFlag: String, Sendable, CaseIterable {
    /// Lentes del planificador: modelo de negocio, trama y post (planner_lens.v1).
    case plannerLenses = "planner_lenses"
    /// La chispa guardada se vuelve neurona (paso 88): `save_spark` con `p_as_neuron`, "Nació de un gancho" en la Red
    /// y el camino a la chispa original. El servidor también lo apaga con `app_config.spark_neuron_enabled`.
    case sparkNeuron = "spark_neuron"
    /// Swipe en el modal del reveal (design/reveal §12): a la derecha guarda, a la izquierda "No me sirve",
    /// con acciones de VoiceOver equivalentes.
    case revealSwipe = "reveal_swipe"
    /// Importar notas (paso 89): Markdown y carpetas de Obsidian desde Archivos, y Apple Notes con un atajo.
    case importNotes = "import_notes"
    /// Temas puente (paso 92, solo Pro): 2 o 3 temas para leer que unen dos dominios fuertes y poco cruzados de la Red.
    /// En la Red, y en Hoy cuando quedan pocos pares buenos.
    case bridgeTopics = "bridge_topics"
    /// Volver sin culpa (paso 96): en Hoy, el repaso rápido de las diarias sin abrir (hasta 3) para guardarlas o dejarlas pasar.
    case returnNoGuilt = "return_no_guilt"
    /// "No me sirve" más fino (paso 97): el motivo "Está demasiado lejos", que acerca la banda de distancia.
    case tooFarReason = "too_far_reason"
    /// Planificador v3 (paso 100): núcleo de la idea, versiones opuestas, "Tu opinión" antes del Crítico, un Crítico
    /// que pregunta y las lentes "Probarla en 3 lugares" y "Presentarla". Apagado, queda el método de los tres cuartos
    /// de Walt Disney (planner.v2), que ya no tiene flag propio (`planner_disney`).
    case plannerV3 = "planner_v3"
    /// Principios propios (paso 101): se piden después de 3 ideas con plan, se editan en el perfil y van al planificador.
    case ownPrinciples = "own_principles"
    /// Resumen semanal con elección y seguimiento (paso 102): tarjeta del domingo en Hoy y "¿hiciste algo con esto?".
    case weeklySummary = "weekly_summary"
    /// Prueba del planificador en free (paso 103): un hilo de unos 10 mensajes, una sola vez; el segundo lleva a Pro.
    case freePlannerTrial = "free_planner_trial"
    /// Segunda chance (paso 104): si el primer gancho no sirve, Hoy ofrece hasta 2 más sin gastar cupo.
    case onboardingRetry = "onboarding_retry"
    /// El ícono de la app pasa solo al cuervo con el ala abierta (AppIcon-Pro) al ser Pro, y vuelve al de siempre si el plan se termina.
    case proAppIcon = "pro_app_icon"
    /// Para quien es Pro, el cuervo del splash se posa con el ala abierta (el logo Pro) en vez de plegarla.
    case proSplash = "pro_splash"
    /// Colección se puede filtrar por cuándo se guardó cada hallazgo: hoy, esta semana, este mes o este año.
    case vaultDateFilter = "vault_date_filter"
    /// La bienvenida sin la tarjeta de ejemplo: plumas de cuervo cayendo, el título y los botones.
    case welcomeFeathers = "welcome_feathers"
    /// Paso 99: un proyecto es un problema; el que está en la mira orienta el gancho de cada mañana.
    case projectAim = "project_aim"
    /// Paso 99: "Estoy trabado" adentro del proyecto.
    case stuckButton = "stuck_button"
    /// Onboarding corto (auditoría G1): "Cómo funciona" en una sola tarjeta y semillas de un toque desde una biblioteca
    /// de ejemplos (o pegar e importar). Las cuatro tarjetas siguen en Perfil.
    case shortOnboarding = "short_onboarding"
    /// Paso opcional del onboarding "¿Tenés algo entre manos?" (auditoría G2): crea un proyecto y lo pone en la mira.
    case onboardingProject = "onboarding_project"
    /// El permiso de avisos se pide después del primer reveal, con la hora (auditoría G3), y no en el onboarding.
    case pushAfterReveal = "push_after_reveal"
    /// La tarjeta para compartir con el gancho tallado y el cuervo, "¿Qué harías vos con esto?" y el link de la tienda
    /// en el texto (auditoría G7).
    case shareCardCrow = "share_card_crow"
    /// Pedido de reseña de la App Store después del tercer gancho guardado o de "¡Picó!" (auditoría G8).
    case reviewPrompt = "review_prompt"
    /// Después de "¡Picó!", una tarjeta para contarle a alguien lo que hiciste (auditoría G9).
    case doneShare = "done_share"
    /// El paywall cambia el titular y el primer beneficio según el trigger, y ordena los beneficios por resultado
    /// (auditoría G10 y G11).
    case paywallByTrigger = "paywall_by_trigger"
    /// Aviso local a la hora del gancho mientras no haya push de APNs (paso 32). Se apaga cuando el backend mande la
    /// push diaria, para no avisar dos veces. Son avisos sueltos para 5 días: callan solos como `push_quiet_after`.
    case localSparkReminder = "local_spark_reminder"
    /// Auditoría P5: el principio del hallazgo se corrige en el detalle y recalcula el embedding (`POST /concept`).
    case editablePrinciple = "editable_principle"
    /// Auditoría P4: Hoy muestra una sola tarjeta secundaria por visita debajo del gancho (repaso, pregunta, Tu semana,
    /// temas puente, widget o tu gusto), con botones secundarios.
    case oneSecondaryCard = "one_secondary_card"
    /// Auditoría G6: después del tercer gancho guardado, una tarjeta invita a sumar el widget. Una sola vez.
    case widgetInvite = "widget_invite"
    /// Auditoría P7 y P9: "Tu semana" pregunta primero con cuál seguirías vos y después muestra la comparación;
    /// "Sigo con este" pone el proyecto en la mira o abre el planificador. A las 3 elecciones pide los principios.
    case weeklyChoiceFirst = "weekly_choice_first"
    /// Auditoría P8: después de "Sí, hice algo", "¿Qué pasó?"; después de "La dejo", "¿Por qué?". Se guardan y se
    /// ofrecen al escribir los principios.
    case followupNotes = "followup_notes"
    /// Auditoría P11: una vez por mes, la palabra que más se repite en lo que te gustó al guardar (`taste_echo`).
    case tasteEcho = "taste_echo"
    /// Auditoría E3 y E5: Perfil con la suscripción solo en la raíz, "Crear cuenta" a la vista para el invitado y
    /// "Cuenta y privacidad" en una sola pantalla, sin la subpantalla "Privacidad y datos".
    case simplerProfile = "simpler_profile"
    /// Auditoría E17: el planificador vacío muestra solo el Soñador y el botón; las lentes aparecen después de la
    /// primera respuesta, en un solo chip "Mirala con una lente".
    case quietPlannerIntro = "quiet_planner_intro"
    /// Auditoría E18: en free, con el proyecto ya creado, una línea avisa que el plan gratis tiene uno antes de que
    /// "+ Nuevo proyecto" abra el paywall.
    case freeProjectHint = "free_project_hint"
    /// "Cómo se talló": en el detalle del gancho (y en un pliegue del reveal), las dos ramitas, lo que tomó de cada
    /// hallazgo, qué tan lejos estaban y una línea del cuervo: la idea sale de lo que guardaste vos.
    case craftStory = "craft_story"
    /// Lo que juntó el cuervo: seis hallazgos curados por mes (arte, ciencia, cultura) en una hoja, desde una tarjeta de
    /// Hoy (una vez por mes) y una fila de Colección. Guardar uno lo suma a la Colección con su título.
    case crowCollection = "crow_collection"
    /// Tu año en ganchos: la pieza con los mejores ganchos del año, desde Perfil y, en temporada, en Hoy.
    case yearInHooks = "year_in_hooks"
    /// El oficio, por niveles: diez lecciones cortas que se abren haciendo, en Perfil, y una tarjeta de Hoy cuando se abre
    /// una nueva (una vez por lección).
    case craftLevels = "craft_levels"
    /// Hacé gancho con alguien: desde un hallazgo se pasa un link; quien lo abre elige uno de los suyos y sale un gancho
    /// entre los dos. Solo viajan los títulos y principios. Los ganchos quedan en Proyectos › Con alguien.
    case sharedHook = "shared_hook"
    /// Paywall sin urgencias (`docs/diseno-app.md` F1): sin "Ahorrás X %" ni nada que empuje. Apagado vuelve el badge.
    case calmPaywall = "calm_paywall"
    /// Pro cierra el ciclo (`docs/diseno-app.md` K5): la primera semana de Pro, Hoy vuelve sobre el motivo que la vendió
    /// (días 2-3 y 6-7) y entre medio muestra otro uso de Pro que la persona todavía no probó.
    case proCloseLoop = "pro_close_loop"
    /// Primera bandada (E3): créditos con los nombres de quienes llegaron antes del lanzamiento, la línea de la bandada
    /// en Perfil, "Escribile a Matías" y el acceso temprano (`EarlyAccess`).
    case firstFlock = "first_flock"
    /// El tiempo como ingrediente (U3): cuánto maduró cada hallazgo en la Colección y, en "Cómo se talló", cuánto esperó
    /// la ramita vieja. Primero para la Primera bandada (`EarlyAccess.flockFirst`).
    case timeIngredient = "time_ingredient"
    /// Curadores invitados (U5): "Elegido por …" con la línea del curador en Lo que juntó el cuervo, cuando el mes tiene.
    case guestCurators = "guest_curators"

    public var defaultValue: Bool { true }

    public var isEnabled: Bool {
        // `-flag.<nombre> NO` llega como el texto "NO": `bool(forKey:)` lo entiende, `as? Bool` no.
        if UserDefaults.standard.object(forKey: "flag.\(rawValue)") != nil {
            return UserDefaults.standard.bool(forKey: "flag.\(rawValue)")
        }
        // Primera bandada: los flags "bandada primero" están prendidos para sus miembros aunque PostHog los apague.
        if EarlyAccess.opensEarly(self) { return true }
        return FeatureFlags.remote(self) ?? FeatureFlags.shared(self) ?? defaultValue
    }
}

public enum FeatureFlags {
    private static let lock = OSAllocatedUnfairLock<[String: Bool]>(initialState: [:])

    /// Valores que llegan de PostHog (paso 44). Quedan también en el App Group para las extensiones.
    public static func update(_ values: [String: Bool]) {
        lock.withLock { $0 = values }
        LumbreShared.flags = values
    }

    static func remote(_ flag: FeatureFlag) -> Bool? {
        lock.withLock { $0[flag.rawValue] }
    }

    /// Lo último que la app recibió de PostHog, leído desde el App Group (widget, Share Extension).
    static func shared(_ flag: FeatureFlag) -> Bool? {
        LumbreShared.flags[flag.rawValue]
    }
}
