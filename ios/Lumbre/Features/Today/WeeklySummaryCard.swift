import LumbreCore
import LumbreDesign
import SwiftUI

/// Resumen semanal (paso 102, flag `weekly_summary`): la chispa que conviene seguir esta semana, con sus razones y
/// sin puntajes. "Comparar" abre las cuatro preguntas del oficio para cada chispa guardada de la semana.
/// Llega el domingo y se ve en Hoy hasta el sábado.
struct WeeklySummaryCard: View {
    let summary: WeeklySummary
    /// Abre una chispa en el `NavigationStack` de Hoy.
    let onOpenSpark: (Spark.ID) -> Void

    @State private var isComparing = false
    @State private var tracked = false

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            HStack(alignment: .firstTextBaseline, spacing: Space.s2) {
                BrandIcon(.leaf, system: "calendar")
                    .foregroundStyle(Palette.ink)
                    .accessibilityHidden(true)
                Text("Tu semana")
                    .lumbreSectionTitle()
                    .foregroundStyle(Palette.ink)
                    .accessibilityAddTraits(.isHeader)
            }
            Text("Guardaste \(summary.sparks.count) ganchos. El que conviene seguir esta semana:")
                .font(.footnote)
                .foregroundStyle(Palette.inkMuted)
                .fixedSize(horizontal: false, vertical: true)

            if let recommended = summary.recommended {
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
                        BrandIcon(.forward, system: "chevron.right", scale: 0.8)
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

            VStack(alignment: .leading, spacing: Space.s2) {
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

            Button {
                Analytics.track(.weeklySummaryOpened(sparks: summary.sparks.count))
                isComparing = true
            } label: {
                Text("Comparar los \(summary.sparks.count) ganchos")
            }
            .buttonStyle(.lumbre(.secondary, fullWidth: true))
        }
        .padding(Space.s4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.surface, in: RoundedRectangle(cornerRadius: Radius.md, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: Radius.md, style: .continuous).strokeBorder(Palette.border, lineWidth: 1))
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
            ToolbarItem(placement: .confirmationAction) {
                Button("Listo") { dismiss() }
            }
            .withoutGlass()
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
                    BrandIcon(.forward, system: "chevron.right", scale: 0.8)
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Palette.inkMuted)
                        .accessibilityHidden(true)
                }
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityHint(Text("Abre el gancho"))

            answer("¿Hay insight o es una observación?", item.insight)
            answer("¿Es una idea o una ejecución?", item.idea)
            answer("¿Da para muchas piezas?", item.pieces)
            answer("¿Se distingue de lo que ya existe?", item.distinct)
        }
        .padding(Space.s4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.surface, in: RoundedRectangle(cornerRadius: Radius.md, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: Radius.md, style: .continuous).strokeBorder(Palette.border, lineWidth: 1))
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
/// Sin culpa: cualquier respuesta vale, y "Todavía no" no reta.
struct FollowupCard: View {
    let followup: IdeaFollowup
    /// Responde; la tarjeta muestra "Anotado" y después Hoy la saca.
    let onAnswer: (FollowupAnswer) async throws -> Void

    @State private var busy: FollowupAnswer?
    @State private var answered: FollowupAnswer?
    @State private var errorText: String?
    @State private var tracked = false
    @Environment(\.crowMotion) private var crowMotion

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            HStack(alignment: .firstTextBaseline, spacing: Space.s2) {
                BrandIcon(.hook, system: "checkmark.circle")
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

            if answered == .done && crowMotion {
                // ¡Picó!: el gancho sale del tronco con un tirón (paso 95e; Bluff et al. 2010).
                HStack(spacing: Space.s3) {
                    HookPull().frame(width: 120)
                    Text("¡Picó!")
                        .lumbreDisplay(.title2)
                        .foregroundStyle(Palette.ink)
                }
                .accessibilityElement(children: .combine)
            }
            if let answered {
                Text(answered == .notYet && followup.attempt == 1
                     ? String(localized: "Anotado. Te volvemos a preguntar en dos semanas.")
                     : String(localized: "Anotado."))
                    .font(.footnote)
                    .foregroundStyle(Palette.inkMuted)
            } else {
                VStack(spacing: Space.s3) {
                    Button {
                        answer(.done)
                    } label: {
                        label("Sí, hice algo", for: .done)
                    }
                    .buttonStyle(.lumbre(.primary, fullWidth: true))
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
        .overlay(RoundedRectangle(cornerRadius: Radius.md, style: .continuous).strokeBorder(Palette.border, lineWidth: 1))
        .accessibilityElement(children: .contain)
        .onAppear {
            guard !tracked else { return }
            tracked = true
            Analytics.track(.ideaFollowupShown(attempt: followup.attempt))
        }
    }

    @ViewBuilder
    private func label(_ text: LocalizedStringKey, for answer: FollowupAnswer) -> some View {
        if busy == answer {
            CrowLoader(width: 28)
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
            } catch {
                errorText = ErrorContent(error).message
            }
        }
    }
}
