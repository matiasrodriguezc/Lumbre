import LumbreCore
import LumbreDesign
import SwiftUI

/// Hoy: el contador, la chispa del día con su reveal, las extras y las anteriores.
struct TodayView: View {
    @Environment(\.api) var api
    @Environment(AppModel.self) var appModel
    @Environment(\.dataVersion) private var dataVersion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    /// Sin un "Acepto" no se pide `/today`: generaría la chispa con IA.
    @AppStorage(AIConsent.storageKey) private var aiConsent: Bool?
    @State var path = NavigationPath()
    /// Anteriores va en el camino como un valor más: si fuera un link con vista, al abrir un gancho desde ahí el
    /// camino se rearmaba sin esa pantalla y el gancho no se abría.
    private enum TodayScreen: Hashable { case previous }
    @State var today: TodayState?
    @State var recent: [Spark] = []
    @State private var loadError: Error?
    /// Chispa protagonista: la diaria, o la extra recién pedida.
    @State var heroID: Spark.ID?
    /// De dónde se llegó a cada chispa por encender (push o widget), para `spark_revealed.entry`.
    @State private var revealEntries: [Spark.ID: String] = [:]
    @State var isRequestingExtra = false
    @State var extraError: String?
    /// Ganchos pedidos con la segunda chance (paso 104) en esta sesión.
    @State var trackedEmptyReason: String?
    /// La segunda chance respondió 429: no quedan reintentos (auditoría L2).
    @State var retryExhausted = false
    /// Temas puente (Pro, flag `bridge_topics`): solo cuando quedan pocos pares buenos.
    @State var bridge: BridgeTopics?
    @State var trackedBridge: BridgeTopics.ID?
    /// Resumen semanal y seguimiento de ideas con plan (flag `weekly_summary`).
    @State var weekly: WeeklySummary?
    @State var followup: IdeaFollowup?
    /// Pro cierra el ciclo: la tarjeta de la primera semana de Pro que toca hoy.
    @State var proWeek: ProFirstWeek.Card?
    /// Volver sin culpa: las chispas del repaso quedan fijas desde que aparece, para que al dejar pasar una no entre
    /// otra más vieja y el repaso termine. Las que no entraron siguen en Anteriores.
    @State private var catchUpIDs: [Spark.ID]?
    @State var visits = 0
    /// Una sola tarjeta secundaria por visita (flag `one_secondary_card`): la que se mostró en esta visita.
    @State var secondaryShown: TodaySecondaryKind?
    /// Recién después de cargar todo se elige cuál va: si no, una de menos prioridad le ganaría a la pregunta.
    @State var secondaryReady = false
    @State var weeklyChosenThisVisit = false
    /// Invitación al widget (G6): una sola vez, y solo si todavía no tiene un widget de Lumbre.
    @AppStorage("widgetInvite.done") var widgetInviteDone = false
    @State var hasWidget: Bool?
    /// Tu gusto (P11): el mes en que se mostró por última vez.
    @AppStorage("tasteEcho.month") var tasteEchoMonth = ""
    @State var taste: [TasteTerm] = []
    /// Lo que juntó el cuervo (flag `crow_collection`): la colección del mes, y el mes en que se mostró la tarjeta.
    @State var crowCollection: CrowCollection?
    @State var crowCollectionSheet: [CrowCollection]?
    @AppStorage("crowCollection.month") var crowCollectionMonth = ""
    /// Tu año en ganchos (flag `year_in_hooks`): en temporada, una vez por año; el año en que ya se mostró.
    @State var yearInHooks: YearInHooks?
    @State var isShowingYear = false
    @AppStorage("yearInHooks.shown") var yearInHooksShown = 0
    /// El oficio (flag `craft_levels`): la lección nueva para anunciar, la hoja abierta y las ya anunciadas.
    @State var craftLesson: CraftLesson?
    @State var craftSheet: CraftLesson?
    @AppStorage(CraftStorage.announcedKey) var craftAnnounced = ""
    @AppStorage(CraftStorage.readKey) var craftRead = ""

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                VStack(alignment: .leading, spacing: Space.s6) {
                    if aiConsent != true {
                        consentNeeded
                    } else if let loadError, today == nil {
                        LoadErrorView(error: loadError) { Task { await load() } }
                    } else if let today {
                        content(today)
                    } else {
                        placeholder
                    }
                }
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s8)
            }
            .neuralBackground()
            .navigationTitle("Hoy")
            .sparkDestinations()
            .navigationDestination(for: TodayScreen.self) { _ in
                Group {
                    ScrollView {
                        sparkList(title: "Anteriores", sparks: today.map { previousSparks(excluding: $0) } ?? recent, leaf: true)
                            .padding(.horizontal, Space.s4)
                            .padding(.bottom, Space.s8)
                    }
                    .neuralBackground()
                    .navigationTitle("Anteriores")
                    .navigationBarTitleDisplayMode(.inline)
                }
                .brandBackButton()
            }
            .task(id: "\(dataVersion)-\(aiConsent.map { String($0) } ?? "nil")") { await load() }
            .crowRefreshable { await load() }
            // Con "tirar para actualizar" el rebote hace falta aunque el contenido entre.
            .scrollBounceBehavior(.always)
            .onAppear { Analytics.screen("today") }
            .onChange(of: appModel.selectedTab) { _, tab in if tab == .today { visits += 1 } }
            .onChange(of: visits) {
                secondaryShown = nil
                weeklyChosenThisVisit = false
            }
            .environment(\.todayVisits, visits)
            .onChange(of: appModel.pendingRoute, initial: true) { consumeRoute() }
            .sheet(item: $craftSheet, onDismiss: {
                withAnimation { craftLesson = nil }
            }) { lesson in
                CraftLessonSheet(lesson: lesson)
            }
            .sheet(isPresented: $isShowingYear, onDismiss: {
                withAnimation { yearInHooks = nil }
            }) {
                YearInHooksSheet(entry: "today")
            }
            .sheet(isPresented: Binding(get: { crowCollectionSheet != nil }, set: { if !$0 { crowCollectionSheet = nil } }), onDismiss: {
                withAnimation { crowCollection = nil }
            }) {
                CrowCollectionSheet(collections: crowCollectionSheet ?? [], entry: "today")
            }
        }
    }

    // MARK: Contenido

    @ViewBuilder
    private func content(_ today: TodayState) -> some View {
        // Sin chispa del día (cuenta nueva o sin un buen par) no hubo nada que usar: el contador diría
        // "Usaste los ganchos de hoy". El estado vacío ya dice qué hacer.
        // Con la segunda chance a la vista (paso 104) el contador no dice nada: el gancho nuevo no gasta cupo.
        let offersRetry = FeatureFlag.onboardingRetry.isEnabled && today.firstRetries > 0 && hero(in: today)?.status == .discarded
        if (today.spark != nil || !today.extras.isEmpty) && !offersRetry {
            quietMeter(today)
        }

        let oneSecondary = FeatureFlag.oneSecondaryCard.isEnabled
        if let hero = hero(in: today) {
            if offersRetry {
                retryState(retries: today.firstRetries)
            } else if hero.status == .discarded {
                usedState(hero, quota: today.quota)
            } else {
                SparkHero(spark: hero, entry: revealEntries[hero.id] ?? "app", onPlan: { id in path.append(SparkRoute.planner(id, entry: "spark_detail")) },
                          onChange: { updated in replace(updated) }, onAimChanged: { state in self.today = state })
                    .id(hero.id)
            }
            if !hero.isPending {
                if today.needsMoreConcepts {
                    // Si el contador ya ofrece Capturar, el aviso no repite el botón.
                    needsMoreNotice(showsCapture: !earnsExtras(today.quota))
                    if !oneSecondary { bridgeCard }
                }
                // En "Probemos con otro" el botón ya pide otro gancho: la fila de extras repetiría lo mismo.
                if !offersRetry {
                    quietExtra(today.quota)
                }
            }
        } else {
            emptyState(today)
            if today.conceptCount >= 4 {
                bridgeCard
            }
        }

        let missed = missedSparks(excluding: today)
        if oneSecondary {
            secondaryCard(today, missed: missed)
        } else {
            if let followup { followupCard(followup) }
            if let weekly { weeklyCard(weekly) }
            if !missed.isEmpty {
                CatchUpCard(sparks: missed, total: catchUpTotal ?? missed.count) { updated in replaceRecent(updated) }
            }
        }

        let others = otherSparksToday(in: today)
        if !others.isEmpty {
            sparkList(title: "También hoy", sparks: others)
        }
        let missedIDs = Set(missed.map(\.id))
        let previous = previousSparks(excluding: today).filter { !missedIDs.contains($0.id) }
        if !previous.isEmpty {
            // Pocos se ven acá mismo; la pantalla Anteriores queda para cuando hay más de los que entran.
            sparkList(title: "Anteriores", sparks: Array(previous.prefix(Self.inlinePrevious)))
            if previous.count > Self.inlinePrevious {
                previousLink(previous)
            }
        }
    }

    // MARK: Pantallas más simples (paso 95h)

    /// Mientras espera el gancho, el cuervo entero con el ojo rosa (el único rosa de la pantalla). Después, una
    /// sola línea con cuántos quedan o cuándo se recarga.
    @ViewBuilder
    private func quietMeter(_ today: TodayState) -> some View {
        let available = today.sparksToIgnite
        if hero(in: today)?.isPending == true {
        } else {
            Group {
                if available > 1 {
                    Text("\(available) ganchos por hacer")
                } else if available == 1 {
                    Text("1 gancho por hacer")
                } else if earnsExtras(today.quota) {
                    earnText(today.quota.conceptsUntilExtra)
                } else {
                    refillText(today.quota.refillsAt)
                }
            }
            .font(.footnote)
            .foregroundStyle(Palette.inkMuted)
        }
    }

    /// Un gancho extra ganado o de Pro: una sola fila. Cómo se gana lo dice la línea de arriba.
    @ViewBuilder
    private func quietExtra(_ quota: SparkQuota) -> some View {
        if quota.extraRemaining > 0 {
            Button(action: requestExtra) {
                HStack {
                    Text(isRequestingExtra ? "Haciendo gancho…" : "Otro gancho")
                        .foregroundStyle(Palette.ink)
                    Spacer()
                    if isRequestingExtra {
                        CrowLoader(width: 28)
                    } else {
                        Text(quota.extraRemaining == 1 ? "1 extra" : "\(quota.extraRemaining) extra")
                            .foregroundStyle(Palette.inkMuted)
                        QuietChevron()
                    }
                }
                .font(.body)
                .padding(.vertical, Space.s3)
                .overlay(alignment: .bottom) { Rectangle().fill(Palette.border).frame(height: 1) }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .disabled(isRequestingExtra)
        }
        if let extraError {
            ActionNotice(text: "\(extraError)", symbol: "exclamationmark.triangle.fill", color: Palette.danger)
        }
    }

    /// Cuántos anteriores entran en Hoy sin mandarte a otra pantalla.
    private static let inlinePrevious = 3

    /// Cuando hay más de los que entran en Hoy, todos en su propia pantalla, con la hoja de pandano.
    private func previousLink(_ previous: [Spark]) -> some View {
        NavigationLink(value: TodayScreen.previous) {
            HStack {
                Text("Ver los \(previous.count)")
                    .foregroundStyle(Palette.ink)
                Spacer()
                QuietChevron()
            }
            .font(.body)
            .padding(.vertical, Space.s3)
            .overlay(alignment: .bottom) { Rectangle().fill(Palette.border).frame(height: 1) }
        }
        .buttonStyle(.plain)
    }

    /// Sin permiso para IA: el aviso para revisarlo y las chispas que ya tenía.
    @ViewBuilder
    private var consentNeeded: some View {
        AIConsentNeededView()
            .onAppear { trackEmpty("no_ai_consent") }
        if !recent.isEmpty {
            sparkList(title: "Anteriores", sparks: recent, leaf: true)
        }
    }

    private var placeholder: some View {
        CrowLoadingScreen()
    }

    // MARK: Contador

    /// Free: guardar conceptos hoy da chispas extra.
    private func earnsExtras(_ quota: SparkQuota) -> Bool {
        !appModel.isPro && !appModel.isGuest && quota.conceptsUntilExtra > 0
    }

    private func earnText(_ count: Int) -> Text {
        Text("Guardá \(count) hallazgos para ganar 1 extra")
    }

    // MARK: Extras

    private func requestExtra() {
        guard !isRequestingExtra else { return }
        guard AIConsent.isGranted else {
            appModel.presentAIConsent()
            return
        }
        isRequestingExtra = true
        extraError = nil
        Analytics.track(.sparkExtraRequested(mode: .extra, source: appModel.isPro ? "pro" : "earned"))
        Task {
            defer { isRequestingExtra = false }
            do {
                let spark = try await api.requestSpark(pick: nil)
                if let today {
                    self.today = TodayState(spark: today.spark, quota: today.quota, extras: [spark] + today.extras, runwayDays: today.runwayDays, conceptCount: today.conceptCount)
                }
                heroID = spark.id
                appModel.dataChanged()
            } catch LumbreAPIError.proRequired {
                appModel.presentPaywall(trigger: "extra_sparks")
            } catch LumbreAPIError.accountRequired {
                appModel.presentAccount(trigger: "extra_sparks")
            } catch {
                extraError = error.localizedDescription
            }
        }
    }

    // MARK: Listas

    /// `leaf`: para Anteriores, la hoja de pandano con un negativo por cada gancho ya hecho (paso 95d).
    private func sparkList(title: LocalizedStringKey, sparks: [Spark], leaf: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            if leaf {
                Group {
                    // Los negativos aparecen uno por uno (paso 95e).
                    PandanusLeafReveal(cuts: min(sparks.filter { !$0.isPending }.count, 7))
                }
                .frame(maxWidth: 240)
                    .padding(.bottom, Space.s2)
            }
            Text(title)
                .lumbreSectionTitle()
                .foregroundStyle(Palette.ink)
                .accessibilityAddTraits(.isHeader)
                .padding(.bottom, Space.s2)
            ForEach(sparks) { spark in
                NavigationLink(value: SparkRoute.detail(spark.id)) {
                    SparkRow(spark: spark)
                }
                .buttonStyle(.plain)
            }
        }
    }

    func hero(in today: TodayState) -> Spark? {
        if let heroID, let extra = today.extras.first(where: { $0.id == heroID }) {
            return extra
        }
        return today.spark
    }

    private func otherSparksToday(in today: TodayState) -> [Spark] {
        let heroID = hero(in: today)?.id
        let all = (today.spark.map { [$0] } ?? []) + today.extras
        return all.filter { $0.id != heroID }
    }

    /// Volver sin culpa (flag `return_no_guilt`): las del repaso que siguen sin abrir, como mucho 3.
    private func missedSparks(excluding today: TodayState) -> [Spark] {
        guard FeatureFlag.returnNoGuilt.isEnabled else { return [] }
        let previous = previousSparks(excluding: today)
        guard let catchUpIDs else { return TodayState.missedDailySparks(in: previous) }
        return catchUpIDs.compactMap { id in previous.first { $0.id == id && $0.isPending } }
    }

    var catchUpTotal: Int? { catchUpIDs?.count }

    func replaceRecent(_ spark: Spark) {
        recent = recent.map { $0.id == spark.id ? spark : $0 }
    }

    private func previousSparks(excluding today: TodayState) -> [Spark] {
        let todayIDs = Set((today.spark.map { [$0.id] } ?? []) + today.extras.map(\.id))
        return recent.filter { !todayIDs.contains($0.id) }
    }

    // MARK: Datos

    private func load() async {
        guard aiConsent == true else {
            today = nil
            recent = (try? await api.recentSparks()) ?? recent
            return
        }
        do {
            async let state = api.today()
            async let recentSparks = api.recentSparks()
            let (loaded, previous) = try await (state, recentSparks)
            today = loaded
            recent = previous
            loadError = nil
            if catchUpIDs == nil, FeatureFlag.returnNoGuilt.isEnabled {
                let missed = TodayState.missedDailySparks(in: previous)
                if !missed.isEmpty { catchUpIDs = missed.map(\.id) }
            }
            await loadBridge(loaded)
            await loadWeekly()
            await loadTaste()
            loadProWeek()
            await loadCrowCollection()
            await loadYearInHooks()
            await loadCraft()
            await loadHasWidget()
            secondaryReady = true
        } catch {
            loadError = error
        }
        consumeRoute()
    }

    /// Actualiza una chispa en el estado local (después del reveal, guardar o "No me sirve").
    private func replace(_ spark: Spark) {
        guard let today else { return }
        let daily = today.spark?.id == spark.id ? spark : today.spark
        let extras = today.extras.map { $0.id == spark.id ? spark : $0 }
        // Segunda chance (paso 104): si un gancho sirvió, se termina.
        let firstRetries = spark.status == .saved ? 0 : today.firstRetries
        self.today = TodayState(spark: daily, quota: today.quota, extras: extras, runwayDays: today.runwayDays, conceptCount: today.conceptCount,
                                firstRetries: firstRetries)
    }

    /// Links profundos, pushes y el widget: `.today` vuelve a la raíz; `.spark(id)` abre esa chispa;
    /// `.planner(id)`, su planificador.
    /// Si es la chispa protagonista de hoy, se queda en Hoy para hacer el reveal.
    private func consumeRoute() {
        switch appModel.pendingRoute {
        case .today:
            appModel.pendingRoute = nil
            path = NavigationPath()
        case .spark(let id, let entry):
            guard let today else { return }
            appModel.pendingRoute = nil
            let todayIDs = (today.spark.map { [$0.id] } ?? []) + today.extras.map(\.id)
            if todayIDs.contains(id), (today.spark?.id == id ? today.spark : today.extras.first { $0.id == id })?.isPending == true {
                heroID = today.spark?.id == id ? nil : id
                revealEntries[id] = entry
                path = NavigationPath()
            } else {
                path = NavigationPath([SparkRoute.detail(id)])
            }
        case .planner(let id):
            appModel.pendingRoute = nil
            path = NavigationPath([SparkRoute.detail(id), SparkRoute.planner(id, entry: "spark_detail")])
        default:
            break
        }
    }
}

#if DEBUG
#Preview {
    TodayView()
        .environment(AppModel())
        .preferredColorScheme(.light)
}
#endif

/// "Probemos con otro" (paso 104): la misma escena de Hoy, el cuervo que llega a una horquilla. Así el segundo
/// intento sigue en el mismo lugar del cuento.
struct CrowTriesAgain: View {
    var body: some View {
        CrowArrivesAtFork()
            .accessibilityElement()
            .accessibilityLabel(Text("El cuervo vuelve a la rama por otra horquilla"))
    }
}
