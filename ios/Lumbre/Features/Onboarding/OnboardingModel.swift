import Foundation
import LumbreCore
import Observation

/// Pasos del onboarding, en orden. El `rawValue` es el `step` de `onboarding_step_completed`.
/// Primero se pregunta si quiere el aviso y, solo si dice que sí, a qué hora (decidido el 2026-10-18).
/// `story` es "Cómo funciona" (paso 95g).
enum OnboardingStep: String, CaseIterable, Hashable {
    case welcome, story, profile, seeds
    /// "¿Tenés algo entre manos?" (auditoría G2, flag `onboarding_project`).
    case project
    case push
    case sparkHour = "spark_hour"

    /// Nombre de pantalla de `docs/analytics.md` §6.
    var screenName: String { "onboarding_\(rawValue)" }

    /// Los pasos que tocan con los flags de ahora. Con `push_after_reveal` el aviso y la hora salen del onboarding: se
    /// piden después del primer reveal (auditoría G3).
    static var active: [OnboardingStep] {
        var steps: [OnboardingStep] = [.welcome, .story, .profile, .seeds]
        if FeatureFlag.onboardingProject.isEnabled { steps.append(.project) }
        if !FeatureFlag.pushAfterReveal.isEnabled { steps += [.push, .sparkHour] }
        return steps
    }
}

/// Una idea semilla del onboarding.
struct SeedIdea: Identifiable, Equatable {
    let id = UUID()
    var text = ""
    var category = ""
    /// El usuario tocó la categoría: ya no se reemplaza al cambiar de perfil.
    var categoryEdited = false
    /// Ya se guardó en la bóveda (no se vuelve a mandar si vuelve atrás).
    var isSaved = false

    var trimmedText: String { text.trimmingCharacters(in: .whitespacesAndNewlines) }
    var trimmedCategory: String { category.trimmingCharacters(in: .whitespacesAndNewlines) }
    var isFilled: Bool { !trimmedText.isEmpty }
}

/// Estado del onboarding: lo que elige la persona antes de que se guarde el perfil.
@MainActor
@Observable
final class OnboardingModel {
    static let seedCount = 3

    var path: [OnboardingStep] = []
    /// Los pasos de este onboarding, fijos desde que arranca (aunque cambie un flag en el medio).
    let steps = OnboardingStep.active
    /// Onboarding corto (flag `short_onboarding`): una sola tarjeta de "Cómo funciona" y semillas de un toque.
    let isShort = FeatureFlag.shortOnboarding.isEnabled
    /// Hallazgos elegidos de la biblioteca, en el orden en que se tocaron.
    var pickedSeeds: [LibrarySeed.ID] = []
    /// Los de la biblioteca que ya se guardaron (no se vuelven a mandar si vuelve atrás).
    private(set) var savedPicks: Set<LibrarySeed.ID> = []
    /// El proyecto del paso "¿Tenés algo entre manos?".
    var projectDraft = ProjectDraft()
    /// Ya creado (si vuelve atrás no se crea otro: se edita).
    private(set) var createdProject: Project?
    private(set) var isSavingProject = false
    /// Si no se pudo guardar el perfil al final.
    var finishError: String?
    private var api: (any LumbreAPI)?
    private var appModel: AppModel?
    var profiles: [CreativeProfile] {
        didSet { refreshSuggestedCategories() }
    }
    var seeds: [SeedIdea]
    /// Rol propio (opcional), en sus palabras.
    var role: String
    var trimmedRole: String { role.trimmingCharacters(in: .whitespacesAndNewlines) }
    var sparkTime: Date
    private(set) var isSavingSeeds = false
    private(set) var isFinishing = false
    private let startedAt = Date.now
    private var didTrackStart = false

    init(profile: Profile?) {
        let existing = profile?.creativeProfiles ?? []
        profiles = existing
        role = profile?.creativeRole ?? ""
        seeds = (0..<Self.seedCount).map { _ in SeedIdea() }
        let time = profile?.sparkTime ?? .default
        sparkTime = Calendar.current.date(bySettingHour: time.hour, minute: time.minute, second: 0, of: .now) ?? .now
        refreshSuggestedCategories()
    }

    // MARK: Pasos

    /// Lo que hace falta para terminar el onboarding desde el último paso.
    func attach(api: any LumbreAPI, appModel: AppModel) {
        self.api = api
        self.appModel = appModel
    }

    /// 1 a la cantidad de pasos activos.
    func index(of step: OnboardingStep) -> Int { (steps.firstIndex(of: step) ?? 0) + 1 }

    /// Los pasos con barra de progreso (todos menos la bienvenida y "Cómo funciona").
    var progressSteps: [OnboardingStep] { steps.filter { $0 != .welcome && $0 != .story } }

    func trackStartIfNeeded() {
        guard !didTrackStart else { return }
        didTrackStart = true
        Analytics.track(.onboardingStarted)
    }

    /// Registra el paso terminado y pasa al siguiente. Si era el último, guarda el perfil y termina.
    func complete(_ step: OnboardingStep) {
        guard let position = steps.firstIndex(of: step), position + 1 < steps.count else {
            Task { await finishFromLastStep(step) }
            return
        }
        Analytics.track(.onboardingStepCompleted(step: step.rawValue, index: index(of: step)))
        path.append(steps[position + 1])
    }

    /// Termina desde el último paso activo: guarda el perfil, reprograma el aviso (si ya hay permiso) y cae en Hoy.
    func finishFromLastStep(_ step: OnboardingStep) async {
        guard let api, let appModel, !isFinishing else { return }
        do {
            let profile = try await finish(api: api, lastStep: step)
            await SparkReminder.schedule(at: profile.sparkTime)
            appModel.completeOnboarding(with: profile)
        } catch {
            finishError = error.localizedDescription
        }
    }

    // MARK: Semillas

    /// Categorías sugeridas según los perfiles elegidos, más algunas de otros mundos para que haya choque.
    var suggestedCategories: [String] {
        var result = profiles.flatMap(\.suggestedCategories)
        if result.isEmpty { result = CreativeProfile.curiosity.suggestedCategories }
        for extra in Self.otherWorlds where !result.contains(extra) {
            result.append(extra)
        }
        return result
    }

    static let otherWorlds = [
        String(localized: "Naturaleza"), String(localized: "Urbanismo"), String(localized: "Psicología"), String(localized: "Música"),
    ]

    /// Una categoría distinta por semilla: perfil 1, perfil 2 y algo de otro mundo.
    private var defaultCategories: [String] {
        let fromProfiles = profiles.flatMap(\.suggestedCategories)
        let first = fromProfiles.first ?? CreativeProfile.curiosity.suggestedCategories[0]
        let second = profiles.count > 1 ? profiles[1].suggestedCategories[0] : (fromProfiles.dropFirst().first ?? CreativeProfile.curiosity.suggestedCategories[1])
        return [first, second, Self.otherWorlds[0]]
    }

    private func refreshSuggestedCategories() {
        let defaults = defaultCategories
        for index in seeds.indices where !seeds[index].categoryEdited && !seeds[index].isSaved {
            seeds[index].category = defaults[index % defaults.count]
        }
    }

    func setCategory(_ name: String, forSeedAt index: Int) {
        seeds[index].category = name
        seeds[index].categoryEdited = true
    }

    /// Ejemplo para quien no sabe qué poner, según la categoría sugerida.
    func placeholder(forSeedAt index: Int) -> String {
        Self.examples[seeds[index].trimmedCategory] ?? String(localized: "Algo que leíste, viste o pensaste")
    }

    private static let examples: [String: String] = [
        String(localized: "Software"): String(localized: "Ej.: Los PR chicos se revisan más rápido y con menos errores"),
        String(localized: "Producto"): String(localized: "Ej.: La gente usa lo que ve primero, no lo que es mejor"),
        String(localized: "Escritura"): String(localized: "Ej.: Una buena primera línea deja una pregunta abierta"),
        String(localized: "Narrativa"): String(localized: "Ej.: Un personaje se define por lo que elige perder"),
        String(localized: "Negocios"): String(localized: "Ej.: Cobrar por suscripción cambia quién te elige"),
        String(localized: "Marketing"): String(localized: "Ej.: Limitar la oferta sube el valor percibido"),
        String(localized: "Diseño"): String(localized: "Ej.: Lo que se ve primero es lo que parece importar"),
        String(localized: "Interfaces"): String(localized: "Ej.: Un buen default ahorra mil ajustes"),
        String(localized: "Ciencia"): String(localized: "Ej.: Los sistemas complejos se autoorganizan sin un jefe"),
        String(localized: "Historia"): String(localized: "Ej.: Las rutas comerciales movían ideas, no solo cosas"),
        String(localized: "Naturaleza"): String(localized: "Ej.: Las hormigas encuentran el camino más corto dejando rastros"),
    ]

    var filledSeedCount: Int { seeds.filter(\.isFilled).count + pickedSeeds.count }
    var savedSeedCount: Int { seeds.filter(\.isSaved).count + savedPicks.count }
    /// Lo que falta guardar: semillas escritas y hallazgos elegidos de la biblioteca.
    var pendingSeedCount: Int { seeds.filter { $0.isFilled && !$0.isSaved }.count + pickedSeeds.filter { !savedPicks.contains($0) }.count }

    // MARK: Biblioteca

    /// Hasta seis: alcanza para el primer gancho y no se pasa del cupo de capturas de un invitado.
    static let maxPicks = 6

    var libraryFields: [LibraryField] { SeedLibrary.fields(for: profiles) }

    func isPicked(_ id: LibrarySeed.ID) -> Bool { pickedSeeds.contains(id) }

    var canPickMore: Bool { pickedSeeds.count + seeds.filter(\.isFilled).count < Self.maxPicks }

    /// Elige o suelta un hallazgo de la biblioteca. Uno ya guardado no se suelta.
    func togglePick(_ id: LibrarySeed.ID) {
        if let index = pickedSeeds.firstIndex(of: id) {
            guard !savedPicks.contains(id) else { return }
            pickedSeeds.remove(at: index)
        } else if canPickMore {
            pickedSeeds.append(id)
        }
    }

    /// De cuántos campos distintos son los elegidos (para animar a cruzar mundos).
    var pickedFieldCount: Int {
        Set(pickedSeeds.compactMap { SeedLibrary.seed($0)?.1.id }).count
    }

    /// Guarda en la bóveda las semillas escritas y las elegidas que todavía no se guardaron.
    func saveSeeds(api: any LumbreAPI) async throws {
        isSavingSeeds = true
        defer { isSavingSeeds = false }
        for (offset, id) in pickedSeeds.enumerated() where !savedPicks.contains(id) {
            guard let (seed, field) = SeedLibrary.seed(id) else { continue }
            _ = try await api.capture(CaptureRequest(thesis: seed.thesis, category: field.name, source: .text, sourceTitle: seed.title))
            savedPicks.insert(id)
            Analytics.track(.seedIdeaAdded(index: offset + 1, input: "library"))
        }
        let fallback = defaultCategories
        for index in seeds.indices where seeds[index].isFilled && !seeds[index].isSaved {
            let seed = seeds[index]
            let category = seed.trimmedCategory.isEmpty ? fallback[index % fallback.count] : seed.trimmedCategory
            _ = try await api.capture(CaptureRequest(thesis: seed.trimmedText, category: category, source: .text))
            seeds[index].isSaved = true
            Analytics.track(.seedIdeaAdded(index: index + 1, input: "text"))
        }
    }

    // MARK: Proyecto

    var canSaveProject: Bool {
        !projectDraft.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && !projectDraft.problem.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    /// Crea el proyecto con su problema y lo pone en la mira (si el flag `project_aim` está prendido). Si ya lo creó y
    /// volvió atrás, lo actualiza. Si el plan no deja más proyectos (ya tenía uno), sigue sin crear.
    func saveProject(api: any LumbreAPI) async throws {
        isSavingProject = true
        defer { isSavingProject = false }
        let aim = FeatureFlag.projectAim.isEnabled
        if let createdProject {
            try await api.updateProject(id: createdProject.id, projectDraft)
            return
        }
        do {
            createdProject = try await api.createProject(projectDraft, aim: aim)
            Analytics.track(.projectSaved(created: true, hasProblem: true, aimed: aim))
        } catch LumbreAPIError.tooManyProjects {
            return
        }
    }

    // MARK: Hora

    var selectedSparkTime: SparkTime {
        let components = Calendar.current.dateComponents([.hour, .minute], from: sparkTime)
        return SparkTime(hour: components.hour ?? 8, minute: components.minute ?? 0)
    }

    func trackSparkHour() {
        let time = selectedSparkTime
        Analytics.track(.sparkHourSet(hour: time.hour, isDefault: time == .default, context: "onboarding"))
    }

    // MARK: Fin

    /// Guarda el perfil y marca el onboarding como terminado. `lastStep`: el aviso (si dijo que no) o la hora.
    func finish(api: any LumbreAPI, lastStep: OnboardingStep) async throws -> Profile {
        isFinishing = true
        defer { isFinishing = false }
        let language = Locale.current.language.languageCode?.identifier == "en" ? "en" : "es"
        let profile = try await api.updateProfile(ProfileUpdate(
            creativeProfiles: profiles,
            sparkTime: selectedSparkTime,
            timezone: TimeZone.current.identifier,
            locale: language,
            completeOnboarding: true,
            creativeRole: trimmedRole
        ))
        Analytics.track(.onboardingStepCompleted(step: lastStep.rawValue, index: index(of: lastStep)))
        Analytics.track(.onboardingCompleted(
            durationSeconds: Int(Date.now.timeIntervalSince(startedAt)),
            profilesCount: profiles.count,
            seedsCount: savedSeedCount
        ))
        return profile
    }
}
