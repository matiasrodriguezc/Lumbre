import LumbreCore
import LumbreDesign
import SwiftUI

/// Detalle de una chispa: la idea, los dos conceptos completos, dónde quedó guardada y las acciones.
struct SparkDetailView: View {
    let sparkID: Spark.ID

    @Environment(\.api) private var api
    @Environment(AppModel.self) private var appModel
    @Environment(\.dataVersion) private var dataVersion
    @State private var spark: Spark?
    @State private var loadError: Error?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s6) {
                if let loadError {
                    LoadErrorView(error: loadError) { Task { await load() } }
                } else if let spark {
                    content(spark)
                } else {
                    CrowLoadingScreen()
                }
            }
            .padding(.horizontal, Space.s4)
            .padding(.top, Space.s2)
            .padding(.bottom, Space.s8)
        }
        .neuralBackground()
        .navigationTitle("Gancho")
        .navigationBarTitleDisplayMode(.inline)
        .task(id: dataVersion) { await load() }
        .onAppear { Analytics.screen("spark_detail") }
    }

    @ViewBuilder
    private func content(_ spark: Spark) -> some View {
        // Si está guardada, dónde lo dicen las acciones; acá va la fecha o el descarte.
        if spark.status != .saved {
            Label {
                spark.statusLine
            } icon: {
                BrandIcon(spark.statusIcon, scale: 0.8)
            }
            .font(.footnote.weight(.medium))
            .foregroundStyle(Palette.inkMuted)
        }

        SparkCard(a: SparkSide(spark.conceptA), b: SparkSide(spark.conceptB), title: spark.title, explanation: spark.body) {
            SparkActions(spark: spark, showsExport: true) { self.spark = $0 }
        }

        if FeatureFlag.craftStory.isEnabled {
            // "Cómo se talló" reemplaza a "Los dos hallazgos": las mismas filas, con el oficio alrededor.
            CraftStorySection(spark: spark)
        } else {
            VStack(alignment: .leading, spacing: Space.s3) {
                Text("Los dos hallazgos")
                    .lumbreSectionTitle()
                    .foregroundStyle(Palette.ink)
                    .accessibilityAddTraits(.isHeader)
                VStack(spacing: 0) {
                    SparkConceptRow(concept: spark.conceptA)
                    SparkConceptRow(concept: spark.conceptB)
                }
            }
        }
    }

    private func load() async {
        do {
            var loaded = try await api.spark(id: sparkID)
            if loaded.isPending {
                // Abrir el detalle cuenta como verla: no vuelve a hacer el reveal en Hoy.
                try? await api.revealSpark(id: sparkID)
                loaded.status = .revealed
            }
            spark = loaded
            loadError = nil
        } catch {
            loadError = error
        }
    }
}

/// Un hallazgo del gancho, entero: la misma fila que en Colección (auditoría E1), con la idea completa y el principio
/// si lo hay. Toda la fila abre el hallazgo; la fuente y su link están en el detalle del hallazgo.
struct SparkConceptRow: View {
    let concept: Concept
    /// "Principio"; en "Cómo se talló", "Lo que tomó".
    var principleLabel: LocalizedStringKey = "Principio"

    @Environment(AppModel.self) private var appModel

    var body: some View {
        Button {
            Analytics.track(.conceptOpened(entry: "spark_detail"))
            appModel.open(.concept(concept.id))
        } label: {
            DiscoveryRow(title: concept.title, thesis: concept.thesis, category: concept.category?.name, thesisLineLimit: nil) {
                if let principle = concept.principle, !principle.isEmpty {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(principleLabel)
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(Palette.inkMuted)
                        Text(principle)
                            .font(.footnote)
                            .foregroundStyle(Palette.ink)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.top, Space.s1)
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityHint("Abre el hallazgo en tu colección")
    }
}

#if DEBUG
#Preview {
    NavigationStack {
        SparkDetailView(sparkID: MockData.recentSparks[0].id)
            .sparkDestinations()
    }
    .environment(AppModel())
    .preferredColorScheme(.light)
}
#endif
