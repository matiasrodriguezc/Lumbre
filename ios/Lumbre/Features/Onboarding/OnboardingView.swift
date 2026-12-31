import LumbreCore
import LumbreDesign
import SwiftUI

/// Onboarding: bienvenida, perfil creativo, ideas semilla, hora de la chispa y permiso de push.
/// Termina guardando el perfil y cae en Hoy, donde espera la primera chispa.
struct OnboardingView: View {
    @Environment(AppModel.self) private var appModel
    @Environment(\.api) private var api
    @State private var model: OnboardingModel

    init(profile: Profile?) {
        _model = State(initialValue: OnboardingModel(profile: profile))
    }

    var body: some View {
        NavigationStack(path: $model.path) {
            WelcomeStepView()
                .navigationDestination(for: OnboardingStep.self) { step in
                    switch step {
                    case .welcome: WelcomeStepView()
                    case .story: StoryStepView()
                    case .profile: ProfileStepView()
                    case .seeds:
                        if model.isShort { SeedLibraryStepView() } else { SeedsStepView() }
                    case .project: ProjectStepView()
                    case .sparkHour: SparkHourStepView()
                    case .push: PushStepView()
                    }
                }
        }
        .environment(model)
        .task { model.attach(api: api, appModel: appModel) }
        .alert("No pudimos guardar tu perfil", isPresented: Binding(get: { model.finishError != nil }, set: { if !$0 { model.finishError = nil } })) {
            Button("Reintentar") {
                if let last = model.steps.last { Task { await model.finishFromLastStep(last) } }
            }
            Button("Cancelar", role: .cancel) {}
        } message: {
            Text(model.finishError ?? "")
        }
        #if DEBUG
        .task {
            // `-mockGuest -open seeds`: arranca en ese paso, con los anteriores en la pila.
            if let raw = UserDefaults.standard.string(forKey: "open"), let step = OnboardingStep(rawValue: raw), model.steps.contains(step) {
                model.path = model.steps.filter { $0 != .welcome && model.index(of: $0) <= model.index(of: step) }
            }
            // `-pickSeeds nature-1,history-2`: hallazgos de la biblioteca ya elegidos.
            if let picks = UserDefaults.standard.string(forKey: "pickSeeds") {
                picks.split(separator: ",").forEach { model.togglePick(String($0)) }
            }
        }
        #endif
    }
}

/// Estructura común de los pasos 2 a 5: progreso, título, bajada, contenido y botones abajo.
struct OnboardingScaffold<Content: View, Footer: View>: View {
    let step: OnboardingStep
    let title: LocalizedStringKey
    let subtitle: LocalizedStringKey
    @ViewBuilder var content: () -> Content
    @ViewBuilder var footer: () -> Footer

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s5) {
                OnboardingProgress(step: step)
                VStack(alignment: .leading, spacing: Space.s2) {
                    Text(title)
                        .lumbreDisplay(.title1)
                        .foregroundStyle(Palette.ink)
                        .accessibilityAddTraits(.isHeader)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(subtitle)
                        .font(.body)
                        .foregroundStyle(Palette.inkMuted)
                        .fixedSize(horizontal: false, vertical: true)
                }
                content()
            }
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s6)
        }
        .scrollDismissesKeyboard(.interactively)
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: Space.s2) {
                footer()
            }
            .padding(.horizontal, Space.s4)
            .padding(.top, Space.s3)
            .padding(.bottom, Space.s2)
            .background(Palette.bg)
        }
        .neuralBackground()
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { Analytics.screen(step.screenName) }
    }
}

/// Barra de progreso de los pasos con formulario (desde el perfil).
struct OnboardingProgress: View {
    let step: OnboardingStep
    @Environment(OnboardingModel.self) private var model
    private var steps: [OnboardingStep] { model.progressSteps }

    var body: some View {
        HStack(spacing: Space.s1) {
            ForEach(steps, id: \.self) { item in
                Capsule()
                    .fill(model.index(of: item) <= model.index(of: step) ? Palette.ink : Palette.border)
                    .frame(height: 4)
            }
        }
        .padding(.top, Space.s2)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Paso \((steps.firstIndex(of: step) ?? 0) + 1) de \(steps.count)"))
    }
}

#if DEBUG
#Preview("Onboarding") {
    OnboardingView(profile: nil)
        .environment(AppModel())
        .preferredColorScheme(.light)
        .tint(Palette.ink)
}
#endif
