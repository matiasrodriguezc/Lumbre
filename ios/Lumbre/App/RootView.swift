import LumbreCore
import LumbreDesign
import SwiftUI

/// Arranque de la app: carga el perfil y decide entre el onboarding y las pestañas.
/// También presenta el paywall global y la sheet de Capturar.
struct RootView: View {
    @Environment(AppModel.self) private var appModel
    @Environment(\.api) private var api
    @Environment(\.scenePhase) private var scenePhase
    @State private var hasLoadedOnce = false
    @State private var linkError: String?
    /// El splash queda hasta que el punto termina su recorrido (solo al abrir; con el flag `splash_dot`).
    @State private var splashDone = !FeatureFlag.splashDot.isEnabled

    var body: some View {
        @Bindable var appModel = appModel
        content
            .animation(.default, value: phase)
            .task(id: appModel.sessionVersion) { await load() }
            // El ícono Pro se cambia cuando ya cerró el paywall, para que el cartel de iOS no tape el ala que se abre.
            .onChange(of: ProIconState(isPro: appModel.profile.map(\.isPro), paywallOpen: appModel.paywallTrigger != nil),
                      initial: true) { _, state in
                guard let isPro = state.isPro else { return }
                // El splash sale antes de cargar el perfil: usa el último plan conocido.
                UserDefaults.standard.set(isPro, forKey: ProAppIcon.lastKnownProKey)
                guard !state.paywallOpen else { return }
                ProAppIcon.sync(isPro: isPro)
            }
            .onChange(of: scenePhase) { _, newPhase in
                // Al volver a primer plano el plan o la hora pueden haber cambiado (compra, otro dispositivo).
                guard newPhase == .active, hasLoadedOnce else { return }
                Task { await appModel.loadProfile(api: api) }
            }
            .sheet(isPresented: Binding(
                get: { appModel.paywallTrigger != nil && FeatureFlag.paywall.isEnabled },
                set: { if !$0 { appModel.paywallTrigger = nil } }
            )) {
                PaywallView(trigger: appModel.paywallTrigger ?? "settings")
            }
            .sheet(isPresented: Binding(
                get: { appModel.accountTrigger != nil },
                set: { if !$0 { appModel.accountTrigger = nil } }
            )) {
                CreateAccountSheet()
            }
            .sheet(isPresented: Binding(
                get: { appModel.isAskingAIConsent },
                set: { appModel.isAskingAIConsent = $0 }
            )) {
                AIConsentSheet { granted in
                    AIConsent.record(granted, api: api)
                    appModel.isAskingAIConsent = false
                    appModel.dataChanged()
                }
            }
            .sheet(item: $appModel.importRequest) { request in
                ImportNotesView(request: request)
            }
            .onOpenURL { url in
                guard EmailAccount.isCallback(url) else { return }
                Task { await completeEmailLink(url) }
            }
            .alert("No pudimos entrar con el link", isPresented: Binding(get: { linkError != nil }, set: { if !$0 { linkError = nil } })) {
                Button("Entendido", role: .cancel) {}
            } message: {
                Text(linkError ?? "")
            }
    }

    /// El link del email (`lumbre://auth-callback`) abierto en este teléfono: crea la cuenta o entra.
    private func completeEmailLink(_ url: URL) async {
        guard FeatureFlag.emailAccount.isEnabled else { return }
        do {
            let profile = try await api.completeEmailLink(url)
            appModel.accountTrigger = nil
            appModel.accountChanged(to: profile, purpose: .signIn)
        } catch {
            linkError = (error as? LumbreAPIError)?.errorDescription ?? LumbreAPIError.unexpected.errorDescription
        }
    }

    private enum Phase: Hashable {
        case loading, failed, onboarding, main
    }

    private var phase: Phase {
        if !splashDone { return .loading }
        if appModel.profile == nil {
            return appModel.profileError == nil ? .loading : .failed
        }
        return appModel.needsOnboarding ? .onboarding : .main
    }

    @ViewBuilder
    private var content: some View {
        switch phase {
        case .loading:
            SplashView { splashDone = true }
        case .failed:
            LoadErrorView(error: appModel.profileError ?? LumbreAPIError.unexpected, screen: "launch") {
                Task { await load() }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Palette.bg)
        case .onboarding:
            OnboardingView(profile: appModel.profile)
                .transition(.opacity)
        case .main:
            MainTabsView()
                .transition(.opacity)
        }
    }

    private func load() async {
        await appModel.loadProfile(api: api)
        hasLoadedOnce = true
        // Si la vez anterior no se pudo copiar el consentimiento a la cuenta (sin red), se reintenta.
        Task { await AIConsent.sync(api: api) }
        if let profile = appModel.profile, profile.isOnboarded {
            // El aviso local depende de la hora guardada en el servidor: se reprograma en cada arranque.
            await SparkReminder.schedule(at: profile.sparkTime)
        }
    }
}

/// Splash mientras carga el perfil: el símbolo y el wordmark sobre la red dormida.
/// Con el flag `splash_dot`, arranca con la neurona y su núcleo rosa; el punto baja hasta la línea del nombre y
/// corre a la derecha escribiendo "Lumbre" a su paso, hasta quedar como el punto del wordmark.
private struct SplashView: View {
    var onFinished: () -> Void = {}

    @Environment(\.neuralIdentity) private var neuralIdentity
    @Environment(\.crowWorld) private var crowWorld
    @Environment(\.crowMotion) private var crowMotion
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var start = Date.now
    @State private var textFrame: CGRect = .zero
    @State private var crowFrame: CGRect = .zero
    @ScaledMetric(relativeTo: .largeTitle) private var dotSize: CGFloat = 8

    private static let markWidth: CGFloat = 104
    /// Recorrido: quieto, baja (0,30 → 0,62 s), corre escribiendo (0,62 → 1,25 s) y llega.
    private static let hold = 0.30, dropEnd = 0.62, writeEnd = 1.25, duration = 1.4
    /// Con `crow_motion` (paso 95e): el cuervo llega volando desde la derecha y se posa en una rama de araucaria;
    /// después el punto sale del ojo como antes.
    private static let flightHold = CrowFlight.flightDuration + 0.05
    private static let flightDuration = flightHold + (duration - hold)
    private var flies: Bool { crowWorld && crowMotion }
    /// Pro (flag `pro_splash`): el cuervo se posa con el ala abierta. Sale del último plan conocido, porque el splash
    /// aparece antes de que cargue el perfil.
    private var pro: Bool { FeatureFlag.proSplash.isEnabled && UserDefaults.standard.bool(forKey: ProAppIcon.lastKnownProKey) }
    private var total: Double { flies ? Self.flightDuration : Self.duration }

    /// Solo Debug: `-splashAt 800` congela el splash en ese instante (ms) y no sigue, para revisar cada cuadro.
    private static var frozenAt: Double? {
        #if DEBUG
        UserDefaults.standard.object(forKey: "splashAt").map { _ in UserDefaults.standard.double(forKey: "splashAt") / 1000 }
        #else
        nil
        #endif
    }

    var body: some View {
        if neuralIdentity && FeatureFlag.splashDot.isEnabled {
            TimelineView(.animation(paused: reduceMotion)) { context in
                let t = Self.frozenAt ?? (reduceMotion ? total : context.date.timeIntervalSince(start))
                if flies { flight(t: t) } else { animated(t: t) }
            }
            .task {
                guard Self.frozenAt == nil else { return }
                try? await Task.sleep(for: .seconds(reduceMotion ? 0.3 : total))
                onFinished()
            }
        } else {
            VStack(spacing: Space.s4) {
                if neuralIdentity {
                    LumbreMark().frame(width: Self.markWidth)
                }
                Wordmark()
            }
            .splashBackground(neuralIdentity: neuralIdentity)
            .task { onFinished() }
        }
    }

    private func animated(t: Double) -> some View {
        let drop = ease(progress(t, from: Self.hold, to: Self.dropEnd))
        let write = ease(progress(t, from: Self.dropEnd, to: Self.writeEnd))
        return VStack(spacing: Space.s4) {
            LumbreMark().frame(width: Self.markWidth)
            Text(verbatim: "Lumbre")
                .lumbreDisplay(.sparkHero)
                .foregroundStyle(Palette.ink)
                // El nombre aparece detrás del punto, de izquierda a derecha.
                .mask(alignment: .leading) {
                    Rectangle().frame(width: max(textFrame.width * write, 0))
                }
                // Lugar del punto final (lo dibuja la capa de arriba).
                .padding(.trailing, dotSize + 2)
                .onGeometryChange(for: CGRect.self, of: { $0.frame(in: .named("splash")) }) { textFrame = $0 }
        }
        .overlay {
            GeometryReader { _ in
                dot(drop: drop, write: write)
            }
        }
        .coordinateSpace(.named("splash"))
        .splashBackground(neuralIdentity: true)
    }

    /// El vuelo: el cuervo llega, se posa en la rama y recién ahí el punto sale del ojo hacia el nombre.
    private func flight(t: Double) -> some View {
        let drop = ease(progress(t, from: Self.flightHold, to: Self.flightHold + Self.dropEnd - Self.hold))
        let write = ease(progress(t, from: Self.flightHold + Self.dropEnd - Self.hold,
                                  to: Self.flightHold + Self.writeEnd - Self.hold))
        let eye = CrowFlight.eye(width: Self.markWidth)
        let nucleus = CGPoint(x: crowFrame.minX + eye.center.x, y: crowFrame.minY + eye.center.y)
        return VStack(spacing: Space.s4) {
            VStack(spacing: -16) {
                CrowFlight(t: min(t, CrowFlight.flightDuration), showsEye: drop <= 0, pro: pro)
                    .frame(width: Self.markWidth)
                    .onGeometryChange(for: CGRect.self, of: { $0.frame(in: .named("splash")) }) { crowFrame = $0 }
                AraucariaBranch().frame(width: 230)
            }
            Text(verbatim: "Lumbre")
                .lumbreDisplay(.sparkHero)
                .foregroundStyle(Palette.ink)
                .mask(alignment: .leading) {
                    Rectangle().frame(width: max(textFrame.width * write, 0))
                }
                .padding(.trailing, dotSize + 2)
                .onGeometryChange(for: CGRect.self, of: { $0.frame(in: .named("splash")) }) { textFrame = $0 }
        }
        .overlay {
            GeometryReader { _ in
                dot(drop: drop, write: write, nucleus: nucleus, startRadius: eye.radius)
                    .opacity(drop > 0 && crowFrame != .zero ? 1 : 0)
            }
        }
        .coordinateSpace(.named("splash"))
        .splashBackground(neuralIdentity: true)
    }

    /// El punto: del ojo del cuervo al final del nombre, achicándose al tamaño del punto del wordmark.
    private func dot(drop: Double, write: Double, nucleus fixedNucleus: CGPoint? = nil, startRadius: CGFloat? = nil) -> some View {
        let mark = LumbreMark.eye(width: Self.markWidth)
        let markTop: CGFloat = textFrame.minY - Space.s4 - mark.height
        let markLeft: CGFloat = textFrame.midX - Self.markWidth / 2
        let nucleus = fixedNucleus ?? CGPoint(x: markLeft + mark.center.x, y: markTop + mark.center.y)
        let textWidth: CGFloat = textFrame.width - dotSize - 2
        // La línea de base aproximada del nombre: el punto se apoya ahí, como en el wordmark.
        let lineY: CGFloat = textFrame.maxY - dotSize / 2 - textFrame.height * 0.2
        let landingX: CGFloat = textFrame.minX
        let finalX: CGFloat = textFrame.minX + textWidth + 2 + dotSize / 2
        let x: CGFloat
        let y: CGFloat
        if write > 0 {
            x = landingX + (finalX - landingX) * write
            y = lineY
        } else {
            x = nucleus.x + (landingX - nucleus.x) * drop
            // Al bajar hace un arco corto hacia arriba, como si saltara.
            y = nucleus.y + (lineY - nucleus.y) * drop - 18 * sin(.pi * drop)
        }
        let startSize: CGFloat = (startRadius ?? mark.radius) * 2
        let size: CGFloat = startSize + (dotSize - startSize) * drop
        return Circle()
            .fill(Palette.spark)
            .frame(width: size, height: size)
            .position(x: x, y: y)
            .opacity(textFrame == .zero ? 0 : 1)
            .accessibilityHidden(true)
    }

    private func progress(_ t: Double, from a: Double, to b: Double) -> Double { min(max((t - a) / (b - a), 0), 1) }
    private func ease(_ u: Double) -> Double { u < 0.5 ? 4 * u * u * u : 1 - pow(-2 * u + 2, 3) / 2 }
}

private extension View {
    func splashBackground(neuralIdentity: Bool) -> some View {
        frame(maxWidth: .infinity, maxHeight: .infinity)
            .background {
                if neuralIdentity { NeuralNetworkBackground(.tall).ignoresSafeArea() }
            }
            .background(Palette.bg)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text("Lumbre, cargando"))
    }
}

/// Barra flotante con los cuatro destinos y el botón Capturar separado a la derecha.
/// En iOS 26 el sistema ubica la pestaña con `role: .search` aparte, en su propio círculo de Liquid Glass;
/// acá se usa ese lugar para Capturar y la selección se intercepta para abrir la sheet.
private struct MainTabsView: View {
    @Environment(AppModel.self) private var appModel
    @Environment(\.neuralIdentity) private var neuralIdentity
    @Environment(\.crowWorld) private var crowWorld

    var body: some View {
        tabs
            .environment(\.dataVersion, appModel.dataVersion)
            .overlay(alignment: .bottom) { AppToastView(toast: appModel.toast) }
            .sheet(item: Binding(get: { appModel.captureEntry.map(CaptureEntry.init) }, set: { appModel.captureEntry = $0?.id })) { _ in
                CaptureSheet { appModel.dataChanged() }
            }
    }

    private var selectionBinding: Binding<AppTab> {
        Binding(
            get: { appModel.selectedTab },
            set: { newValue in
                if newValue == .capture {
                    appModel.presentCapture(entry: "fab")
                } else {
                    appModel.selectedTab = newValue
                }
            }
        )
    }

    /// Capturar fuera del bloque de pestañas (paso 95m). La barra del sistema no separa una pestaña mientras está
    /// expandida, así que en ese modo la barra es propia: el bloque de cuatro y el círculo de Capturar.
    private var separatedCapture: Bool {
        crowWorld && FeatureFlag.quietScreens.isEnabled && FeatureFlag.separateCapture.isEnabled
    }

    @ViewBuilder
    private var tabs: some View {
        if separatedCapture {
            BrandTabContainer(selection: selectionBinding) {
                appModel.presentCapture(entry: "fab")
            } content: { tab in
                switch tab {
                case .today: TodayView()
                case .vault: VaultView()
                case .projects: ProjectsView()
                default: ProfileView()
                }
            }
        } else if #available(iOS 18, *) {
            TabView(selection: selectionBinding) {
                Tab(value: .today) { TodayView() } label: { tabLabel(.today) }
                Tab(value: .vault) { VaultView() } label: { tabLabel(.vault) }
                Tab(value: .projects) { ProjectsView() } label: { tabLabel(.projects) }
                Tab(value: .profile) { ProfileView() } label: { tabLabel(.profile) }
                // Capturar se distingue de las otras: la pluma calada en un círculo lleno, para que se note que es la de
                // escribir (paso 95k). El rol `.search` la deja última, donde el sistema pone la acción principal.
                if crowWorld && FeatureFlag.quietScreens.isEnabled {
                    Tab("Capturar", image: "tab-pluma-circulo", value: .capture, role: .search) { Color.clear }
                } else {
                    Tab(value: .capture, role: .search) { Color.clear } label: { tabLabel(.capture) }
                }
            }
            .modifier(MinimizeTabBarOnScroll())
        } else {
            TabView(selection: selectionBinding) {
                TodayView().tabItem { tabLabel(.today) }.tag(AppTab.today)
                VaultView().tabItem { tabLabel(.vault) }.tag(AppTab.vault)
                ProjectsView().tabItem { tabLabel(.projects) }.tag(AppTab.projects)
                ProfileView().tabItem { tabLabel(.profile) }.tag(AppTab.profile)
                Color.clear.tabItem { tabLabel(.capture) }.tag(AppTab.capture)
            }
        }
    }
}

extension MainTabsView {
    /// Pestañas: con el mundo del cuervo, Hoy es la cabeza del cuervo, Colección tres ramitas, Proyectos la herramienta
    /// con gancho y Perfil una persona. Si no, la identidad neuronal o los símbolos del sistema de antes.
    @ViewBuilder
    func tabLabel(_ tab: AppTab) -> some View {
        // Pantallas más simples (paso 95h): Hoy es el gancho, Perfil la cabeza del cuervo y Capturar la pluma,
        // en vez de los símbolos del sistema.
        let quiet = crowWorld && FeatureFlag.quietScreens.isEnabled
        switch tab {
        case .today:
            if quiet {
                Label { Text("Hoy") } icon: { Image("tab-gancho") }
            } else {
                Label { Text("Hoy") } icon: { SectionIcon(.today) }
            }
        case .vault: Label { Text("Colección") } icon: { SectionIcon(.network) }
        case .projects: Label { Text("Proyectos") } icon: { SectionIcon(.circuit) }
        case .profile:
            if quiet {
                Label { Text("Perfil") } icon: { Image("tab-cuervo") }
            } else {
                Label("Perfil", systemImage: neuralIdentity && !crowWorld ? "brain.head.profile" : "person.crop.circle")
            }
        case .capture:
            if quiet {
                Label { Text("Capturar") } icon: { Image("tab-pluma-circulo") }
            } else {
                Label("Capturar", systemImage: "plus")
            }
        }
    }
}

/// La barra de pestañas de la marca (paso 95m): un bloque de vidrio con las cuatro pestañas y, aparte, el círculo de
/// Capturar con la pluma. Mismos íconos que la barra del sistema.
private struct BrandTabBar: View {
    @Binding var selection: AppTab
    let onCapture: () -> Void

    static let height: CGFloat = 62

    private let items: [(tab: AppTab, title: LocalizedStringKey, image: String)] = [
        (.today, "Hoy", "tab-gancho"),
        (.vault, "Colección", "tab-ramitas"),
        (.projects, "Proyectos", "tab-escalonada"),
        (.profile, "Perfil", "tab-cuervo"),
    ]

    var body: some View {
        HStack(spacing: Space.s3) {
            HStack(spacing: 0) {
                ForEach(items, id: \.tab) { item in
                    tabButton(item.tab, title: item.title, image: item.image)
                }
            }
            .padding(Space.s1)
            .frame(height: Self.height)
            .modifier(BrandGlass(shape: Capsule()))

            Button(action: onCapture) {
                Image("tab-pluma")
                    .renderingMode(.template)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 26, height: 26)
                    .foregroundStyle(Palette.ink)
                    .frame(width: Self.height, height: Self.height)
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .modifier(BrandGlass(shape: Circle()))
            .accessibilityLabel(Text("Capturar"))
        }
        .padding(.horizontal, Space.s5)
        .padding(.bottom, Space.s1)
        .sensoryFeedback(.selection, trigger: selection)
    }

    private func tabButton(_ tab: AppTab, title: LocalizedStringKey, image: String) -> some View {
        let isSelected = selection == tab
        return Button { selection = tab } label: {
            VStack(spacing: 2) {
                Image(image)
                    .renderingMode(.template)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 24, height: 24)
                Text(title)
                    .font(.system(size: 10, weight: .semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .foregroundStyle(isSelected ? Palette.ink : Palette.inkMuted)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background {
                if isSelected {
                    Capsule().fill(Palette.ink.opacity(0.08))
                }
            }
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

/// Las cuatro pestañas con la barra de la marca (paso 95m). No usa el `TabView` del sistema: su controlador ignora el
/// lugar que se le reserva abajo y lo último de las listas quedaba debajo del vidrio. Cada pestaña se arma la primera
/// vez que se abre y después queda viva, con su navegación, como en la barra del sistema.
private struct BrandTabContainer<Content: View>: View {
    @Binding var selection: AppTab
    let onCapture: () -> Void
    @ViewBuilder let content: (AppTab) -> Content
    @State private var opened: Set<AppTab> = []
    /// Con el teclado arriba la barra se esconde: si no, sube con el teclado y tapa lo que se escribe (el planificador).
    @State private var isKeyboardUp = false

    private let tabs: [AppTab] = [.today, .vault, .projects, .profile]

    var body: some View {
        ZStack {
            ForEach(tabs, id: \.self) { tab in
                if opened.contains(tab) || tab == selection {
                    let isShown = tab == selection
                    content(tab)
                        .opacity(isShown ? 1 : 0)
                        .allowsHitTesting(isShown)
                        .accessibilityHidden(!isShown)
                }
            }
        }
        // El contenido termina arriba de la barra: el lugar que se reserva con `safeAreaInset` no llega a las listas
        // que están dentro de cada `NavigationStack`, y lo último quedaba debajo del vidrio.
        .padding(.bottom, isKeyboardUp ? 0 : BrandTabBar.height + Space.s1)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Palette.bg.ignoresSafeArea())
        .overlay(alignment: .bottom) {
            if !isKeyboardUp {
                BrandTabBar(selection: $selection, onCapture: onCapture)
                    .ignoresSafeArea(.keyboard)
                    .transition(.opacity)
            }
        }
        .onChange(of: selection, initial: true) { _, tab in opened.insert(tab) }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)) { _ in
            withAnimation(.easeOut(duration: 0.2)) { isKeyboardUp = true }
        }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in
            withAnimation(.easeOut(duration: 0.2)) { isKeyboardUp = false }
        }
    }
}

/// La superficie de la barra y del círculo de Capturar: sin el vidrio del sistema, que dibuja un borde claro alrededor.
/// Un tono apenas más claro que el fondo y la misma sombra suave que los avisos, sin filete.
private struct BrandGlass<S: Shape>: ViewModifier {
    let shape: S

    func body(content: Content) -> some View {
        content
            .background(Palette.surface, in: shape)
            .shadow(color: .black.opacity(0.08), radius: 12, y: 4)
    }
}

private struct MinimizeTabBarOnScroll: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 26, *) {
            content.tabBarMinimizeBehavior(.onScrollDown)
        } else {
            content
        }
    }
}

private struct CaptureEntry: Identifiable {
    let id: String
}

#if DEBUG
#Preview("App") {
    RootView()
        .environment(AppModel())
        .preferredColorScheme(.light)
        .tint(Palette.ink)
}

#Preview("Onboarding desde cero") {
    RootView()
        .environment(\.api, MockLumbreAPI(onboarded: false))
        .environment(AppModel())
        .preferredColorScheme(.light)
        .tint(Palette.ink)
}
#endif

/// El aviso corto de `AppModel.showToast`, arriba de la barra de pestañas: el cuervo pisa la ramita y el texto.
private struct AppToastView: View {
    let toast: AppToast?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.crowWorld) private var crowWorld
    @Environment(\.crowMotion) private var crowMotion

    var body: some View {
        ZStack {
            if let toast {
                HStack(spacing: Space.s3) {
                    art(toast.art)
                    Text(toast.message)
                        .multilineTextAlignment(.leading)
                }
                .font(.callout.weight(.semibold))
                .foregroundStyle(Palette.ink)
                .padding(.horizontal, Space.s5)
                .padding(.vertical, Space.s3)
                // Sin borde: el aviso se apoya solo en el tono y una sombra muy suave.
                .background(Palette.surfaceAlt, in: Capsule())
                .shadow(color: .black.opacity(0.08), radius: 12, y: 4)
                .padding(.horizontal, Space.s6)
                .padding(.bottom, Space.s10 + Space.s10 + Space.s4)
                .id(toast.id)
                .transition(reduceMotion ? .opacity : .move(edge: .bottom).combined(with: .opacity))
                .accessibilityAddTraits(.isStaticText)
            }
        }
        .animation(reduceMotion ? .easeInOut(duration: 0.2) : .snappy, value: toast)
        .allowsHitTesting(false)
    }

    /// Con el movimiento del cuervo, cada aviso lleva su gesto; sin él, el cuervo quieto o el tilde.
    @ViewBuilder
    private func art(_ art: AppToast.Art) -> some View {
        if crowMotion {
            switch art {
            case .twig: CrowKeepsTwig().frame(width: 22, height: 22)
            case .hookKept: CrowKeepsHook().frame(width: 40)
            case .hookStashed: HookStash().frame(width: 84)
            case .twigDrop:
                // Como en la hoja de "No me sirve": la ramita en el suelo y el cuervo que baja la cabeza.
                HStack(alignment: .bottom, spacing: -2) {
                    Twig(isDim: true).frame(width: 18).rotationEffect(.degrees(62)).offset(y: 2)
                    SadCrow().frame(height: 30)
                }
            case .projectTool:
                SteppedToolCut().frame(width: 40).rotationEffect(.degrees(-40)).frame(width: 34, height: 30)
            }
        } else if crowWorld {
            CrowKeepsTwig().frame(width: 22, height: 22)
        } else {
            Image(systemName: "checkmark.circle.fill")
        }
    }
}

private struct ProIconState: Equatable {
    /// nil mientras carga el perfil: así no se vuelve al ícono de siempre antes de saber el plan.
    var isPro: Bool?
    var paywallOpen: Bool
}
