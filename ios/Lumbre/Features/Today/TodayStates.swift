import LumbreCore
import LumbreDesign
import SwiftUI

// Hoy: los avisos (temas puente, resumen semanal) y los estados sin gancho para hacer.

extension TodayView {
    // MARK: Avisos y vacíos

    @ViewBuilder
    var bridgeCard: some View {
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
    func loadBridge(_ today: TodayState) async {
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
    func loadWeekly() async {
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

    func needsMoreNotice(showsCapture: Bool) -> some View {
        HStack(alignment: .top, spacing: Space.s3) {
            BrandIcon(.twig)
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
    }

    /// Segunda chance (paso 104): el primer gancho no sirvió y quedan reintentos sin cupo.
    func retryState(retries: Int) -> some View {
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
            if retryExhausted {
                // Auditoría L2: el servidor ya no da reintentos (429 quota_exceeded). Sin error rojo: es un límite, no una falla.
                Text("El cuervo ya probó las horquillas que quedaban. Tu próximo gancho llega mañana, a tu hora.")
                    .font(.callout)
                    .foregroundStyle(Palette.ink)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, Space.s4)
            } else {
                Button(action: requestRetry) {
                    HStack(spacing: Space.s2) {
                        if isRequestingExtra {
                            CrowLoader(width: 30, ink: Palette.onAccent)
                        } else {
                            HookGlyph().frame(width: 30).rotationEffect(.degrees(-30))
                        }
                        Text(isRequestingExtra ? "Haciendo gancho…" : "Hacé otro gancho")
                    }
                }
                .buttonStyle(.lumbre(.primary, fullWidth: true))
                .lumbreBusy(isRequestingExtra)
                .padding(.top, Space.s4)
            }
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
            } catch LumbreAPIError.quotaExceeded {
                withAnimation { retryExhausted = true }
            } catch {
                extraError = error.localizedDescription
            }
        }
    }

    func usedState(_ spark: Spark, quota: SparkQuota) -> some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            Text("Ya usaste el gancho de hoy")
                .lumbreSectionTitle()
                .foregroundStyle(Palette.ink)
            NavigationLink(value: SparkRoute.detail(spark.id)) {
                SparkRow(spark: spark)
            }
            .buttonStyle(.plain)
        }
        .onAppear { trackEmpty("used_today") }
    }

    @ViewBuilder
    func emptyState(_ today: TodayState) -> some View {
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
                Text("Guardá hallazgos de otros temas: Lumbre hace gancho entre mundos distintos.")
            }
        } actions: {
            if fewConcepts { SeedLibraryShortcut() }
            Button("Capturar hallazgos") { appModel.presentCapture(entry: "earn_extra") }
                .buttonStyle(.lumbre(.secondary))
        }
        .onAppear { trackEmpty(fewConcepts ? "few_concepts" : "no_candidates") }
    }

    func trackEmpty(_ reason: String) {
        guard trackedEmptyReason != reason else { return }
        trackedEmptyReason = reason
        Analytics.track(.sparkEmptyStateShown(reason: reason))
    }
}
