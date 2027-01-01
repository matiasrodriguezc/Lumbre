import LumbreCore
import LumbreDesign
import StoreKit
import SwiftUI
import UserNotifications

/// Perfil y ajustes: cuenta, suscripción, perfil creativo, hora de la chispa, cupos, apariencia y privacidad.
struct ProfileView: View {
    @Environment(AppModel.self) private var appModel
    @Environment(\.api) private var api
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage("theme") private var theme: ThemePreference = .light

    @State private var sparkTime = Date.now
    @State private var sparkTimeSave: Task<Void, Never>?
    @State private var pushStatus: UNAuthorizationStatus?
    @State private var isShowingAccount = false
    @State private var isShowingHowItWorks = false
    @State private var isShowingYear = false
    @State private var isConfirmingSignOut = false
    @State private var isManagingSubscription = false
    @State private var path: [ProfileDestination] = []
    @State private var isWorking = false
    @State private var errorMessage: String?
    /// Pantallas más simples (paso 95h): arriba el cuervo, Pro en una fila, los ajustes del gancho y lo demás
    /// (cuenta, cupos, apariencia, privacidad y sesión) en la subpantalla "Cuenta y privacidad".

    var body: some View {
        NavigationStack(path: $path) {
            // Agrupada y sin fondo: se ve igual que la lisa, pero los títulos de sección no quedan pegados arriba
            // encimados sobre las filas al scrollear.
            List { quietContent }
                .listStyle(.grouped)
            .scrollContentBackground(.hidden)
            .neuralBackground()
            .navigationTitle("Perfil")
            .navigationDestination(for: ProfileDestination.self) { destination in
                Group {
                    switch destination {
                    case .creativeProfiles: CreativeProfilesEditor()
                    case .principles: PrinciplesEditor(source: "profile")
                    case .privacy: PrivacyView()
                    case .account: accountScreen
                    case .craft: CraftPathView { path.append(.craftLesson($0)) }
                    case .craftLesson(let lesson): CraftLessonView(lesson: lesson, entry: "path")
                    case .flockCredits: FlockCreditsView()
                    }
                }
                .brandBackButton()
            }
            .task { await refreshPushStatus() }
            .onAppear {
                Analytics.screen("profile")
                syncSparkTime()
            }
            .onChange(of: appModel.profile?.sparkTime) { _, _ in syncSparkTime() }
            .onChange(of: scenePhase) { _, phase in
                if phase == .active { Task { await refreshPushStatus() } }
            }
            .onChange(of: theme) { _, _ in Analytics.track(.settingsChanged(setting: "theme")) }
            .sheet(isPresented: $isShowingAccount) {
                CreateAccountSheet()
            }
            .sheet(isPresented: $isShowingHowItWorks) {
                HowItWorksSheet()
            }
            .sheet(isPresented: $isShowingYear) {
                YearInHooksSheet(entry: "profile")
            }
            .manageSubscriptionsSheet(isPresented: $isManagingSubscription)
            .confirmationDialog("¿Cerrar sesión?", isPresented: $isConfirmingSignOut, titleVisibility: .visible) {
                Button("Cerrar sesión", role: .destructive) { Task { await signOut() } }
            } message: {
                if appModel.isGuest {
                    Text("Usás Lumbre como invitado: si cerrás sesión, perdés tus hallazgos, ganchos y proyectos.")
                } else {
                    Text("Tus ideas quedan guardadas en tu cuenta. Vas a poder volver a entrar cuando quieras.")
                }
            }
            .alert("Algo salió mal", isPresented: Binding(get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } })) {
                Button("Entendido", role: .cancel) {}
            } message: {
                Text(errorMessage ?? "")
            }
        }
    }

    /// Una fila que lleva a otra pantalla. Con los botones de la marca (paso 95l), con la flecha fina en vez del
    /// chevron de las listas del sistema.
    @ViewBuilder
    private func profileLink(_ destination: ProfileDestination, @ViewBuilder label: () -> some View) -> some View {
        Button {
            path.append(destination)
        } label: {
            HStack(spacing: Space.s3) {
                label()
                Spacer(minLength: 0)
                QuietChevron()
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .foregroundStyle(Palette.ink)
    }

    // MARK: Pantallas más simples (paso 95h)

    /// Auditoría E3 y E5 (flag `simpler_profile`): la suscripción solo acá, "Crear cuenta" a la vista para el
    /// invitado y la privacidad dentro de "Cuenta y privacidad", sin otra pantalla.
    private var simpler: Bool { FeatureFlag.simplerProfile.isEnabled }

    @ViewBuilder
    private var quietContent: some View {
        if let profile = appModel.profile {
            quietHeader(profile)
            if simpler {
                rootAccountRows(profile)
            } else if !profile.isPro {
                Section {
                    Button {
                        appModel.presentPaywall(trigger: "settings")
                    } label: {
                        QuietLinkLabel("Lumbre Pro", value: Text("Conocer"))
                    }
                    .buttonStyle(.plain)
                }
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
            }
            creativeSection(profile)
            Section {
                profileLink(.account) {
                    Text("Cuenta y privacidad").foregroundStyle(Palette.ink)
                }
                if FeatureFlag.craftLevels.isEnabled {
                    // El oficio: lecciones que se abren haciendo (como el cuervo joven, probando cerca de los suyos).
                    profileLink(.craft) {
                        Text("El oficio").foregroundStyle(Palette.ink)
                    }
                }
                if FeatureFlag.yearInHooks.isEnabled {
                    Button { isShowingYear = true } label: {
                        HStack(spacing: Space.s3) {
                            Text("Tu año en ganchos")
                            Spacer(minLength: 0)
                            Text(verbatim: String(YearInHooks.year(for: .now)))
                                .foregroundStyle(Palette.inkMuted)
                            QuietChevron()
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(Palette.ink)
                }
                Button { isShowingHowItWorks = true } label: {
                    HStack(spacing: Space.s3) {
                        Text("Cómo funciona")
                        Spacer(minLength: 0)
                        QuietChevron()
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .foregroundStyle(Palette.ink)
                if FeatureFlag.firstFlock.isEnabled {
                    profileLink(.flockCredits) {
                        Text("Créditos").foregroundStyle(Palette.ink)
                    }
                    // El canal directo, solo para la bandada y solo si ya hay dirección (hoy PENDIENTE: no se muestra).
                    if appModel.isFoundingMember, let mail = FirstFlock.mailURL(subject: String(localized: "Primera bandada")) {
                        Button {
                            Analytics.track(.firstFlockMailOpened)
                            openURL(mail)
                        } label: {
                            HStack(spacing: Space.s3) {
                                Text("Escribile a Matías")
                                Spacer(minLength: 0)
                                Text("Lo lee él").foregroundStyle(Palette.inkMuted)
                                QuietChevron()
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .foregroundStyle(Palette.ink)
                        .accessibilityHint(Text("Abre un mail nuevo"))
                    }
                }
            } header: {
                quietSectionTitle("Lumbre")
            }
            .listRowBackground(Color.clear)
            #if DEBUG
            DevelopmentSection(onPlanChanged: { await loadCredits() })
            #endif
        }
    }

    /// Debajo del cuervo: crear la cuenta si es invitado, y Pro (conocerlo o administrarlo), una sola vez en todo Perfil.
    private func rootAccountRows(_ profile: Profile) -> some View {
        Section {
            if profile.isGuest {
                Button { isShowingAccount = true } label: {
                    QuietLinkLabel("Crear cuenta", value: Text("Para no perder tus ideas"))
                }
                .buttonStyle(.plain)
                .onAppear { Analytics.track(.accountPromptShown(trigger: "profile")) }
            }
            if profile.isPro {
                Button { isManagingSubscription = true } label: {
                    QuietLinkLabel("Lumbre Pro", value: Text("Administrar"))
                }
                .buttonStyle(.plain)
            } else {
                Button {
                    appModel.presentPaywall(trigger: "settings")
                } label: {
                    QuietLinkLabel("Lumbre Pro", value: Text("Conocer"))
                }
                .buttonStyle(.plain)
            }
        }
        // Cada fila trae su propio borde y su aire: sin el margen de la lista quedan juntas, como las de abajo.
        .listRowInsets(EdgeInsets(top: 0, leading: Space.s4, bottom: 0, trailing: Space.s4))
        .listRowBackground(Color.clear)
        .listRowSeparator(.hidden)
    }

    /// Arriba: el cuervo (con el ala abierta si sos Pro), el plan y el email.
    private func quietHeader(_ profile: Profile) -> some View {
        Section {
            HStack(spacing: Space.s4) {
                Group {
                    if profile.isPro { CrowProMark() } else { Crow() }
                }
                .frame(width: 64)
                VStack(alignment: .leading, spacing: 2) {
                    Text(profile.isPro ? "Lumbre Pro" : "Plan gratis")
                        .lumbreDisplay(.title2)
                        .foregroundStyle(Palette.ink)
                    Text(profile.isGuest ? String(localized: "Invitado") : profile.email ?? "")
                        .font(.footnote)
                        .foregroundStyle(Palette.inkMuted)
                    if FeatureFlag.firstFlock.isEnabled, appModel.isFoundingMember {
                        // Una línea tranquila, sin insignia: la primera bandada se nota, no se exhibe.
                        Text("De la primera bandada")
                            .font(.footnote)
                            .foregroundStyle(Palette.ink)
                    }
                }
            }
            .accessibilityElement(children: .combine)
            .padding(.vertical, Space.s2)
        }
        .listRowBackground(Color.clear)
        .listRowSeparator(.hidden)
    }

    private func quietSectionTitle(_ title: LocalizedStringKey) -> some View {
        Text(title)
            .lumbreSectionTitle()
            .padding(.top, Space.s2)
    }

    /// "Cuenta y privacidad": lo que antes estaba todo junto en Perfil.
    @ViewBuilder
    private var accountScreen: some View {
        List {
            if let profile = appModel.profile, simpler {
                if let email = profile.email, !profile.isGuest {
                    Section {
                        LabeledContent("Email", value: email)
                    } header: {
                        quietSectionTitle("Cuenta")
                    }
                    .listRowBackground(Color.clear)
                }
                creditsSection
                appearanceSection
                flatPrivacySection
                sessionSection(profile)
                versionFooter
            } else if let profile = appModel.profile {
                if profile.isGuest {
                    guestAccountSection
                } else if let email = profile.email {
                    Section {
                        LabeledContent("Email", value: email)
                    } header: {
                        quietSectionTitle("Cuenta")
                    }
                    .listRowBackground(Color.clear)
                }
                subscriptionSection(profile)
                creditsSection
                appearanceSection
                privacySection
                sessionSection(profile)
                versionFooter
            }
        }
        // Con los botones de la marca (paso 95l), "Cuenta y privacidad" deja de ser la lista de Ajustes: sin
        // tarjetas, con filetes finos y los títulos de sección en versalitas, como la raíz de Perfil.
        .listStyle(.grouped)
        .scrollContentBackground(.hidden)
        .neuralBackground()
        .navigationTitle("Cuenta y privacidad")
        .navigationBarTitleDisplayMode(.inline)

    }

    // MARK: Cuenta

    private var guestAccountSection: some View {
        Section {
            VStack(alignment: .leading, spacing: Space.s3) {
                Text("Creá tu cuenta para no perder tus ideas")
                    .lumbreSectionTitle()
                    .foregroundStyle(Palette.ink)
                Text("Hoy usás Lumbre como invitado. Con una cuenta, tus ideas quedan a salvo si cambiás o perdés el teléfono.")
                    .font(.callout)
                    .foregroundStyle(Palette.inkMuted)
                    .fixedSize(horizontal: false, vertical: true)
                Button("Crear cuenta") { isShowingAccount = true }
                    .buttonStyle(.lumbre(.primary))
            }
            .padding(.vertical, Space.s2)
            .onAppear { Analytics.track(.accountPromptShown(trigger: "profile")) }
        }
        .listRowBackground(Color.clear)
    }

    // MARK: Suscripción

    @ViewBuilder
    private func subscriptionSection(_ profile: Profile) -> some View {
        Section {
            LabeledContent("Plan") {
                PlanBadge(plan: profile.plan)
            }
            if profile.isPro {
                // El logo Pro, fijo: el cuervo con el ala abierta (paso 95e).
                HStack(spacing: Space.s3) {
                    CrowProMark().frame(width: 40)
                    Text("Lumbre Pro")
                        .font(.headline)
                        .foregroundStyle(Palette.ink)
                }
                .accessibilityElement(children: .combine)
                Button("Administrar suscripción") { isManagingSubscription = true }
                    .foregroundStyle(Palette.ink)
            } else {
                HStack(alignment: .center, spacing: Space.s3) {
                    // El logo Pro también acá: el cuervo con el ala abierta es lo que te espera (paso 95e).
                    CrowProMark().frame(width: 44)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Lumbre Pro")
                            .font(.headline)
                            .foregroundStyle(Palette.ink)
                        Text("Hasta 10 ganchos por día, conceptualización automática y el planificador")
                            .font(.footnote)
                            .foregroundStyle(Palette.inkMuted)
                    }
                }
                .accessibilityElement(children: .combine)
                Button {
                    appModel.presentPaywall(trigger: "settings")
                } label: {
                    Text("Conocer Lumbre Pro")
                        .foregroundStyle(Palette.proText)
                }
            }
        } header: {
            quietSectionTitle("Suscripción")
        }
        .listRowBackground(Color.clear)
    }

    // MARK: Perfil creativo y hora

    private func creativeSection(_ profile: Profile) -> some View {
        Section {
            profileLink(.creativeProfiles) {
                // Los perfiles y, si lo escribió, su rol.
                LabeledContent("Perfil creativo", value: [
                    profile.creativeProfiles.isEmpty && profile.creativeRole != nil ? nil : profile.creativeProfiles.summary,
                    profile.creativeRole,
                ].compactMap { $0 }.joined(separator: " · "))
            }
            if FeatureFlag.ownPrinciples.isEnabled {
                profileLink(.principles) {
                    LabeledContent("Tus principios",
                                   value: profile.principles.isEmpty ? String(localized: "Sin escribir") : profile.principles.joined(separator: " · "))
                        .lineLimit(1)
                }
            }
            DatePicker("Hora del gancho", selection: $sparkTime, displayedComponents: .hourAndMinute)
                .onChange(of: sparkTime) { _, newValue in scheduleSparkTimeSave(newValue) }
            pushRow
        } header: {
            quietSectionTitle("Tu gancho")
        }
        .listRowBackground(Color.clear)
    }

    @ViewBuilder
    private var pushRow: some View {
        switch pushStatus {
        case .authorized, .provisional, .ephemeral:
            LabeledContent("Avisos", value: String(localized: "Activados"))
        case .denied:
            Button {
                if let url = URL(string: UIApplication.openNotificationSettingsURLString) { openURL(url) }
            } label: {
                LabeledContent("Avisos") {
                    Text("Activalos en Ajustes")
                        .foregroundStyle(Palette.infoText)
                }
            }
            .foregroundStyle(Palette.ink)
        case .notDetermined:
            Button {
                Task { await enablePush() }
            } label: {
                LabeledContent("Avisos") {
                    Text("Activar")
                        .foregroundStyle(Palette.infoText)
                }
            }
            .foregroundStyle(Palette.ink)
        default:
            EmptyView()
        }
    }

    // MARK: Cupos

    /// Los cupos en su propia vista: así la pantalla "Cuenta y privacidad", que se empuja en la navegación, se entera
    /// cuando llegan (antes se quedaba con el cuervo esperando).
    private var creditsSection: some View {
        CreditsSection(reload: appModel.dataVersion, header: { quietSectionTitle("Tus cupos") })
            .listRowBackground(Color.clear)
    }

    // MARK: Apariencia

    private var appearanceSection: some View {
        Section {
            Picker("Tema", selection: $theme) {
                ForEach(ThemePreference.allCases) { option in
                    Text(option.label).tag(option)
                }
            }
            Button {
                if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
            } label: {
                LabeledContent("Idioma", value: currentLanguageName)
            }
            .foregroundStyle(Palette.ink)
        } header: {
            quietSectionTitle("Apariencia")
        } footer: {
            Text("Lumbre usa el idioma del teléfono. Lo cambiás en Ajustes > Lumbre > Idioma.")
        }
        .listRowBackground(Color.clear)
    }

    private var currentLanguageName: String {
        let code = Bundle.main.preferredLocalizations.first ?? "es"
        return Locale.current.localizedString(forLanguageCode: code)?.localizedCapitalized ?? code
    }

    // MARK: Privacidad

    private var privacySection: some View {
        Section {
            profileLink(.privacy) {
                Label("Privacidad y datos", systemImage: "lock.shield")
                    .foregroundStyle(Palette.ink)
            }
            Button { openURL(LegalLinks.privacy) } label: {
                Label("Política de privacidad", systemImage: "doc.text")
            }
            .foregroundStyle(Palette.ink)
            Button { openURL(LegalLinks.terms) } label: {
                Label("Términos y condiciones", systemImage: "doc.plaintext")
            }
            .foregroundStyle(Palette.ink)
        } header: {
            quietSectionTitle("Privacidad")
        }
        // Filas de texto solo: sin el candado y los documentos del sistema.
        .labelStyle(.titleOnly)
        .listRowBackground(Color.clear)
    }

    /// Con `simpler_profile`: el permiso de IA, exportar y los documentos, sin la pantalla "Privacidad y datos".
    private var flatPrivacySection: some View {
        Section {
            AIConsentToggle()
            AIConsentToggle.explanation
                .font(.footnote)
                .foregroundStyle(Palette.inkMuted)
                .listRowSeparator(.hidden, edges: .top)
            ExportDataRow()
            Button { openURL(LegalLinks.privacy) } label: {
                Text("Política de privacidad")
            }
            .foregroundStyle(Palette.ink)
            Button { openURL(LegalLinks.terms) } label: {
                Text("Términos y condiciones")
            }
            .foregroundStyle(Palette.ink)
        } header: {
            quietSectionTitle("Privacidad")
        }
        .listRowBackground(Color.clear)
    }

    // MARK: Sesión

    private func sessionSection(_ profile: Profile) -> some View {
        Section {
            // El invitado no cierra sesión (perdería todo): tiene "Crear cuenta" más arriba.
            if !profile.isGuest {
                Button {
                    isConfirmingSignOut = true
                } label: {
                    HStack {
                        Label("Cerrar sesión", systemImage: "rectangle.portrait.and.arrow.right")
                        Spacer()
                        if isWorking { CrowLoader(width: 24).accessibilityLabel(Text("Cargando")) }
                    }
                }
                .foregroundStyle(Palette.ink)
                .disabled(isWorking)
            }
            if simpler {
                DeleteAccountRow()
            }
        }
        .labelStyle(.titleOnly)
        .listRowBackground(Color.clear)
    }

    @ViewBuilder
    private var versionFooter: some View {
        let info = Bundle.main.infoDictionary
        let version = info?["CFBundleShortVersionString"] as? String ?? "–"
        let build = info?["CFBundleVersion"] as? String ?? "–"
        // En la lista sin tarjetas, el pie de sección del sistema lleva fondo blanco: va como una fila más.
        Text("Lumbre \(version) (\(build))")
            .font(.footnote)
            .foregroundStyle(Palette.inkMuted)
            .frame(maxWidth: .infinity)
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
    }

    // MARK: Acciones

    /// Los cupos los carga `CreditsSection`; cambiar de plan en Desarrollo avisa que los datos cambiaron.
    private func loadCredits() async {
        appModel.dataChanged()
    }

    private func refreshPushStatus() async {
        pushStatus = await PushPermission.status()
    }

    private func enablePush() async {
        Analytics.track(.pushPermissionPrompted(context: "settings"))
        let result = await PushPermission.request()
        Analytics.track(.pushPermissionResponded(granted: result.granted, systemPromptShown: result.systemPromptShown))
        if result.granted {
            Analytics.track(.settingsChanged(setting: "push"))
            if let time = appModel.profile?.sparkTime { await SparkReminder.schedule(at: time) }
        }
        await refreshPushStatus()
    }

    private func syncSparkTime() {
        guard let time = appModel.profile?.sparkTime else { return }
        let date = Calendar.current.date(bySettingHour: time.hour, minute: time.minute, second: 0, of: .now) ?? .now
        if !Calendar.current.isDate(date, equalTo: sparkTime, toGranularity: .minute) {
            sparkTime = date
        }
    }

    /// Guarda la hora en el servidor un momento después de que deja de mover la rueda, y reprograma el aviso.
    private func scheduleSparkTimeSave(_ date: Date) {
        let components = Calendar.current.dateComponents([.hour, .minute], from: date)
        let time = SparkTime(hour: components.hour ?? 8, minute: components.minute ?? 0)
        guard time != appModel.profile?.sparkTime else { return }
        sparkTimeSave?.cancel()
        sparkTimeSave = Task {
            try? await Task.sleep(for: .milliseconds(700))
            guard !Task.isCancelled else { return }
            do {
                let profile = try await api.updateProfile(ProfileUpdate(sparkTime: time, timezone: TimeZone.current.identifier))
                appModel.setProfile(profile)
                await SparkReminder.schedule(at: profile.sparkTime)
                Analytics.track(.sparkHourSet(hour: time.hour, isDefault: time == .default, context: "settings"))
                Analytics.track(.settingsChanged(setting: "spark_hour"))
            } catch {
                errorMessage = ErrorContent(error).message
                syncSparkTime()
            }
        }
    }

    private func signOut() async {
        isWorking = true
        defer { isWorking = false }
        do {
            try await api.signOut()
            SparkReminder.cancel()
            Analytics.reset()
            AIConsent.clear()
            appModel.reset()
        } catch {
            errorMessage = ErrorContent(error).message
        }
    }
}

enum ProfileDestination: Hashable {
    case creativeProfiles
    case principles
    case privacy
    /// Pantallas más simples (paso 95h): cuenta, cupos, apariencia, privacidad y sesión juntos.
    case account
    /// El oficio (flag `craft_levels`): el camino de lecciones y cada lección.
    case craft
    case craftLesson(CraftLesson)
    /// Primera bandada (flag `first_flock`): los créditos.
    case flockCredits
}

/// Plan actual. El violeta significa Pro y nada más.
struct PlanBadge: View {
    let plan: Plan

    var body: some View {
        switch plan {
        case .pro:
            Text("Pro")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Palette.onPro)
                .padding(.horizontal, Space.s2)
                .padding(.vertical, 2)
                .background(Palette.pro, in: Capsule())
        case .free:
            Text("Gratis").foregroundStyle(Palette.inkMuted)
        case .guest:
            Text("Invitado").foregroundStyle(Palette.inkMuted)
        }
    }
}

/// Un cupo: cuánto queda de cuánto, y en qué período.
private struct CreditRow: View {
    let credit: Credit

    var body: some View {
        // Auditoría E9: lo que queda, en tres ramitas que se llenan como las del contador, en vez de la barra del sistema.
        HStack(spacing: Space.s3) {
            Text(title)
                .foregroundStyle(Palette.ink)
            Spacer(minLength: Space.s2)
            Text("\(credit.remaining) de \(credit.max)")
                .monospacedDigit()
                .foregroundStyle(Palette.inkMuted)
            TwigMeter(fraction: Double(credit.remaining) / Double(max(credit.max, 1)))
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(title))
        .accessibilityValue(Text("Te quedan \(credit.remaining) de \(credit.max)"))
    }

    private var title: LocalizedStringKey {
        switch credit.kind {
        case .capture: "Capturas de hoy"
        case .distill: "Conceptualizaciones del mes"
        case .sparkExtra: "Ganchos extra de hoy"
        case .planner: credit.period == "total" ? "Prueba del planificador" : "Planificador este mes"
        case .plannerDeep: "Planes profundos este mes"
        case .projects: "Proyectos"
        case .importNotes: "Notas para importar"
        }
    }
}

extension ThemePreference {
    var label: LocalizedStringKey {
        switch self {
        case .dark: return "Grafito"
        case .light: return "Gris"
        case .system: return "Como el sistema"
        }
    }
}

#if DEBUG
#Preview("Free") {
    ProfileView()
        .environment(AppModel.preview())
        .preferredColorScheme(.light)
        .tint(Palette.ink)
}

#Preview("Invitado") {
    ProfileView()
        .environment(\.api, MockLumbreAPI(onboarded: false))
        .environment(AppModel.preview(api: MockLumbreAPI(onboarded: false)))
        .preferredColorScheme(.light)
        .tint(Palette.ink)
}

extension AppModel {
    /// Para previews: un AppModel con el perfil del mock ya cargado.
    static func preview(api: any LumbreAPI = MockLumbreAPI(latency: .zero)) -> AppModel {
        let model = AppModel()
        Task { await model.loadProfile(api: api) }
        return model
    }
}
#endif

/// "Tus cupos": cuánto te queda de cada cosa. Carga sus propios datos.
private struct CreditsSection<Header: View>: View {
    let reload: Int
    @ViewBuilder let header: () -> Header

    @Environment(\.api) private var api
    @Environment(AppModel.self) private var appModel
    @State private var credits: [Credit] = []
    @State private var creditsError: Error?

    var body: some View {
        Section {
            if let creditsError, credits.isEmpty {
                Button {
                    Task { await load() }
                } label: {
                    Label {
                        Text("No pudimos cargar tus cupos. Tocá para reintentar.")
                    } icon: {
                        BrandIcon(.snapped)
                            .foregroundStyle(Palette.warning)
                    }
                }
                .foregroundStyle(Palette.ink)
                .accessibilityHint(Text(ErrorContent(creditsError).message))
            } else if credits.isEmpty {
                CrowLoader(width: 40)
                    .frame(maxWidth: .infinity)
            } else {
                ForEach(visibleCredits, id: \.kind) { credit in
                    CreditRow(credit: credit)
                }
                if !appModel.isPro && !visibleCredits.contains(where: { $0.kind == .planner }) {
                    LabeledContent("Planificador") {
                        Text("Con Pro")
                            .foregroundStyle(Palette.proText)
                    }
                }
            }
        } header: {
            header()
        }
        .task(id: "\(appModel.profile?.plan.rawValue ?? "-")-\(reload)") { await load() }
    }

    private var visibleCredits: [Credit] {
        var order: [CreditKind] = [.capture, .distill, .sparkExtra, .planner, .plannerDeep]
        if FeatureFlag.importNotes.isEnabled { order.append(.importNotes) }
        return order.compactMap { kind in credits.first { $0.kind == kind } }
            // La prueba del planificador en free (cupo "total") solo se ve con su flag.
            .filter { $0.kind != .planner || $0.period != "total" || FeatureFlag.freePlannerTrial.isEnabled }
    }

    private func load() async {
        do {
            credits = try await api.credits()
            creditsError = nil
        } catch {
            creditsError = error
        }
    }
}
