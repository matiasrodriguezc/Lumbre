import LumbreCore
import LumbreDesign
import SwiftUI

/// Volver sin culpa (paso 96, flag `return_no_guilt`): las diarias de días anteriores que no se abrieron, hasta 3,
/// en un repaso rápido. Cada una muestra el título y los dos hallazgos; se guarda o se deja pasar sin abrirla,
/// y tocarla abre la chispa entera. Ningún texto habla de días perdidos.
struct CatchUpCard: View {
    @Environment(\.api) private var api
    @Environment(AppModel.self) private var appModel

    /// Las que quedan por repasar, de la más nueva a la más vieja (como mucho 3).
    let sparks: [Spark]
    /// Cuántas tenía el repaso al aparecer: con 3 y una ya repasada, la actual es "2 de 3".
    let total: Int
    /// Después de guardar o dejar pasar, para que Hoy la saque del repaso y la muestre en Anteriores.
    let onChange: (Spark) -> Void

    @State private var busyAction: Action?
    @State private var errorText: String?
    @State private var tracked = false

    private enum Action { case save, skip }

    var body: some View {
        if let spark = sparks.first {
            let total = max(total, sparks.count)
            let position = total - sparks.count + 1
            VStack(alignment: .leading, spacing: Space.s3) {
                HStack(alignment: .firstTextBaseline) {
                    Text("Ganchos sin abrir")
                        .lumbreSectionTitle()
                        .foregroundStyle(Palette.ink)
                        .accessibilityAddTraits(.isHeader)
                    Spacer(minLength: Space.s2)
                    if total > 1 {
                        Text("\(position) de \(total)")
                            .font(.footnote.weight(.medium).monospacedDigit())
                            .foregroundStyle(Palette.inkMuted)
                    }
                }
                Text("Repasalos rápido: guardá el que te sirva y dejá pasar el resto.")
                    .font(.footnote)
                    .foregroundStyle(Palette.inkMuted)
                    .fixedSize(horizontal: false, vertical: true)

                NavigationLink(value: SparkRoute.detail(spark.id)) {
                    summary(spark)
                }
                .buttonStyle(.plain)
                .simultaneousGesture(TapGesture().onEnded {
                    Analytics.track(.catchUpAction(action: "opened", position: position))
                })
                .accessibilityHint(Text("Abre el gancho entero"))

                HStack(spacing: Space.s3) {
                    Button {
                        perform(.skip, spark: spark, position: position)
                    } label: {
                        label("Dejar pasar", busy: busyAction == .skip)
                    }
                    .buttonStyle(.lumbre(.secondary, fullWidth: true))
                    .lumbreBusy(busyAction == .skip)

                    Button {
                        perform(.save, spark: spark, position: position)
                    } label: {
                        label("Guardar", busy: busyAction == .save)
                    }
                    // Con una sola tarjeta secundaria, el único negro de Hoy es el gancho.
                    .buttonStyle(.lumbre(FeatureFlag.oneSecondaryCard.isEnabled ? .secondary : .primary, fullWidth: true))
                    .lumbreBusy(busyAction == .save)
                }
                .disabled(busyAction != nil)

                if let errorText {
                    ActionNotice(text: "\(errorText)", symbol: "exclamationmark.triangle.fill", color: Palette.danger)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .onAppear {
                guard !tracked else { return }
                tracked = true
                Analytics.track(.catchUpShown(count: sparks.count))
            }
        }
    }

    /// El título y los dos hallazgos, sin la explicación: lo justo para decidir rápido.
    private func summary(_ spark: Spark) -> some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            Text(spark.title)
                .font(.title3.weight(.semibold))
                .foregroundStyle(Palette.ink)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
            side(spark.conceptA)
            side(spark.conceptB)
            HStack(spacing: Space.s1) {
                Text("Ver el gancho entero")
                BrandIcon(.forward, scale: 0.8)
                    .accessibilityHidden(true)
            }
            .font(.footnote.weight(.semibold))
            .foregroundStyle(Palette.inkMuted)
            .padding(.top, Space.s1)
        }
        .padding(Space.s4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.surface, in: RoundedRectangle(cornerRadius: Radius.md, style: .continuous))
        .contentShape(RoundedRectangle(cornerRadius: Radius.md, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    private func side(_ concept: Concept) -> some View {
        Label {
            Text(concept.title)
                .font(.callout)
                .foregroundStyle(Palette.ink)
                .fixedSize(horizontal: false, vertical: true)
        } icon: {
            Image(systemName: concept.categorySymbol)
                .foregroundStyle(Palette.inkMuted)
                .frame(width: 28)
                .accessibilityLabel(Text(concept.categoryName))
        }
    }

    private func label(_ title: LocalizedStringKey, busy: Bool) -> some View {
        HStack(spacing: Space.s2) {
            if busy { CrowLoader(width: 24).accessibilityLabel(Text("Cargando")) }
            Text(title)
        }
    }

    /// Dejar pasar la marca como vista (sin "No me sirve"); guardar la deja en la colección como cualquier chispa.
    private func perform(_ action: Action, spark: Spark, position: Int) {
        guard busyAction == nil else { return }
        busyAction = action
        errorText = nil
        Task {
            defer { busyAction = nil }
            do {
                var updated = spark
                switch action {
                case .skip:
                    try await api.revealSpark(id: spark.id)
                    updated.status = .revealed
                case .save:
                    try await api.saveSpark(id: spark.id, projectID: nil)
                    ReviewPrompt.sparkSaved()
                    updated.status = .saved
                    updated.projectID = nil
                    updated.projectName = nil
                }
                Analytics.track(.catchUpAction(action: action == .save ? "saved" : "skipped", position: position))
                withAnimation(.snappy) { onChange(updated) }
                appModel.dataChanged()
            } catch {
                errorText = error.localizedDescription
            }
        }
    }
}
