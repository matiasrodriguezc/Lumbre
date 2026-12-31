import LumbreCore
import LumbreDesign
import SwiftUI

/// Hoy: el contador, la chispa del día con su reveal, las extras y las anteriores.
struct TodayView: View {
    @Environment(\.api) private var api
    @Environment(AppModel.self) private var appModel
    @Environment(\.dataVersion) private var dataVersion
    @Environment(\.neuralIdentity) private var neuralIdentity
    @Environment(\.crowWorld) private var crowWorld
    @Environment(\.forkHook) private var forkHook
    @Environment(\.crowMotion) private var crowMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    /// Sin un "Acepto" no se pide `/today`: generaría la chispa con IA.
    @AppStorage(AIConsent.storageKey) private var aiConsent: Bool?
    @State private var path = NavigationPath()
    /// Anteriores va en el camino como un valor más: si fuera un link con vista, al abrir un gancho desde ahí el
    /// camino se rearmaba sin esa pantalla y el gancho no se abría.
    private enum TodayScreen: Hashable { case previous }
    @State private var today: TodayState?
    @State private var recent: [Spark] = []
    @State private var loadError: Error?
    /// Chispa protagonista: la diaria, o la extra recién pedida.
    @State private var heroID: Spark.ID?
    /// De dónde se llegó a cada chispa por encender (push o widget), para `spark_revealed.entry`.
    @State private var revealEntries: [Spark.ID: String] = [:]
    @State private var isRequestingExtra = false
    @State private var extraError: String?
    /// Ganchos pedidos con la segunda chance (paso 104) en esta sesión.
    @State private var trackedEmptyReason: String?
    /// Temas puente (Pro, flag `bridge_topics`): solo cuando quedan pocos pares buenos.
    @State private var bridge: BridgeTopics?
    @State private var trackedBridge: BridgeTopics.ID?
    /// Resumen semanal y seguimiento de ideas con plan (flag `weekly_summary`).
    @State private var weekly: WeeklySummary?
    @State private var followup: IdeaFollowup?
    /// Volver sin culpa: las chispas del repaso quedan fijas desde que aparece, para que al dejar pasar una no entre
    /// otra más vieja y el repaso termine. Las que no entraron siguen en Anteriores.
    @State private var catchUpIDs: [Spark.ID]?
    /// Pantallas más simples (paso 95h): el cuervo en vez del contador mientras espera el gancho y Anteriores en su
    /// propia pantalla.
    private var quiet: Bool { crowWorld && FeatureFlag.quietScreens.isEnabled }
    /// Antes de hacer gancho, la escena del cuervo que llega a la horquilla reemplaza al cuervo de arriba (paso 95o).
    private var forkArrival: Bool { quiet && FeatureFlag.forkArrival.isEnabled }
    @State private var visits = 0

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
                ScrollView {
                    sparkList(title: "Anteriores", sparks: today.map { previousSparks(excluding: $0) } ?? recent, leaf: true)
                        .padding(.horizontal, Space.s4)
                        .padding(.bottom, Space.s8)
                }
                .neuralBackground()
                .navigationTitle("Anteriores")
                .navigationBarTitleDisplayMode(.inline)
            }
            .task(id: "\(dataVersion)-\(aiConsent.map { String($0) } ?? "nil")") { await load() }
            .crowRefreshable { await load() }
            // Con "tirar para actualizar" el rebote hace falta aunque el contenido entre.
            .scrollBounceBehavior(.always)
            .onAppear { Analytics.screen("today") }
            .onChange(of: appModel.selectedTab) { _, tab in if tab == .today { visits += 1 } }
            .environment(\.todayVisits, visits)
            .onChange(of: appModel.pendingRoute, initial: true) { consumeRoute() }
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
            if quiet {
                quietMeter(today)
            } else {
                meter(today)
            }
        }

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
                    bridgeCard
                }
                if FeatureFlag.extraSparks.isEnabled {
                    if quiet {
                        quietExtra(today.quota)
                    } else {
                        extraSection(today.quota)
                    }
                }
            }
        } else {
            emptyState(today)
            if today.conceptCount >= 4 {
                bridgeCard
            }
        }

        if let followup {
            FollowupCard(followup: followup) { answer in
                try await api.answerFollowup(id: followup.id, answer: answer)
                Task {
                    // "Anotado" queda un momento y la tarjeta se va.
                    try? await Task.sleep(for: .seconds(3))
                    withAnimation { self.followup = nil }
                }
            }
            .id(followup.id)
        }
        if let weekly {
            WeeklySummaryCard(summary: weekly) { id in path.append(SparkRoute.detail(id)) }
                .id(weekly.id)
        }

        let missed = missedSparks(excluding: today)
        if !missed.isEmpty {
            CatchUpCard(sparks: missed, total: catchUpIDs?.count ?? missed.count) { updated in replaceRecent(updated) }
        }

        let others = otherSparksToday(in: today)
        if !others.isEmpty {
            sparkList(title: "También hoy", sparks: others)
        }
        let missedIDs = Set(missed.map(\.id))
        let previous = previousSparks(excluding: today).filter { !missedIDs.contains($0.id) }
        if !previous.isEmpty {
            if quiet {
                previousLink(previous)
            } else {
                sparkList(title: "Anteriores", sparks: previous, leaf: true)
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
            if !forkArrival {
                Crow(.blink)
                .frame(width: 92)
                .frame(maxWidth: .infinity)
                .padding(.top, Space.s4)
            }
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
                        ProgressView()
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

    /// Anteriores pasa a su propia pantalla, con la hoja de pandano.
    private func previousLink(_ previous: [Spark]) -> some View {
        NavigationLink(value: TodayScreen.previous) {
            HStack {
                Text("Anteriores")
                    .foregroundStyle(Palette.ink)
                Spacer()
                Text(previous.count == 1 ? "1 gancho" : "\(previous.count) ganchos")
                    .foregroundStyle(Palette.inkMuted)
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
        VStack(alignment: .leading, spacing: Space.s6) {
            SparkMeter(available: 1, total: 1, status: Text("1 gancho por hacer"), detail: Text(verbatim: "Se recarga mañana a las 8:00"))
            SparkCard(a: SparkSide(MockData.todaySpark.conceptA), b: SparkSide(MockData.todaySpark.conceptB), title: MockData.todaySpark.title, explanation: MockData.todaySpark.body) {
                EmptyView()
            }
        }
        .redacted(reason: .placeholder)
        .accessibilityHidden(true)
    }

    // MARK: Contador

    @ViewBuilder
    private func meter(_ today: TodayState) -> some View {
        let quota = today.quota
        let available = today.sparksToIgnite
        let showsEarn = earnsExtras(quota)
        VStack(alignment: .leading, spacing: Space.s2) {
            SparkMeter(
                available: available,
                total: quota.total,
                status: available > 1
                    ? Text("\(available) ganchos por hacer")
                    : available == 1 ? Text("1 gancho por hacer") : Text("Usaste los ganchos de hoy"),
                detail: available == 0 && showsEarn
                    ? earnText(quota.conceptsUntilExtra)
                    : refillText(quota.refillsAt),
                earned: showsEarn ? max(0, Self.neuronsPerExtra - quota.conceptsUntilExtra) : nil,
                goal: Self.neuronsPerExtra
            )
            if showsEarn {
                // Con tamaños de accesibilidad, el botón va abajo: al lado, "Capturar" se corta por sílabas.
                let layout = dynamicTypeSize.isAccessibilitySize
                    ? AnyLayout(VStackLayout(alignment: .leading, spacing: Space.s3))
                    : AnyLayout(HStackLayout(spacing: Space.s3))
                layout {
                    Group {
                        if available > 0 {
                            earnText(quota.conceptsUntilExtra)
                        } else {
                            refillText(quota.refillsAt)
                        }
                    }
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(Palette.inkMuted)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    Button {
                        appModel.presentCapture(entry: "earn_extra")
                    } label: {
                        Label("Capturar", systemImage: "plus")
                    }
                    .buttonStyle(.lumbre(.secondary))
                }
                .padding(.horizontal, Space.s1)
            }
        }
    }

    /// Neuronas que hay que guardar en el día para ganar una chispa extra (free).
    static let neuronsPerExtra = 3

    /// Free: guardar conceptos hoy da chispas extra.
    private func earnsExtras(_ quota: SparkQuota) -> Bool {
        !appModel.isPro && !appModel.isGuest && quota.conceptsUntilExtra > 0
    }

    private func earnText(_ count: Int) -> Text {
        Text("Guardá \(count) hallazgos para ganar 1 extra")
    }

    // MARK: Extras

    @ViewBuilder
    private func extraSection(_ quota: SparkQuota) -> some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            Text("Otro gancho")
                .font(.headline)
                .foregroundStyle(Palette.ink)
                .accessibilityAddTraits(.isHeader)
            if quota.extraRemaining > 0 {
                Button(action: requestExtra) {
                    HStack(spacing: Space.s2) {
                        if isRequestingExtra {
                            ProgressView()
                        } else {
                            Image(systemName: "sparkles")
                        }
                        Text(isRequestingExtra ? "Haciendo gancho…" : "Pedir otro gancho")
                    }
                }
                .buttonStyle(.lumbre(.secondary, fullWidth: true))
                .disabled(isRequestingExtra)
                Group {
                    if quota.extraRemaining == 1 {
                        Text("Te queda 1 gancho extra hoy.")
                    } else {
                        Text("Te quedan \(quota.extraRemaining) ganchos extra hoy.")
                    }
                }
                    .font(.footnote)
                    .foregroundStyle(Palette.inkMuted)
            } else if appModel.isPro {
                Text("Ya usaste los ganchos extra de hoy. Mañana tenés más.")
                    .font(.callout)
                    .foregroundStyle(Palette.inkMuted)
            } else if !appModel.isGuest {
                // Sin neuronas por guardar para la próxima: ya ganó (y usó) el máximo de hoy.
                if quota.conceptsUntilExtra == 0 {
                    Text("Ya ganaste y usaste tus 2 ganchos extra de hoy. Mañana podés ganar más.")
                        .font(.callout)
                        .foregroundStyle(Palette.inkMuted)
                        .fixedSize(horizontal: false, vertical: true)
                } else {
                    Text("Cada 3 hallazgos que guardás hoy ganás un gancho extra, hasta 2 por día.")
                        .font(.callout)
                        .foregroundStyle(Palette.inkMuted)
                        .fixedSize(horizontal: false, vertical: true)
                }
                if FeatureFlag.paywall.isEnabled {
                    Button {
                        appModel.presentPaywall(trigger: "extra_sparks")
                    } label: {
                        Text("Con Pro, hasta 10 por día")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(Palette.proText)
                    }
                    .buttonStyle(.plain)
                    .frame(minHeight: 44)
                }
            } else {
                Text("Creá tu cuenta para ganar ganchos extra guardando hallazgos.")
                    .font(.callout)
                    .foregroundStyle(Palette.inkMuted)
            }
            if let extraError {
                ActionNotice(text: "\(extraError)", symbol: "exclamationmark.triangle.fill", color: Palette.danger)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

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

    // MARK: Avisos y vacíos

    @ViewBuilder
    private var bridgeCard: some View {
        if let bridge {
            BridgeTopicsCard(bridge: bridge, screen: "today")
                .onAppear { BridgeTopicsCard.trackShown(bridge, screen: "today", alreadyTracked: &trackedBridge) }
        }
    }

    /// Pocos pares buenos: la diaria no salió con material suficiente o quedan menos de 7 días de pares.
    private static func fewGoodPairs(_ today: TodayState) -> Bool {
        today.needsMoreConcepts || (today.spark == nil && today.conceptCount >= 4)
    }

    /// Los temas puente solo se piden cuando hacen falta; el servidor llama a la IA una vez por semana como mucho.
    private func loadBridge(_ today: TodayState) async {
        guard FeatureFlag.bridgeTopics.isEnabled, appModel.isPro, Self.fewGoodPairs(today) else {
            bridge = nil
            return
        }
        do {
            bridge = try await api.bridgeTopics()
        } catch is CancellationError {
            return
        } catch {
            bridge = nil
        }
    }

    /// El resumen de la semana y la pregunta de seguimiento vencida. Si fallan, Hoy sigue sin ellos.
    private func loadWeekly() async {
        guard FeatureFlag.weeklySummary.isEnabled else {
            weekly = nil
            followup = nil
            return
        }
        async let summary = try? api.weeklySummary()
        async let pending = try? api.pendingFollowup()
        let (loadedSummary, loadedFollowup) = await (summary, pending)
        weekly = loadedSummary ?? nil
        followup = loadedFollowup ?? nil
    }

    private func needsMoreNotice(showsCapture: Bool) -> some View {
        HStack(alignment: .top, spacing: Space.s3) {
            BrandIcon(.twig, system: "tray.and.arrow.down")
                .foregroundStyle(Palette.infoText)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: Space.s2) {
                Text("Te quedan pocas combinaciones nuevas")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Palette.ink)
                Text("Guardá algunos hallazgos más para que los ganchos sigan sorprendiendo.")
                    .font(.footnote)
                    .foregroundStyle(Palette.inkMuted)
                    .fixedSize(horizontal: false, vertical: true)
                if showsCapture {
                    Button("Capturar hallazgos") { appModel.presentCapture(entry: "earn_extra") }
                        .buttonStyle(.lumbre(.secondary))
                }
            }
            Spacer(minLength: 0)
        }
        .padding(Space.s4)
        .background(Palette.surface, in: RoundedRectangle(cornerRadius: Radius.md, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: Radius.md, style: .continuous).strokeBorder(Palette.border, lineWidth: 1))
    }

    /// Segunda chance (paso 104): el primer gancho no sirvió y quedan reintentos sin cupo.
    private func retryState(retries: Int) -> some View {
        VStack(spacing: Space.s3) {
            // El cuervo no se va: el gancho que no sirvió queda tirado al pie y vuelve a otra horquilla.
            CrowTriesAgain()
                .frame(maxWidth: 360)
                .frame(maxWidth: .infinity)
                .padding(.bottom, Space.s4)
                .id(visits)
            Text("Probemos con otro")
                .font(.headline)
                .foregroundStyle(Palette.ink)
            Group {
                if retries >= 2 {
                    Text("Tu primer gancho no te sirvió. Te hacemos otro, sin gastar el del día.")
                } else {
                    Text("Este tampoco. Va uno más, también sin gastar el del día.")
                }
            }
            .font(.callout)
            .foregroundStyle(Palette.inkMuted)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            Button(action: requestRetry) {
                HStack(spacing: Space.s2) {
                    if isRequestingExtra {
                        ProgressView().tint(Palette.onAccent)
                    } else {
                        HookGlyph().frame(width: 30).rotationEffect(.degrees(-30))
                    }
                    Text(isRequestingExtra ? "Haciendo gancho…" : "Hacé otro gancho")
                }
            }
            .buttonStyle(.lumbre(.primary, fullWidth: true))
            .disabled(isRequestingExtra)
            .padding(.top, Space.s4)
            if let extraError {
                ActionNotice(text: "\(extraError)", symbol: "exclamationmark.triangle.fill", color: Palette.danger)
            }
        }
        // Aire bajo el título de Hoy: pegado se leía encimado.
        .padding(.top, Space.s6)
        .onAppear { trackEmpty("first_retry") }
    }

    private func requestRetry() {
        guard !isRequestingExtra else { return }
        guard AIConsent.isGranted else {
            appModel.presentAIConsent()
            return
        }
        isRequestingExtra = true
        extraError = nil
        Analytics.track(.sparkExtraRequested(mode: .extra, source: "first_retry"))
        Task {
            defer { isRequestingExtra = false }
            do {
                let spark = try await api.requestFirstSparkRetry()
                if let today {
                    self.today = TodayState(spark: today.spark, quota: today.quota, extras: [spark] + today.extras, runwayDays: today.runwayDays,
                                            conceptCount: today.conceptCount, firstRetries: max(0, today.firstRetries - 1))
                }
                heroID = spark.id
                appModel.dataChanged()
            } catch {
                extraError = error.localizedDescription
            }
        }
    }

    private func usedState(_ spark: Spark, quota: SparkQuota) -> some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            Text("Ya usaste el gancho de hoy")
                .font(.headline)
                .foregroundStyle(Palette.ink)
            if !quiet {
                Text("Marcaste que este no te sirve. Con eso elegimos mejor el de mañana.")
                    .font(.callout)
                    .foregroundStyle(Palette.inkMuted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            NavigationLink(value: SparkRoute.detail(spark.id)) {
                SparkRow(spark: spark)
            }
            .buttonStyle(.plain)
        }
        .onAppear { trackEmpty("used_today") }
    }

    @ViewBuilder
    private func emptyState(_ today: TodayState) -> some View {
        let fewConcepts = today.hasTooFewConcepts
        ContentUnavailableView {
            EmptyStateLabel(fewConcepts ? "Todavía no hay material para conectar" : "Hoy no encontramos un buen par", systemImage: "sparkles",
                            illustration: fewConcepts ? .emptyVault : .beforeSpark)
        } description: {
            if fewConcepts && recent.isEmpty {
                Text("Guardá algunos hallazgos de temas distintos: una frase, un link o una nota de voz. Con eso Lumbre hace tu primer gancho.")
            } else if fewConcepts {
                // Ya tuvo chispas: no es la primera.
                Text("Guardá algunos hallazgos más, de temas distintos, para que Lumbre haga el próximo gancho.")
            } else {
                Text("Guardá hallazgos de otros temas. Las conexiones entre mundos distintos dan los mejores ganchos.")
            }
        } actions: {
            Button("Capturar hallazgos") { appModel.presentCapture(entry: "earn_extra") }
                .buttonStyle(.lumbre(.secondary))
        }
        .onAppear { trackEmpty(fewConcepts ? "few_concepts" : "no_candidates") }
    }

    private func trackEmpty(_ reason: String) {
        guard trackedEmptyReason != reason else { return }
        trackedEmptyReason = reason
        Analytics.track(.sparkEmptyStateShown(reason: reason))
    }

    // MARK: Listas

    /// `leaf`: para Anteriores, la hoja de pandano con un negativo por cada gancho ya hecho (paso 95d, `fork_hook`).
    private func sparkList(title: LocalizedStringKey, sparks: [Spark], leaf: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: neuralIdentity ? 0 : Space.s3) {
            if leaf && crowWorld && forkHook {
                Group {
                    if crowMotion {
                        // Los negativos aparecen uno por uno (paso 95e).
                        PandanusLeafReveal(cuts: min(sparks.filter { !$0.isPending }.count, 7))
                    } else {
                        PandanusLeaf(cuts: min(sparks.filter { !$0.isPending }.count, 7))
                    }
                }
                .frame(maxWidth: 240)
                    .padding(.bottom, Space.s2)
            }
            Text(title)
                .font(.headline)
                .foregroundStyle(Palette.ink)
                .accessibilityAddTraits(.isHeader)
                .padding(.bottom, neuralIdentity ? Space.s2 : 0)
            ForEach(sparks) { spark in
                NavigationLink(value: SparkRoute.detail(spark.id)) {
                    SparkRow(spark: spark)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func hero(in today: TodayState) -> Spark? {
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

    private func replaceRecent(_ spark: Spark) {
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

/// Fila de una chispa en las listas (Hoy, proyectos).
struct SparkRow: View {
    let spark: Spark
    /// Dentro de un proyecto no repite dónde está guardada: muestra la fecha.
    var showsProject = true

    @Environment(\.neuralIdentity) private var neuralIdentity
    @Environment(\.crowCraft) private var crowCraft

    var body: some View {
        if neuralIdentity { node } else { card }
    }

    /// Un nodo del axón: la chispa por encender es una neurona con el núcleo rosa; las que no sirvieron quedan grises.
    private var node: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(spark.isPending ? String(localized: "Gancho por hacer") : spark.title)
                .font(.headline)
                .foregroundStyle(spark.status == .discarded ? Palette.inkMuted : Palette.ink)
                .multilineTextAlignment(.leading)
            subtitle
                .font(.footnote)
                .foregroundStyle(Palette.inkMuted)
        }
        .padding(.vertical, Space.s2)
        .axonRow(spacing: 0) {
            if spark.isPending {
                MiniNeuron(isLit: true)
            } else if crowCraft {
                // Paso 95i: cada gancho de la lista es una pluma; la que no sirvió queda gris.
                Feather(color: spark.status == .discarded ? Palette.borderStrong : Palette.ink)
                    .frame(width: 30)
                    .rotationEffect(.degrees(-62))
                    .background(Circle().fill(Palette.bg).frame(width: 14, height: 14))
            } else {
                Circle()
                    .fill(spark.status == .discarded ? Palette.border : Palette.ink)
                    .frame(width: 12, height: 12)
            }
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }

    private var subtitle: some View {
        Group {
            if showsProject || spark.status != .saved {
                spark.statusLine
            } else {
                Text(spark.scheduledFor ?? spark.createdAt, format: .relative(presentation: .named))
            }
        }
    }

    private var card: some View {
        HStack(spacing: Space.s3) {
            Image(systemName: spark.statusSymbol)
                .foregroundStyle(Palette.inkMuted)
                .frame(width: 28)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(spark.isPending ? String(localized: "Gancho por hacer") : spark.title)
                    .font(.headline)
                    .foregroundStyle(Palette.ink)
                    .multilineTextAlignment(.leading)
                Group {
                    if showsProject || spark.status != .saved {
                        spark.statusLine
                    } else {
                        Text(spark.scheduledFor ?? spark.createdAt, format: .relative(presentation: .named))
                    }
                }
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(Palette.inkMuted)
            }
            Spacer(minLength: 0)
            BrandIcon(.forward, system: "chevron.right", scale: 0.8)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Palette.inkMuted)
                .accessibilityHidden(true)
        }
        .padding(Space.s4)
        .background(Palette.surface, in: RoundedRectangle(cornerRadius: Radius.md, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: Radius.md, style: .continuous).strokeBorder(Palette.border, lineWidth: 1))
        .contentShape(RoundedRectangle(cornerRadius: Radius.md, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    TodayView()
        .environment(AppModel())
        .preferredColorScheme(.light)
}

/// "Probemos con otro" (paso 104): la misma escena de Hoy, el cuervo que llega a una horquilla, con el gancho que no
/// sirvió tirado al pie de la rama, en gris. Así el segundo intento sigue en el mismo lugar del cuento.
private struct CrowTriesAgain: View {
    var body: some View {
        CrowArrivesAtFork()
            .padding(.bottom, Space.s8)
            .overlay(alignment: .bottom) {
                GeometryReader { proxy in
                    let ground = proxy.size.height - Space.s2
                    Capsule()
                        .fill(Palette.border.opacity(0.6))
                        .frame(width: proxy.size.width * 0.34, height: 2)
                        .position(x: proxy.size.width * 0.27, y: ground)
                    // Acostado sobre el suelo, debajo de la rama, con el gancho hacia el cuervo.
                    HookGlyph()
                        .foregroundStyle(Palette.inkMuted.opacity(0.55))
                        .frame(width: proxy.size.width * 0.2)
                        .rotationEffect(.degrees(172))
                        .position(x: proxy.size.width * 0.26, y: ground - 6)
                }
            }
            .accessibilityElement()
            .accessibilityLabel(Text("El cuervo vuelve a la rama por otra horquilla"))
    }
}
