import LumbreCore
import LumbreDesign
import SwiftUI

/// Resumen semanal (paso 102, flag `weekly_summary`): la chispa que conviene seguir esta semana, con sus razones y
/// sin puntajes. "Comparar" abre las cuatro preguntas del oficio para cada chispa guardada de la semana.
/// Llega el domingo y se ve en Hoy hasta el sábado.
///
/// Con `weekly_choice_first` (auditoría P7), primero el instinto y después la crítica: pregunta "¿Con cuál seguirías
/// vos?" y recién con la elección muestra lo que piensa Lumbre. "Sigo con este" pone en la mira el proyecto del gancho
/// o, si no tiene, abre su planificador. A las 3 semanas elegidas pide los principios propios (P9).
struct WeeklySummaryCard: View {
    let summary: WeeklySummary
    /// Abre una chispa en el `NavigationStack` de Hoy.
    let onOpenSpark: (Spark.ID) -> Void
    /// "Sigo con este" con un gancho sin proyecto.
    var onOpenPlanner: (Spark.ID) -> Void = { _ in }
    /// La persona eligió (Hoy deja la tarjeta en esta visita).
    var onChosen: (Spark.ID) -> Void = { _ in }

    @Environment(\.api) private var api
    @Environment(AppModel.self) private var appModel
    @State private var isComparing = false
    @State private var tracked = false
    @State private var chosenID: Spark.ID?
    @State private var choosing: Spark.ID?
    /// Cuántas semanas eligió en total (lo devuelve el servidor al elegir).
    @State private var choices = 0
    @State private var isFollowing = false
    @State private var errorText: String?
    @State private var isWritingPrinciples = false
    @State private var principlesClosed = false

    init(summary: WeeklySummary, onOpenSpark: @escaping (Spark.ID) -> Void, onOpenPlanner: @escaping (Spark.ID) -> Void = { _ in },
         onChosen: @escaping (Spark.ID) -> Void = { _ in }) {
        self.summary = summary
        self.onOpenSpark = onOpenSpark
        self.onOpenPlanner = onOpenPlanner
        self.onChosen = onChosen
        _chosenID = State(initialValue: summary.chosenSparkID)
    }

    private var choiceFirst: Bool { FeatureFlag.weeklyChoiceFirst.isEnabled }
    private var chosen: WeeklySummary.Item? { chosenID.flatMap { id in summary.sparks.first { $0.sparkID == id } } }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            HStack(alignment: .firstTextBaseline, spacing: Space.s2) {
                BrandIcon(.leaf)
                    .foregroundStyle(Palette.ink)
                    .accessibilityHidden(true)
                Text("Tu semana")
                    .lumbreSectionTitle()
                    .foregroundStyle(Palette.ink)
                    .accessibilityAddTraits(.isHeader)
            }
            if !choiceFirst {
                recommendation(intro: String(localized: "Guardaste \(summary.sparks.count) ganchos. El que conviene seguir esta semana:"))
                compareButton
            } else if let chosen {
                chosenView(chosen)
            } else {
                choiceList
            }
            if let errorText {
                ActionNotice(text: "\(errorText)", symbol: "exclamationmark.triangle.fill", color: Palette.danger)
            }
        }
        .padding(Space.s4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.surface, in: RoundedRectangle(cornerRadius: Radius.md, style: .continuous))
        .accessibilityElement(children: .contain)
        .onAppear {
            guard !tracked else { return }
            tracked = true
            Analytics.track(.weeklySummaryShown(sparks: summary.sparks.count))
        }
        .sheet(isPresented: $isComparing) {
            NavigationStack {
                WeeklySummaryView(summary: summary) { id in
                    isComparing = false
                    Analytics.track(.weeklySummarySparkOpened(recommended: id == summary.recommendation.sparkID))
                    onOpenSpark(id)
                }
            }
        }
        .sheet(isPresented: $isWritingPrinciples, onDismiss: { principlesClosed = true }) {
            NavigationStack {
                PrinciplesEditor(source: "weekly", onCancel: { isWritingPrinciples = false })
            }
        }
    }

    // MARK: Primero el instinto

    private var choiceList: some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            Text("Guardaste \(summary.sparks.count) ganchos esta semana. ¿Con cuál seguirías vos?")
                .font(.subheadline)
                .foregroundStyle(Palette.ink)
                .fixedSize(horizontal: false, vertical: true)
            VStack(spacing: 0) {
                ForEach(summary.sparks) { item in
                    Button {
                        choose(item)
                    } label: {
                        HStack(spacing: Space.s3) {
                            Text(item.title)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(Palette.ink)
                                .multilineTextAlignment(.leading)
                            Spacer(minLength: 0)
                            if choosing == item.sparkID {
                                CrowLoader(width: 24).accessibilityLabel(Text("Cargando"))
                            } else {
                                BrandIcon(.sprig, scale: 0.8)
                                    .foregroundStyle(Palette.inkMuted)
                                    .accessibilityHidden(true)
                            }
                        }
                        .padding(.vertical, Space.s2)
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityHint(Text("Elige este gancho para seguir"))
                }
            }
            .disabled(choosing != nil)
            Text("Elegí antes de ver lo que piensa Lumbre.")
                .font(.footnote)
                .foregroundStyle(Palette.inkMuted)
        }
    }

    // MARK: Después, la crítica

    @ViewBuilder
    private func chosenView(_ chosen: WeeklySummary.Item) -> some View {
        VStack(alignment: .leading, spacing: Space.s1) {
            Text("Seguís con")
                .font(.footnote)
                .foregroundStyle(Palette.inkMuted)
            Text(chosen.title)
                .font(.headline)
                .foregroundStyle(Palette.ink)
                .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
        Button {
            follow(chosen)
        } label: {
            if isFollowing { CrowLoader(width: 24).accessibilityLabel(Text("Cargando")) } else { Text("Sigo con este") }
        }
        .buttonStyle(.lumbre(.secondary, fullWidth: true))
        .lumbreBusy(isFollowing)

        let same = chosen.sparkID == summary.recommendation.sparkID
        recommendation(intro: same ? String(localized: "Lumbre también eligió este:")
                       : String(localized: "Lumbre hubiera elegido «\(summary.recommended?.title ?? "")»:"),
                       showsTitle: false)
        compareButton
        if asksPrinciples { principlesInvite }
    }

    private func recommendation(intro: String, showsTitle: Bool = true) -> some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            Text(intro)
                .font(.footnote)
                .foregroundStyle(Palette.inkMuted)
                .fixedSize(horizontal: false, vertical: true)
            if showsTitle, let recommended = summary.recommended {
                Button {
                    Analytics.track(.weeklySummarySparkOpened(recommended: true))
                    onOpenSpark(recommended.sparkID)
                } label: {
                    HStack(spacing: Space.s3) {
                        Text(recommended.title)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Palette.ink)
                            .multilineTextAlignment(.leading)
                        Spacer(minLength: 0)
                        BrandIcon(.forward, scale: 0.8)
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(Palette.inkMuted)
                            .accessibilityHidden(true)
                    }
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityHint(Text("Abre el gancho"))
            }
            ForEach(summary.recommendation.reasons, id: \.self) { reason in
                HStack(alignment: .firstTextBaseline, spacing: Space.s2) {
                    Text(verbatim: "·")
                        .foregroundStyle(Palette.inkMuted)
                        .accessibilityHidden(true)
                    Text(reason)
                        .font(.footnote)
                        .foregroundStyle(Palette.ink)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    private var compareButton: some View {
        Button {
            Analytics.track(.weeklySummaryOpened(sparks: summary.sparks.count))
            isComparing = true
        } label: {
            Text("Comparar los \(summary.sparks.count) ganchos")
        }
        .buttonStyle(.lumbre(choiceFirst ? .ghost : .secondary, fullWidth: true))
    }

    // MARK: Principios (P9)

    private var asksPrinciples: Bool {
        guard FeatureFlag.ownPrinciples.isEnabled, !principlesClosed, choices >= 3, let profile = appModel.profile else { return false }
        return profile.principles.isEmpty && !profile.principlesAsked
    }

    private var principlesInvite: some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            Text("Ya elegiste tres semanas")
                .lumbreSectionTitle()
                .foregroundStyle(Palette.ink)
                .accessibilityAddTraits(.isHeader)
            Text("¿Qué tienen en común los que elegís? Escribilo en dos o tres principios y el planificador los va a usar para preguntarte.")
                .font(.footnote)
                .foregroundStyle(Palette.inkMuted)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: Space.s3) {
                Button("Ahora no") { dismissPrinciples() }
                    .buttonStyle(.lumbre(.ghost, fullWidth: true))
                Button("Escribirlos") {
                    Analytics.track(.principlesPromptShown(plannedIdeas: 0))
                    isWritingPrinciples = true
                }
                .buttonStyle(.lumbre(.secondary, fullWidth: true))
            }
        }
        .padding(.top, Space.s2)
    }

    // MARK: Acciones

    private func choose(_ item: WeeklySummary.Item) {
        guard choosing == nil else { return }
        choosing = item.sparkID
        errorText = nil
        Task {
            defer { choosing = nil }
            do {
                choices = try await api.chooseWeeklySpark(summaryID: summary.id, sparkID: item.sparkID)
                withAnimation(.snappy) { chosenID = item.sparkID }
                onChosen(item.sparkID)
                AccessibilityNotification.Announcement(String(localized: "Seguís con \(item.title)")).post()
            } catch {
                errorText = ErrorContent(error).message
            }
        }
    }

    /// Con un proyecto con problema, lo pone en la mira; si no, abre el planificador de ese gancho.
    private func follow(_ item: WeeklySummary.Item) {
        isFollowing = true
        errorText = nil
        Task {
            defer { isFollowing = false }
            do {
                let spark = try await api.spark(id: item.sparkID)
                var project: Project?
                if FeatureFlag.projectAim.isEnabled, let projectID = spark.projectID {
                    project = try await api.projects().first { $0.id == projectID && $0.hasProblem }
                }
                if let project {
                    if !project.isAimed {
                        try await api.setProjectAim(project.id)
                        Analytics.track(.projectAimChanged(aimed: true, context: "weekly"))
                        appModel.dataChanged()
                    }
                    appModel.showToast(String(localized: "«\(project.name)» queda en la mira. Los próximos ganchos apuntan ahí."), art: .projectTool)
                    Analytics.track(.secondaryCardAction(kind: "weekly", action: "aimed"))
                } else {
                    Analytics.track(.secondaryCardAction(kind: "weekly", action: "planner"))
                    onOpenPlanner(item.sparkID)
                }
            } catch {
                errorText = ErrorContent(error).message
            }
        }
    }

    private func dismissPrinciples() {
        Analytics.track(.principlesDismissed(plannedIdeas: 0))
        withAnimation { principlesClosed = true }
        Task {
            if let profile = try? await api.updateProfile(ProfileUpdate(markPrinciplesAsked: true)) {
                appModel.setProfile(profile)
            }
        }
    }
}

/// Las chispas de la semana con las cuatro preguntas del oficio. La recomendada va primero.
struct WeeklySummaryView: View {
    let summary: WeeklySummary
    let onOpenSpark: (Spark.ID) -> Void

    @Environment(\.dismiss) private var dismiss

    private var ordered: [WeeklySummary.Item] {
        summary.sparks.filter { $0.sparkID == summary.recommendation.sparkID } + summary.sparks.filter { $0.sparkID != summary.recommendation.sparkID }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s4) {
                Text("Cuatro preguntas del oficio para cada gancho que guardaste. Sin puntajes: la decisión es tuya.")
                    .font(.footnote)
                    .foregroundStyle(Palette.inkMuted)
                    .fixedSize(horizontal: false, vertical: true)
                ForEach(ordered) { item in
                    itemCard(item)
                }
            }
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s8)
        }
        .neuralBackground()
        .navigationTitle("Tu semana")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            SheetCloseToolbarItem { dismiss() }
        }
    }

    private func itemCard(_ item: WeeklySummary.Item) -> some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            if item.sparkID == summary.recommendation.sparkID {
                Text("El que conviene seguir")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Palette.inkMuted)
            }
            Button {
                onOpenSpark(item.sparkID)
            } label: {
                HStack(spacing: Space.s3) {
                    Text(item.title)
                        .font(.headline)
                        .foregroundStyle(Palette.ink)
                        .multilineTextAlignment(.leading)
                    Spacer(minLength: 0)
                    BrandIcon(.forward, scale: 0.8)
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Palette.inkMuted)
                        .accessibilityHidden(true)
                }
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityHint(Text("Abre el gancho"))

            answer("¿Revela algo nuevo o es solo una observación?", item.insight)
            answer("¿Es una idea o una ejecución?", item.idea)
            answer("¿Da para muchas piezas?", item.pieces)
            answer("¿Se distingue de lo que ya existe?", item.distinct)
        }
        .padding(Space.s4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.surface, in: RoundedRectangle(cornerRadius: Radius.md, style: .continuous))
    }

    private func answer(_ question: LocalizedStringKey, _ text: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(question)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Palette.ink)
            Text(text)
                .font(.footnote)
                .foregroundStyle(Palette.inkMuted)
                .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
    }
}

/// Seguimiento de una idea con plan (paso 102): "¿hiciste algo con esto?" a los 7 y a los 21 días.
/// Sin culpa: cualquier respuesta vale, y "Todavía no" no reta. Con `followup_notes` (auditoría P8), después de
/// "Sí, hice algo" pregunta "¿Qué pasó?" y después de "La dejo", "¿Por qué?". Las dos son opcionales.
struct FollowupCard: View {
    let followup: IdeaFollowup
    /// Responde; la tarjeta muestra "Anotado" y después Hoy la saca.
    let onAnswer: (FollowupAnswer) async throws -> Void
    /// Guarda lo que pasó o por qué la deja. Sin esto, la tarjeta no pregunta.
    var onNote: ((String?, FollowupReason?) async throws -> Void)?
    /// La tarjeta terminó: Hoy la saca.
    var onFinish: () -> Void = {}

    @State private var busy: FollowupAnswer?
    @State private var answered: FollowupAnswer?
    @State private var errorText: String?
    @State private var tracked = false
    @State private var note = ""
    @State private var reason: FollowupReason?
    @State private var isSavingNote = false
    /// Ya anotó (o dijo "Ahora no"): queda "Anotado." un momento.
    @State private var noteDone = false
    @FocusState private var noteFocused: Bool

    private var asksNote: Bool { FeatureFlag.followupNotes.isEnabled && onNote != nil }
    /// Con una sola tarjeta secundaria en Hoy, el único negro es el gancho.
    private var answerVariant: LumbreButtonStyle.Variant { FeatureFlag.oneSecondaryCard.isEnabled ? .secondary : .primary }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            HStack(alignment: .firstTextBaseline, spacing: Space.s2) {
                BrandIcon(.hook)
                    .foregroundStyle(Palette.ink)
                    .accessibilityHidden(true)
                Text("Una pregunta rápida")
                    .lumbreSectionTitle()
                    .foregroundStyle(Palette.ink)
                    .accessibilityAddTraits(.isHeader)
            }
            Text("¿Hiciste algo con «\(followup.sparkTitle)»?")
                .font(.subheadline)
                .foregroundStyle(Palette.ink)
                .fixedSize(horizontal: false, vertical: true)

            if answered == .done {
                // ¡Picó!: el gancho sale del tronco con un tirón (paso 95e; Bluff et al. 2010).
                HStack(spacing: Space.s3) {
                    HookPull().frame(width: 120)
                    Text("¡Picó!")
                        .lumbreDisplay(.title2)
                        .foregroundStyle(Palette.ink)
                }
                .accessibilityElement(children: .combine)
                DoneShareButton(sparkTitle: followup.sparkTitle)
            }
            if let answered {
                if asksNote && answered.closesIdea && !noteDone {
                    noteForm(answered)
                } else {
                    Text(answered == .notYet && followup.attempt == 1
                         ? String(localized: "Anotado. Te volvemos a preguntar en dos semanas.")
                         : String(localized: "Anotado."))
                        .font(.footnote)
                        .foregroundStyle(Palette.inkMuted)
                }
            } else {
                VStack(spacing: Space.s3) {
                    Button {
                        answer(.done)
                    } label: {
                        label("Sí, hice algo", for: .done)
                    }
                    .buttonStyle(.lumbre(answerVariant, fullWidth: true))
                    HStack(spacing: Space.s3) {
                    Button {
                        answer(.notYet)
                    } label: {
                        label("Todavía no", for: .notYet)
                    }
                    .buttonStyle(.lumbre(.secondary, fullWidth: true))
                    Button {
                        answer(.dropped)
                    } label: {
                        label("La dejo", for: .dropped)
                    }
                    .buttonStyle(.lumbre(.secondary, fullWidth: true))
                    }
                }
                .disabled(busy != nil)
            }

            if let errorText {
                ActionNotice(text: "\(errorText)", symbol: "exclamationmark.triangle.fill", color: Palette.danger)
            }
        }
        .padding(Space.s4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.surface, in: RoundedRectangle(cornerRadius: Radius.md, style: .continuous))
        .accessibilityElement(children: .contain)
        .onAppear {
            guard !tracked else { return }
            tracked = true
            Analytics.track(.ideaFollowupShown(attempt: followup.attempt))
        }
    }

    // MARK: ¿Qué pasó? · ¿Por qué?

    @ViewBuilder
    private func noteForm(_ answered: FollowupAnswer) -> some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            Text(answered == .done ? "¿Qué pasó?" : "¿Por qué?")
                .lumbreSectionTitle()
                .foregroundStyle(Palette.ink)
                .accessibilityAddTraits(.isHeader)
            if answered == .dropped {
                WrapLayout(spacing: Space.s2) {
                    ForEach(FollowupReason.allCases) { option in
                        Button {
                            reason = reason == option ? nil : option
                        } label: {
                            LumbreChip(option.label, variant: reason == option ? .on : .select)
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(reason == option ? .isSelected : [])
                    }
                }
            }
            VStack(alignment: .leading, spacing: Space.s1) {
                QuillMark()
                TextField(answered == .done ? String(localized: "En una o dos líneas, si querés") : String(localized: "Si querés, contalo con tus palabras"),
                          text: $note, axis: .vertical)
                    .lineLimit(1...4)
                    .focused($noteFocused)
                    .padding(Space.s3)
                    .background(Palette.surfaceAlt, in: RoundedRectangle(cornerRadius: LumbreButtonStyle.brandRadius, style: .continuous))
                    .submitLabel(.done)
                    .onChange(of: note) { _, value in
                        // Enter cierra el teclado: los botones quedan a la vista.
                        var clean = value
                        if clean.contains(where: \.isNewline) {
                            clean.removeAll(where: \.isNewline)
                            noteFocused = false
                        }
                        if clean.count > FollowupNote.noteLimit { clean = String(clean.prefix(FollowupNote.noteLimit)) }
                        if clean != value { note = clean }
                    }
                    .accessibilityLabel(answered == .done ? Text("¿Qué pasó?") : Text("¿Por qué?"))
                    .accessibilityHint(Text("Opcional. Hasta 280 caracteres."))
            }
            Text("Lo vas a ver cuando escribas tus principios.")
                .font(.footnote)
                .foregroundStyle(Palette.inkMuted)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: Space.s3) {
                Button("Ahora no") { finishNote() }
                    .buttonStyle(.lumbre(.ghost, fullWidth: true))
                Button {
                    saveNote(answered)
                } label: {
                    if isSavingNote { CrowLoader(width: 24).accessibilityLabel(Text("Cargando")) } else { Text("Anotar") }
                }
                .buttonStyle(.lumbre(.secondary, fullWidth: true))
                .disabled(FollowupNote.clean(note) == nil && reason == nil)
            }
            .disabled(isSavingNote)
        }
    }

    private func saveNote(_ answered: FollowupAnswer) {
        guard let onNote else { return finishNote() }
        isSavingNote = true
        errorText = nil
        noteFocused = false
        Task {
            defer { isSavingNote = false }
            do {
                try await onNote(FollowupNote.clean(note), answered == .dropped ? reason : nil)
                finishNote()
            } catch {
                errorText = ErrorContent(error).message
            }
        }
    }

    private func finishNote() {
        noteFocused = false
        withAnimation { noteDone = true }
        AccessibilityNotification.Announcement(String(localized: "Anotado.")).post()
        Task {
            try? await Task.sleep(for: .seconds(2))
            onFinish()
        }
    }

    @ViewBuilder
    private func label(_ text: LocalizedStringKey, for answer: FollowupAnswer) -> some View {
        if busy == answer {
            CrowLoader(width: 28).accessibilityLabel(Text("Cargando"))
        } else {
            Text(text)
        }
    }

    private func answer(_ value: FollowupAnswer) {
        busy = value
        errorText = nil
        Task {
            defer { busy = nil }
            do {
                try await onAnswer(value)
                answered = value
                AccessibilityNotification.Announcement(String(localized: "Anotado.")).post()
                // Sin preguntas después, "Anotado" queda un momento y la tarjeta se va.
                if !(asksNote && value.closesIdea) {
                    try? await Task.sleep(for: .seconds(3))
                    onFinish()
                }
            } catch {
                errorText = ErrorContent(error).message
            }
        }
    }
}

extension FollowupReason {
    var label: String {
        switch self {
        case .noTime: String(localized: "No tuve tiempo")
        case .lostInterest: String(localized: "Se me pasaron las ganas")
        case .tooBig: String(localized: "Era muy grande")
        case .foundBetter: String(localized: "Apareció otra mejor")
        case .other: String(localized: "Otra cosa")
        }
    }
}

/// Fila que salta de línea cuando no entra (los motivos de "¿Por qué?").
struct WrapLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let rows = arrange(subviews, width: proposal.width ?? .infinity)
        let width = rows.map { row in row.map(\.width).reduce(0, +) + spacing * CGFloat(max(row.count - 1, 0)) }.max() ?? 0
        let height = rows.map { $0.map(\.height).max() ?? 0 }.reduce(0, +) + spacing * CGFloat(max(rows.count - 1, 0))
        return CGSize(width: proposal.width ?? width, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var index = 0
        var y = bounds.minY
        for row in arrange(subviews, width: bounds.width) {
            var x = bounds.minX
            let rowHeight = row.map(\.height).max() ?? 0
            for size in row {
                subviews[index].place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
                x += size.width + spacing
                index += 1
            }
            y += rowHeight + spacing
        }
    }

    private func arrange(_ subviews: Subviews, width: CGFloat) -> [[CGSize]] {
        var rows: [[CGSize]] = [[]]
        var x: CGFloat = 0
        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x > 0, x + size.width > width {
                rows.append([])
                x = 0
            }
            rows[rows.count - 1].append(size)
            x += size.width + spacing
        }
        return rows
    }
}
