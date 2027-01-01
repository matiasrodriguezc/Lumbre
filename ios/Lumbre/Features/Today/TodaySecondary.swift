import LumbreCore
import LumbreDesign
import SwiftUI
import WidgetKit

/// Las tarjetas que pueden ir debajo del gancho, en orden de prioridad (auditoría P4, flag `one_secondary_card`):
/// el repaso, la pregunta de seguimiento, lo que juntó el cuervo, Tu año en ganchos (en temporada), Tu semana, los temas puente, la invitación al widget (G6)
/// y tu gusto (P11).
/// Hoy muestra una sola por visita.
enum TodaySecondaryKind: String {
    case catchUp = "catch_up"
    case followup
    /// Pro cierra el ciclo: la primera semana de Pro (`ProFirstWeek`).
    case proWeek = "pro_week"
    case crowCollection = "crow_collection"
    case yearInHooks = "year_in_hooks"
    /// El oficio (flag `craft_levels`): se abrió una lección nueva. Una vez por lección.
    case craft
    case weekly
    case bridge
    case widget
    case taste
}

extension TodayView {
    /// Las que tienen algo para mostrar ahora, de la más importante a la menos.
    func secondaryCandidates(_ today: TodayState, missed: [Spark]) -> [TodaySecondaryKind] {
        var kinds: [TodaySecondaryKind] = []
        if !missed.isEmpty { kinds.append(.catchUp) }
        if followup != nil { kinds.append(.followup) }
        if proWeek != nil { kinds.append(.proWeek) }
        if showsCrowCollection { kinds.append(.crowCollection) }
        if showsYearInHooks { kinds.append(.yearInHooks) }
        if showsCraft { kinds.append(.craft) }
        // Ya elegida en otra visita, Tu semana deja lugar a las demás.
        if let weekly, weekly.chosenSparkID == nil || weeklyChosenThisVisit { kinds.append(.weekly) }
        if bridge != nil, today.needsMoreConcepts, let hero = hero(in: today), !hero.isPending { kinds.append(.bridge) }
        if showsWidgetInvite(today) { kinds.append(.widget) }
        if showsTaste { kinds.append(.taste) }
        return kinds
    }

    /// Una sola por visita: la primera que aparece queda hasta que se termina; después, nada hasta la próxima visita.
    @ViewBuilder
    func secondaryCard(_ today: TodayState, missed: [Spark]) -> some View {
        let candidates = secondaryCandidates(today, missed: missed)
        let kind: TodaySecondaryKind? = if let secondaryShown {
            candidates.contains(secondaryShown) ? secondaryShown : nil
        } else {
            candidates.first
        }
        if secondaryReady, let kind {
            secondaryView(kind, today: today, missed: missed)
                .onAppear { markSecondaryShown(kind) }
        }
    }

    private func markSecondaryShown(_ kind: TodaySecondaryKind) {
        guard secondaryShown == nil else { return }
        secondaryShown = kind
        Analytics.track(.secondaryCardShown(kind: kind.rawValue))
        if kind == .taste { tasteEchoMonth = Self.currentMonth }
        if kind == .proWeek, let proWeek { ProFirstWeek.markShown(proWeek.stage) }
        if kind == .crowCollection, let crowCollection { crowCollectionMonth = crowCollection.id }
        if kind == .yearInHooks, let yearInHooks { yearInHooksShown = yearInHooks.year }
        if kind == .craft, let craftLesson { markCraftAnnounced(craftLesson) }
    }

    @ViewBuilder
    private func secondaryView(_ kind: TodaySecondaryKind, today: TodayState, missed: [Spark]) -> some View {
        switch kind {
        case .catchUp:
            CatchUpCard(sparks: missed, total: catchUpTotal ?? missed.count) { updated in replaceRecent(updated) }
        case .followup:
            if let followup { followupCard(followup) }
        case .proWeek:
            if let proWeek { proWeekCard(proWeek) }
        case .crowCollection:
            if let crowCollection {
                CrowCollectionCard(collection: crowCollection, onOpen: {
                    Analytics.track(.secondaryCardAction(kind: "crow_collection", action: "opened"))
                    crowCollectionSheet = [crowCollection]
                }, onClose: {
                    Analytics.track(.secondaryCardAction(kind: "crow_collection", action: "dismissed"))
                    withAnimation { self.crowCollection = nil }
                })
            }
        case .yearInHooks:
            if let yearInHooks {
                YearInHooksCard(year: yearInHooks.year, onOpen: {
                    Analytics.track(.secondaryCardAction(kind: "year_in_hooks", action: "opened"))
                    isShowingYear = true
                }, onClose: {
                    Analytics.track(.secondaryCardAction(kind: "year_in_hooks", action: "dismissed"))
                    withAnimation { self.yearInHooks = nil }
                })
            }
        case .craft:
            if let craftLesson {
                CraftLessonCard(lesson: craftLesson, onOpen: {
                    Analytics.track(.secondaryCardAction(kind: "craft", action: "opened"))
                    craftSheet = craftLesson
                }, onClose: {
                    Analytics.track(.secondaryCardAction(kind: "craft", action: "dismissed"))
                    withAnimation { self.craftLesson = nil }
                })
            }
        case .weekly:
            if let weekly { weeklyCard(weekly) }
        case .bridge:
            bridgeCard
        case .widget:
            WidgetInviteCard {
                Analytics.track(.secondaryCardAction(kind: "widget", action: "dismissed"))
                withAnimation { widgetInviteDone = true }
            }
        case .taste:
            TasteEchoCard(terms: taste) { action in
                Analytics.track(.secondaryCardAction(kind: "taste", action: action))
                withAnimation { taste = [] }
            }
        }
    }

    func followupCard(_ followup: IdeaFollowup) -> some View {
        FollowupCard(followup: followup, onAnswer: { answer in
            try await api.answerFollowup(id: followup.id, answer: answer)
        }, onNote: { note, reason in
            try await api.annotateFollowup(id: followup.id, note: note, reason: reason)
        }, onFinish: {
            withAnimation { self.followup = nil }
        })
        .id(followup.id)
    }

    func weeklyCard(_ weekly: WeeklySummary) -> some View {
        WeeklySummaryCard(summary: weekly, onOpenSpark: { id in path.append(SparkRoute.detail(id)) },
                          onOpenPlanner: { id in path.append(SparkRoute.planner(id, entry: "weekly")) },
                          onChosen: { id in
                              weeklyChosenThisVisit = true
                              self.weekly?.chosenSparkID = id
                          })
            .id(weekly.id)
    }

    // MARK: Pro cierra el ciclo

    /// La tarjeta del día de Pro que toca, si no se mostró. Se marca vista al aparecer: no vuelve en otra visita.
    func loadProWeek() {
        guard FeatureFlag.proCloseLoop.isEnabled, appModel.isPro, secondaryShown != .proWeek else { return }
        proWeek = ProFirstWeek.card(for: ProFirstWeek.state, used: ProFirstWeek.used)
    }

    func proWeekCard(_ card: ProFirstWeek.Card) -> some View {
        let kind = "pro_week_\(card.stage.rawValue)"
        return ProWeekCard(card: card, onOpen: proWeekAction(card.use).map { action in
            {
                Analytics.track(.secondaryCardAction(kind: kind, action: "opened_\(card.use.rawValue)"))
                withAnimation { proWeek = nil }
                action()
            }
        }, onClose: {
            Analytics.track(.secondaryCardAction(kind: kind, action: "dismissed"))
            withAnimation { proWeek = nil }
        })
        .id(card)
    }

    /// Adónde lleva cada uso. nil si no hay adónde ir: el gancho extra se pide ahí mismo, y el plan necesita un
    /// gancho guardado.
    private func proWeekAction(_ use: ProFirstWeek.Use) -> (() -> Void)? {
        switch use {
        case .planner:
            let todays = (today?.spark.map { [$0] } ?? []) + (today?.extras ?? [])
            guard let saved = (todays + recent).first(where: { $0.status == .saved }) else { return nil }
            return { path.append(SparkRoute.planner(saved.id, entry: "pro_week")) }
        case .projects, .stuck:
            return { appModel.selectedTab = .projects }
        case .pick:
            return { appModel.selectedTab = .vault }
        case .distill:
            return { appModel.presentCapture(entry: "pro_week") }
        case .imports:
            guard FeatureFlag.importNotes.isEnabled else { return nil }
            return { appModel.presentImport() }
        case .extra:
            return nil
        }
    }

    // MARK: Lo que juntó el cuervo

    /// Una vez por mes; la que se mostró en esta visita queda hasta que se cierra.
    var showsCrowCollection: Bool {
        guard FeatureFlag.crowCollection.isEnabled, let crowCollection else { return false }
        return crowCollectionMonth != crowCollection.id || secondaryShown == .crowCollection
    }

    func loadCrowCollection() async {
        guard FeatureFlag.crowCollection.isEnabled, crowCollectionSheet == nil else { return }
        // Solo la del mes, que es la que se puede guardar; las pasadas quedan en la Colección.
        let loaded = ((try? await api.crowCollections()) ?? []).first { $0.isOpen() }
        // Ya vista este mes: no hace falta tenerla (la Colección la pide aparte).
        crowCollection = loaded?.id == crowCollectionMonth && secondaryShown != .crowCollection ? nil : loaded
    }

    // MARK: Tu año en ganchos

    /// Del 15 de diciembre al 31 de enero, una vez por año, y solo con tres ganchos guardados o más.
    var showsYearInHooks: Bool {
        guard FeatureFlag.yearInHooks.isEnabled, let yearInHooks, yearInHooks.hasEnough else { return false }
        return yearInHooksShown != yearInHooks.year || secondaryShown == .yearInHooks
    }

    func loadYearInHooks() async {
        let year = YearInHooks.year(for: .now)
        guard FeatureFlag.yearInHooks.isEnabled, YearInHooks.isSeason(.now), yearInHooksShown != year || secondaryShown == .yearInHooks,
              !isShowingYear else { return }
        yearInHooks = try? await api.yearInHooks(year: year)
    }

    // MARK: Widget (G6)

    /// Después del tercer gancho guardado, una sola vez, y solo si todavía no tiene un widget de Lumbre.
    func showsWidgetInvite(_ today: TodayState) -> Bool {
        guard FeatureFlag.widgetInvite.isEnabled, !widgetInviteDone, hasWidget == false else { return false }
        let todays = (today.spark.map { [$0] } ?? []) + today.extras
        let saved = Set((recent + todays).filter { $0.status == .saved }.map(\.id))
        return saved.count >= 3
    }

    func loadHasWidget() async {
        guard FeatureFlag.widgetInvite.isEnabled, !widgetInviteDone else { return }
        let count: Int? = await withCheckedContinuation { continuation in
            WidgetCenter.shared.getCurrentConfigurations { result in
                continuation.resume(returning: (try? result.get())?.count)
            }
        }
        hasWidget = count.map { $0 > 0 }
    }

    // MARK: Tu gusto (P11)

    static var currentMonth: String {
        let parts = Calendar.current.dateComponents([.year, .month], from: .now)
        return "\(parts.year ?? 0)-\(parts.month ?? 0)"
    }

    /// Una vez por mes; la que se mostró en esta visita queda hasta que se cierra.
    var showsTaste: Bool {
        guard FeatureFlag.tasteEcho.isEnabled, !taste.isEmpty else { return false }
        return tasteEchoMonth != Self.currentMonth || secondaryShown == .taste
    }

    func loadTaste() async {
        guard FeatureFlag.tasteEcho.isEnabled, tasteEchoMonth != Self.currentMonth else { return }
        taste = (try? await api.tasteEcho()) ?? []
    }
}

/// G6: el gancho del día en la pantalla de inicio. El cuervo con el ojo en tinta: el rosa es del gancho.
struct WidgetInviteCard: View {
    let onClose: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: Space.s3) {
            CrowPose(eyeLit: false)
                .frame(width: 52)
                .padding(.top, Space.s1)
            VStack(alignment: .leading, spacing: Space.s3) {
                Text("Tu gancho, en la pantalla de inicio")
                    .lumbreSectionTitle()
                    .foregroundStyle(Palette.ink)
                    .accessibilityAddTraits(.isHeader)
                Text("Mantené apretada la pantalla de inicio, tocá Editar y después Agregar widget. Buscá Lumbre: el gancho del día te espera ahí.")
                    .font(.footnote)
                    .foregroundStyle(Palette.inkMuted)
                    .fixedSize(horizontal: false, vertical: true)
                Button("Entendido", action: onClose)
                    .buttonStyle(.lumbre(.secondary))
            }
        }
        .padding(Space.s4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.surface, in: RoundedRectangle(cornerRadius: Radius.md, style: .continuous))
        .accessibilityElement(children: .contain)
    }
}

/// P11: lo que más se repite en lo que te gustó al guardar, de vuelta. Sin IA: es un conteo. Lo que contestes puede
/// volverse un principio.
struct TasteEchoCard: View {
    let terms: [TasteTerm]
    /// `dismissed` u `opened` (abrió los principios).
    let onClose: (String) -> Void

    @State private var answer = ""
    @State private var isWriting = false
    @FocusState private var focused: Bool

    var body: some View {
        if let first = terms.first {
            VStack(alignment: .leading, spacing: Space.s3) {
                HStack(alignment: .firstTextBaseline, spacing: Space.s2) {
                    BrandIcon(.feather)
                        .foregroundStyle(Palette.ink)
                        .accessibilityHidden(true)
                    Text("Tu gusto")
                        .lumbreSectionTitle()
                        .foregroundStyle(Palette.ink)
                        .accessibilityAddTraits(.isHeader)
                }
                Text("«\(first.term)» apareció \(first.mentions) veces en lo que te gustó al guardar.")
                    .font(.subheadline)
                    .foregroundStyle(Palette.ink)
                    .fixedSize(horizontal: false, vertical: true)
                if let second = terms.dropFirst().first {
                    Text("También «\(second.term)», \(second.mentions) veces.")
                        .font(.footnote)
                        .foregroundStyle(Palette.inkMuted)
                }
                VStack(alignment: .leading, spacing: Space.s1) {
                    QuillMark()
                    TextField(String(localized: "¿Qué te llama de eso?"), text: $answer, axis: .vertical)
                        .lineLimit(1...3)
                        .focused($focused)
                        .padding(Space.s3)
                        .background(Palette.surfaceAlt, in: RoundedRectangle(cornerRadius: LumbreButtonStyle.brandRadius, style: .continuous))
                        .submitLabel(.done)
                        .onChange(of: answer) { _, value in
                            // Una sola frase: Enter cierra el teclado en vez de saltar de línea.
                            var clean = value
                            if clean.contains(where: \.isNewline) {
                                clean.removeAll(where: \.isNewline)
                                focused = false
                            }
                            if clean.count > PrinciplesEditor.maxLength { clean = String(clean.prefix(PrinciplesEditor.maxLength)) }
                            if clean != value { answer = clean }
                        }
                        .accessibilityHint(Text("Opcional. Lo podés guardar como principio."))
                }
                HStack(spacing: Space.s3) {
                    Button("Ahora no") { onClose("dismissed") }
                        .buttonStyle(.lumbre(.ghost, fullWidth: true))
                    Button("Hacerlo principio") {
                        focused = false
                        isWriting = true
                    }
                    .buttonStyle(.lumbre(.secondary, fullWidth: true))
                    .disabled(answer.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .padding(Space.s4)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Palette.surface, in: RoundedRectangle(cornerRadius: Radius.md, style: .continuous))
            .accessibilityElement(children: .contain)
            .sheet(isPresented: $isWriting, onDismiss: { onClose("opened") }) {
                NavigationStack {
                    PrinciplesEditor(source: "taste", onCancel: { isWriting = false },
                                     candidate: answer.trimmingCharacters(in: .whitespacesAndNewlines))
                }
            }
        }
    }
}
