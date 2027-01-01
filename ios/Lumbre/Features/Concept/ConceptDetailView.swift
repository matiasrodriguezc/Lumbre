import LumbreCore
import LumbreDesign
import SwiftUI

/// Detalle de un concepto: la idea, de dónde salió, en qué chispas apareció y qué se puede hacer con él.
struct ConceptDetailView: View {
    let conceptID: Concept.ID
    /// `concept_opened`: `vault`, `search` o `spark_detail`.
    let entry: String

    @Environment(\.api) private var api
    @Environment(AppModel.self) private var appModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @State private var concept: Concept?
    @State private var sparks: [Spark]?
    @State private var loadError: Error?
    @State private var isWorking = false
    @State private var isEditing = false
    @State private var isChangingCategory = false
    @State private var isPickingPartner = false
    /// Hacé gancho con alguien (flag `shared_hook`).
    @State private var isSharingHook = false
    @State private var confirmDelete = false
    @State private var errorMessage: String?
    @State private var tracked = false

    init(conceptID: Concept.ID, preview: Concept? = nil, entry: String) {
        self.conceptID = conceptID
        self.entry = entry
        _concept = State(initialValue: preview)
    }

    var body: some View {
        Group {
            if let concept {
                content(concept)
            } else if let loadError {
                LoadErrorView(error: loadError) { Task { await load() } }
            } else {
                CrowLoader()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .neuralBackground()
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { toolbar }
        .task { await load() }
        .onAppear {
            Analytics.screen("concept_detail")
            if !tracked {
                tracked = true
                Analytics.track(.conceptOpened(entry: entry))
            }
        }
        .sheet(isPresented: $isEditing) {
            if let concept {
                ConceptEditSheet(concept: concept) { title, thesis, principle in
                    let textChanged = title != concept.title || thesis != concept.thesis
                    if textChanged {
                        self.concept = try await api.updateConcept(id: conceptID, ConceptUpdate(title: title, thesis: thesis))
                    }
                    if let principle {
                        self.concept = try await api.updateConcept(id: conceptID, ConceptUpdate(principle: principle))
                    }
                    appModel.dataChanged()
                }
            }
        }
        .sheet(isPresented: $isChangingCategory) {
            CategoryChangeSheet(current: concept?.category?.name) { name in
                self.concept = try await api.updateConcept(id: conceptID, ConceptUpdate(categoryName: name))
                Analytics.track(.conceptCategoryChanged(context: "detail"))
                appModel.dataChanged()
            }
        }
        .sheet(isPresented: $isPickingPartner) {
            CombinePickerSheet(conceptID: conceptID) { spark in
                appModel.dataChanged()
                appModel.open(.spark(spark.id))
            }
        }
        .sheet(isPresented: $isSharingHook) {
            if let concept { SharedHookInviteSheet(concept: concept) }
        }
        .confirmationDialog("¿Borrar este hallazgo?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Borrar hallazgo", role: .destructive) { delete() }
        } message: {
            Text("Sale de tu colección y de los próximos ganchos. No se puede deshacer.")
        }
        .alert("No se pudo guardar", isPresented: Binding(get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } })) {
            Button("Entendido", role: .cancel) {}
        } message: {
            Text(errorMessage ?? "")
        }
    }

    @ToolbarContentBuilder
    private var toolbar: some ToolbarContent {
        if concept != nil {
            ToolbarItem(placement: .topBarTrailing) {
                // Editar es escribir: la pluma, sola, al lado de la ramita con brotes (paso 95l).
                Button { isEditing = true } label: {
                    BrandIcon(.feather)
                }
                .accessibilityLabel(Text("Editar"))
                .disabled(isWorking)
            }
            .withoutGlass()
            ToolbarItem(placement: .topBarTrailing) {
                // La categoría se cambia tocando el chip de arriba (auditoría E20): el menú no la repite.
                Menu {
                    if sharesHooks {
                        Button("Hacé gancho con alguien") { isSharingHook = true }
                    }
                    Button(role: .destructive) {
                        confirmDelete = true
                    } label: {
                        Label("Borrar hallazgo", systemImage: "trash")
                    }
                } label: {
                    BrandIcon(.sprig)
                }
                .accessibilityLabel(Text("Más"))
                .disabled(isWorking)
            }
            .withoutGlass()
        }
    }

    // MARK: - Contenido

    private func content(_ concept: Concept) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s6) {
                header(concept)
                if concept.isDraft {
                    draftBanner
                }
                if let principle = concept.principle, !principle.isEmpty {
                    section("Principio") {
                        Text(principle)
                            .font(.body)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                sourceSection(concept)
                sparksSection
                combineButton
                if sharesHooks {
                    sharedHookButton
                }
            }
            .foregroundStyle(Palette.ink)
            .padding(.horizontal, Space.s4)
            .padding(.top, Space.s2)
            .padding(.bottom, Space.s10)
        }
        .crowRefreshable { await load() }
        // Con "tirar para actualizar" el rebote hace falta aunque el contenido entre.
        .scrollBounceBehavior(.always)
    }

    private func header(_ concept: Concept) -> some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            Button {
                isChangingCategory = true
            } label: {
                HStack(spacing: Space.s1) {
                    LumbreChip(concept.categoryName)
                    BrandIcon(.down, scale: 0.75)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Palette.inkMuted)
                }
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text("Categoría: \(concept.categoryName)"))
            .accessibilityHint(Text("Cambiar categoría"))

            Text(concept.title)
                .lumbreDisplay(.title2)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            Text(concept.thesis)
                .font(.body)
                .fixedSize(horizontal: false, vertical: true)
                .textSelection(.enabled)
            metadata(concept)
        }
    }

    private func metadata(_ concept: Concept) -> some View {
        VStack(alignment: .leading, spacing: Space.s1) {
            Text("Guardado el \(concept.createdAt.formatted(date: .long, time: .omitted))")
            if FeatureFlag.timeIngredient.isEnabled, let age = Maturation.age(of: concept.createdAt) {
                // El tiempo como ingrediente: una idea que madura no es una idea vieja.
                Label { MaturationText.detail(age) } icon: { BrandIcon(.sprig) }
            }
            if concept.distilled {
                Label { Text("Conceptualizado por Lumbre") } icon: { BrandIcon(.crow) }
            }
            if concept.fromLibrary {
                Label { Text("De la biblioteca de Lumbre") } icon: { BrandIcon(.twig) }
            }
        }
        .font(.footnote)
        .foregroundStyle(Palette.inkMuted)
        .labelStyle(MetadataLabelStyle())
    }

    private var draftBanner: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            Label {
                Text("Borrador. Lumbre no estaba del todo seguro de esta idea: confirmala o corregila.")
                    .fixedSize(horizontal: false, vertical: true)
            } icon: {
                Image(systemName: "exclamationmark.circle")
                    .foregroundStyle(Palette.warning)
            }
            .font(.callout)
            ViewThatFits(in: .horizontal) {
                HStack(spacing: Space.s2) { draftActions }
                VStack(spacing: Space.s2) { draftActions }
            }
        }
        .padding(Space.s4)
        .background(Palette.surface, in: RoundedRectangle(cornerRadius: Radius.md, style: .continuous))
    }

    @ViewBuilder
    private var draftActions: some View {
        Button {
            confirm()
        } label: {
            if isWorking { CrowLoader(width: 30, ink: Palette.onAccent) } else { Text("Confirmar") }
        }
        .buttonStyle(.lumbre(.primary, fullWidth: true))
        .lumbreBusy(isWorking)
        Button("Editar") { isEditing = true }
            .buttonStyle(.lumbre(.secondary, fullWidth: true))
    }

    @ViewBuilder
    private func sourceSection(_ concept: Concept) -> some View {
        section("Fuente") {
            VStack(alignment: .leading, spacing: Space.s3) {
                Label(concept.sourceType.label, systemImage: concept.sourceType.symbol)
                    .font(.callout.weight(.medium))
                    .labelStyle(.quietIcon)
                if let title = concept.sourceTitle, !title.isEmpty {
                    Text(title)
                        .font(.body)
                        .fixedSize(horizontal: false, vertical: true)
                }
                if concept.sourceType == .spark, let sparkID = concept.originSparkID, FeatureFlag.sparkNeuron.isEnabled {
                    originSparkButton(sparkID)
                }
                if let url = concept.sourceURL {
                    Button {
                        openURL(url)
                    } label: {
                        Label(url.host() ?? url.absoluteString, systemImage: "safari")
                            .font(.callout.weight(.medium))
                            .labelStyle(.quietIcon)
                            .foregroundStyle(Palette.infoText)
                            .lineLimit(1)
                            .frame(minHeight: 44)
                    }
                    .buttonStyle(.plain)
                    .accessibilityHint(Text("Abre el link en Safari"))
                }
                if let excerpt = concept.excerpt, !excerpt.isEmpty {
                    Text(excerpt)
                        .font(.callout)
                        .italic()
                        .foregroundStyle(Palette.ink)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.leading, Space.s3)
                        .overlay(alignment: .leading) {
                            Rectangle().fill(Palette.borderStrong).frame(width: 2)
                        }
                        .textSelection(.enabled)
                        .accessibilityLabel(Text("Fragmento subrayado: \(excerpt)"))
                }
            }
        }
    }

    /// Desde la neurona que nació de una chispa, a la chispa original.
    private func originSparkButton(_ sparkID: Spark.ID) -> some View {
        Button {
            Analytics.track(.sparkOriginOpened)
            appModel.open(.spark(sparkID))
        } label: {
            Label { Text("Ver el gancho original") } icon: { BrandIcon(.hook) }
                .font(.callout.weight(.medium))
                .foregroundStyle(Palette.infoText)
                .frame(minHeight: 44)
        }
        .buttonStyle(.plain)
        .accessibilityHint(Text("Abre el gancho del que nació este hallazgo"))
    }

    @ViewBuilder
    private var sparksSection: some View {
        section("Ganchos donde aparece") {
            if let sparks {
                if sparks.isEmpty {
                    Text("Todavía no se conectó con otro hallazgo. Cuando aparezca en un gancho, lo vas a ver acá.")
                        .font(.callout)
                        .foregroundStyle(Palette.inkMuted)
                        .fixedSize(horizontal: false, vertical: true)
                } else {
                    VStack(alignment: .leading, spacing: 0) {
                        ForEach(sparks) { spark in
                            sparkRow(spark)
                        }
                    }
                }
            } else {
                // El cuervo picotea mientras carga, como en el resto de las esperas (paso 95l).
                CrowLoader(width: 40)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    /// La misma fila de gancho que en Hoy y en los proyectos (auditoría E12).
    private func sparkRow(_ spark: Spark) -> some View {
        Button {
            appModel.open(.spark(spark.id))
        } label: {
            SparkRow(spark: spark)
        }
        .buttonStyle(.plain)
        .accessibilityHint(Text("Abre el gancho"))
    }

    /// Un borrador todavía no se comparte: primero se confirma.
    private var sharesHooks: Bool {
        FeatureFlag.sharedHook.isEnabled && concept.map { !$0.isDraft } == true
    }

    private var sharedHookButton: some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            Button {
                isSharingHook = true
            } label: {
                Label { Text("Hacé gancho con alguien") } icon: { BrandIcon(.hook) }
            }
            .buttonStyle(.lumbre(.secondary, fullWidth: true))
            Text("Pasale este hallazgo a alguien y cruzalo con uno suyo. Solo viajan el título y el principio.")
                .font(.footnote)
                .foregroundStyle(Palette.inkMuted)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var combineButton: some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            Button {
                if appModel.isPro {
                    isPickingPartner = true
                } else {
                    appModel.presentPaywall(trigger: "combine_with")
                }
            } label: {
                Label { Text("Combinar con…") } icon: { BrandIcon(.twig) }
            }
            .buttonStyle(.lumbre(.pro, fullWidth: true))
            Text(appModel.isPro
                 ? "Elegí otro hallazgo y Lumbre hace un gancho con los dos."
                 : "Con Lumbre Pro elegís qué hallazgos se conectan.")
                .font(.footnote)
                .foregroundStyle(Palette.inkMuted)
        }
    }

    private func section<Content: View>(_ title: LocalizedStringKey, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            // Auditoría E11: en serif, como los títulos de sección del resto de la app.
            Text(title)
                .lumbreSectionTitle()
                .accessibilityAddTraits(.isHeader)
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - Acciones

    private func load() async {
        do {
            async let loaded = api.concept(id: conceptID)
            async let related = api.sparks(withConcept: conceptID)
            concept = try await loaded
            sparks = (try? await related)?.sorted { $0.createdAt > $1.createdAt } ?? []
            loadError = nil
        } catch is CancellationError {
            return
        } catch {
            if concept == nil { loadError = error }
            if sparks == nil { sparks = [] }
        }
    }

    private func confirm() {
        isWorking = true
        Task {
            do {
                concept = try await api.updateConcept(id: conceptID, ConceptUpdate(confirm: true))
                Analytics.track(.conceptDraftResolved(action: "confirmed"))
                appModel.dataChanged()
            } catch {
                errorMessage = error.localizedDescription
            }
            isWorking = false
        }
    }

    private func delete() {
        isWorking = true
        Task {
            do {
                try await api.deleteConcept(id: conceptID)
                appModel.dataChanged()
                dismiss()
            } catch {
                errorMessage = error.localizedDescription
                isWorking = false
            }
        }
    }
}

/// Con tamaños de accesibilidad, los datos van sin ícono: al lado, "Conceptualizado" se corta por sílabas.
private struct MetadataLabelStyle: LabelStyle {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    @ViewBuilder
    func makeBody(configuration: Configuration) -> some View {
        if dynamicTypeSize.isAccessibilitySize {
            configuration.title
        } else {
            Label(configuration)
        }
    }
}

#if DEBUG
#Preview("Detalle") {
    NavigationStack {
        ConceptDetailView(conceptID: MockData.concepts[2].id, preview: MockData.concepts[2], entry: "vault")
    }
    .environment(AppModel())
    .preferredColorScheme(.light)
    .tint(Palette.ink)
}

#Preview("Borrador") {
    NavigationStack {
        ConceptDetailView(conceptID: MockData.concepts[7].id, preview: MockData.concepts[7], entry: "vault")
    }
    .environment(AppModel())
    .preferredColorScheme(.light)
    .tint(Palette.ink)
}
#endif
