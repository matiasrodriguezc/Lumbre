import LumbreCore
import LumbreDesign
import SwiftUI

/// Paso 1: la propuesta en una línea, "Empezar" y "Ya tengo cuenta". Antes de seguir pide el consentimiento para IA.
struct WelcomeStepView: View {
    @Environment(OnboardingModel.self) private var model
    @Environment(AppModel.self) private var appModel
    @Environment(\.api) private var api
    @AppStorage("aiConsent") private var aiConsent: Bool?
    @State private var isShowingAccount = false
    @State private var isAskingConsent = false
    /// Entró a una cuenta ya configurada y falta el consentimiento para IA en este teléfono.
    @State private var signedInProfile: Profile?
    /// Los botones aparecen recién cuando terminó la conexión (enseguida con Reducir movimiento o VoiceOver).
    @State private var showsButtons = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOverEnabled

    private var feathers: Bool { FeatureFlag.welcomeFeathers.isEnabled }

    var body: some View {
        GeometryReader { proxy in
        ScrollView {
            VStack(alignment: .leading, spacing: feathers ? Space.s5 : Space.s8) {
                Wordmark(style: .title2, showsSpark: false)
                    .padding(.top, Space.s4)

                if feathers {
                    // Sin la tarjeta de ejemplo ni el fondo de ramitas: las plumas caen por todo el alto que queda entre
                    // la marca y la propuesta, y la propuesta queda pegada a los botones.
                    FallingFeathers()
                        .frame(maxWidth: .infinity, minHeight: 200, maxHeight: .infinity)
                        .padding(.horizontal, -Space.s4)
                        .task {
                            guard !(reduceMotion || voiceOverEnabled) else { return }
                            try? await Task.sleep(for: .seconds(0.9))
                            withAnimation(.easeOut(duration: 0.35)) { showsButtons = true }
                        }
                } else {
                    // La demo y la propuesta van centradas en lo que queda (en pantallas altas sobraba abajo).
                    Spacer(minLength: 0)
                    CollisionIllustration {
                        withAnimation(.easeOut(duration: 0.35)) { showsButtons = true }
                    }
                }

                VStack(alignment: .leading, spacing: Space.s3) {
                    Text("Donde tus ideas hacen gancho")
                        .lumbreDisplay(.title1)
                        .foregroundStyle(Palette.ink)
                        .accessibilityAddTraits(.isHeader)
                        .fixedSize(horizontal: false, vertical: true)
                    Text("Guardá lo que te inspira. Cada mañana, dos de tus hallazgos de mundos distintos hacen gancho.")
                        .font(.title3)
                        .foregroundStyle(Palette.ink)
                        .fixedSize(horizontal: false, vertical: true)
                }

                if !feathers { Spacer(minLength: 0) }
            }
            // El alto mínimo descuenta el margen de abajo: si no, sobraba ese margen y la pantalla scrolleaba.
            .frame(maxWidth: .infinity, minHeight: max(proxy.size.height - (feathers ? Space.s2 : Space.s6), 0), alignment: .leading)
            .padding(.horizontal, Space.s4)
            .padding(.bottom, feathers ? Space.s2 : Space.s6)
        }
        }
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: Space.s2) {
                Button("Empezar") {
                    Analytics.track(.guestEntered)
                    continueAfterConsent()
                }
                .buttonStyle(.lumbre(.primary, fullWidth: true))

                Button("Ya tengo cuenta") { isShowingAccount = true }
                    .buttonStyle(.lumbre(.secondary, fullWidth: true))
            }
            .padding(.horizontal, Space.s4)
            .padding(.top, Space.s3)
            .padding(.bottom, Space.s2)
            .background(Palette.bg)
            .opacity(showsButtons ? 1 : 0)
            .offset(y: showsButtons || reduceMotion ? 0 : 16)
            .allowsHitTesting(showsButtons)
            .accessibilityHidden(!showsButtons)
        }
        .background {
            if feathers { Palette.bg.ignoresSafeArea() }
        }
        .modifier(WelcomeBackground(plain: feathers))
        .toolbar(.hidden, for: .navigationBar)
        .onAppear {
            if reduceMotion || voiceOverEnabled { showsButtons = true }
            Analytics.screen(OnboardingStep.welcome.screenName)
            model.trackStartIfNeeded()
        }
        .sheet(isPresented: $isShowingAccount) {
            AccountSheet(purpose: .signIn, continueAsGuestTitle: "Seguir como invitado", onContinueAsGuest: continueAsGuest) { profile, purpose in
                afterSheetCloses { signedIn(profile, purpose: purpose) }
            }
        }
        .sheet(isPresented: $isAskingConsent) {
            AIConsentSheet { granted in
                AIConsent.record(granted, api: api)
                isAskingConsent = false
                if let profile = signedInProfile {
                    signedInProfile = nil
                    appModel.accountChanged(to: profile, purpose: .signIn)
                } else {
                    model.complete(.welcome)
                }
            }
        }
    }

    private func continueAsGuest() {
        Analytics.track(.guestEntered)
        afterSheetCloses { continueAfterConsent() }
    }

    /// Deja que se cierre la sheet antes de abrir otra.
    private func afterSheetCloses(_ action: @escaping @MainActor () -> Void) {
        Task {
            try? await Task.sleep(for: .milliseconds(450))
            action()
        }
    }

    /// Entró a su cuenta: si ya estaba configurada va directo a Hoy (antes, el consentimiento si en este teléfono
    /// todavía no lo dio); si es nueva, sigue el onboarding.
    private func signedIn(_ profile: Profile, purpose: EmailCodePurpose) {
        if profile.isOnboarded {
            if aiConsent == nil {
                signedInProfile = profile
                isAskingConsent = true
            } else {
                appModel.accountChanged(to: profile, purpose: purpose)
            }
        } else {
            appModel.setProfile(profile)
            continueAfterConsent()
        }
    }

    private func continueAfterConsent() {
        if aiConsent == nil {
            isAskingConsent = true
        } else {
            model.complete(.welcome)
        }
    }
}

/// La bienvenida sin plumas (flag `welcome_feathers` apagado): lo que hace Lumbre, contado una vez con el mismo armado
/// de "Hacé gancho". El cuervo trae una ramita de cada mundo, talla el gancho y aparece la idea. Con Reducir
/// movimiento, ya tallado desde el principio.
private struct CollisionIllustration: View {
    /// Cuando terminó (aparece la idea): ahí entran los botones.
    var onFinished: () -> Void = {}

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var start = Date.now

    /// Trae una ramita de cada lado, talla el gancho (hasta 3,0 s) y aparece la idea (2,6 – 3,2).
    private static let end = 3.2
    private static let shift = -0.2

    var body: some View {
        TimelineView(.animation(paused: reduceMotion)) { context in
            let elapsed = context.date.timeIntervalSince(start) - Self.shift
            demo(t: reduceMotion ? 4 : elapsed)
        }
        .task {
            guard !reduceMotion else { return onFinished() }
            try? await Task.sleep(for: .seconds(Self.end + Self.shift))
            onFinished()
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Ejemplo: onda verde de semáforos por code review"))
    }

    private func demo(t: Double) -> some View {
        let idea = ease(progress(t, 2.6, 3.1))
        return VStack(alignment: .leading, spacing: Space.s4) {
            SparkPairHeader(
                a: SparkSide(category: String(localized: "Urbanismo"), categorySymbol: "building.2",
                             title: String(localized: "Onda verde de semáforos")),
                b: SparkSide(category: String(localized: "Software"), categorySymbol: "chevron.left.forwardslash.chevron.right",
                             title: String(localized: "Code review"))
            )
            // El mismo armado que "Hacé gancho": el cuervo trae una ramita de cada mundo y talla el gancho.
            CrowCarving(t: reduceMotion || t >= CrowCarving.settled ? nil : max(t, 0), stays: true)
                .padding(.top, Space.s8)
                .frame(maxWidth: 340)
                .frame(maxWidth: .infinity)
            VStack(alignment: .leading, spacing: Space.s2) {
                Text("Semáforos × code review")
                    .lumbreDisplay(.title2)
                    .foregroundStyle(Palette.ink)
                    .fixedSize(horizontal: false, vertical: true)
                Text("Si un PR se aprueba rápido, los siguientes del mismo autor entran en una “onda verde”.")
                    .font(.callout)
                    .foregroundStyle(Palette.inkMuted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .opacity(idea)
            .offset(y: reduceMotion ? 0 : 8 * (1 - idea))
        }
        .padding(Space.s5)
        .background(Palette.surface, in: RoundedRectangle(cornerRadius: Radius.lg, style: .continuous))
    }

    private func progress(_ t: Double, _ a: Double, _ b: Double) -> Double { min(max((t - a) / (b - a), 0), 1) }
    private func ease(_ u: Double) -> Double { u < 0.5 ? 4 * u * u * u : 1 - pow(-2 * u + 2, 3) / 2 }

}

/// Consentimiento explícito antes de mandar datos a una IA de terceros (plan.md §10, App Store 5.1.2).
struct AIConsentSheet: View {
    let onResponse: (Bool) -> Void
    @Environment(\.openURL) private var openURL

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Space.s4) {
                    // Auditoría E7: el cuervo que mira, en vez del candado del sistema. Es el único rosa de la hoja.
                    Crow(.tilt)
                        .frame(width: 64)
                    Text("Tus ideas y la IA")
                        .lumbreDisplay(.title1)
                        .foregroundStyle(Palette.ink)
                        .accessibilityAddTraits(.isHeader)
                    Text("Para conceptualizar lo que guardás y hacer los ganchos, Lumbre manda el texto de tus ideas a Claude, una IA de Anthropic.")
                        .font(.body)
                        .foregroundStyle(Palette.ink)
                        .fixedSize(horizontal: false, vertical: true)
                    VStack(alignment: .leading, spacing: Space.s3) {
                        point("Solo se manda lo necesario para cada gancho: tus ideas y tu perfil creativo.", icon: .twig)
                        // Auditoría E4: la ruta que existe.
                        point("Podés cambiar esto cuando quieras en Perfil › Cuenta y privacidad.", icon: .feather)
                        point("Si no aceptás, podés guardar ideas igual, pero los ganchos y la conceptualización necesitan este permiso.", icon: .hook)
                    }
                    Button("Leer la política de privacidad") { openURL(LegalLinks.privacy) }
                        .font(.callout.weight(.medium))
                        .foregroundStyle(Palette.infoText)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(Space.s4)
            }
            .safeAreaInset(edge: .bottom) {
                VStack(spacing: Space.s2) {
                    Button("Acepto") { onResponse(true) }
                        .buttonStyle(.lumbre(.primary, fullWidth: true))
                    Button("No acepto") { onResponse(false) }
                        .buttonStyle(.lumbre(.secondary, fullWidth: true))
                }
                .padding(.horizontal, Space.s4)
                .padding(.top, Space.s3)
                .padding(.bottom, Space.s2)
                .background(Palette.surface)
            }
            .background(Palette.surface)
        }
        .presentationDetents([.large])
        .presentationCornerRadius(Radius.lg)
        .interactiveDismissDisabled()
    }

    private func point(_ text: LocalizedStringKey, icon: BrandIcon.Kind) -> some View {
        Label {
            Text(text)
                .font(.callout)
                .foregroundStyle(Palette.inkMuted)
                .fixedSize(horizontal: false, vertical: true)
        } icon: {
            BrandIcon(icon)
                .foregroundStyle(Palette.inkMuted)
        }
    }
}

#if DEBUG
#Preview("Bienvenida") {
    NavigationStack {
        WelcomeStepView()
    }
    .environment(OnboardingModel(profile: nil))
    .environment(AppModel())
    .preferredColorScheme(.light)
}

#Preview("Consentimiento") {
    AIConsentSheet { _ in }
        .preferredColorScheme(.light)
}
#endif

/// Con las plumas, fondo liso: ellas se llevan todo el protagonismo. Si no, el fondo de ramitas de siempre.
private struct WelcomeBackground: ViewModifier {
    let plain: Bool
    func body(content: Content) -> some View {
        if plain { content } else { content.neuralBackground() }
    }
}
