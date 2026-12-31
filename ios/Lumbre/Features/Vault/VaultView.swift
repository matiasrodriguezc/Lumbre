import LumbreCore
import LumbreDesign
import SwiftUI

/// Lo que se abre desde la Bóveda.
enum VaultRoute: Hashable {
    /// `entry` es el de `concept_opened`: `vault`, `search` o `spark_detail`.
    case concept(Concept.ID, preview: Concept?, entry: String)
}

/// Todo lo guardado como conceptos: borradores para confirmar arriba, filtros por categoría y búsqueda por idea.
struct VaultView: View {
    @Environment(\.api) private var api
    @Environment(\.dataVersion) private var dataVersion
    @Environment(AppModel.self) private var appModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.crowMotion) private var crowMotion
    @State private var path: [VaultRoute] = []
    @State private var concepts: [Concept] = []
    @State private var categories: [LumbreCore.Category] = []
    @State private var selectedCategoryID: LumbreCore.Category.ID?
    /// Cuándo se guardó (flag `vault_date_filter`).
    @State private var period: VaultPeriod = .all
    @State private var query = ""
    @State private var searchResults: [Concept]?
    @State private var isSearching = false
    @State private var searchError: Error?
    @State private var isLoading = true
    @State private var loadError: Error?
    @State private var pendingCaptures = 0
    @State private var capturesWaitForQuota = false
    /// Se mandó lo que esperaba conexión: las dos mitades de la ramita se juntan un momento (paso 95f).
    @State private var showsReconnected = false
    @State private var showCategories = false
    /// Temas puente de la semana (Pro, flag `bridge_topics`).
    @State private var bridge: BridgeTopics?
    @State private var trackedBridge: BridgeTopics.ID?
    @Environment(\.crowWorld) private var crowWorld
    /// Pantallas más simples (paso 95h): filas de dos líneas sin íconos, los borradores en una fila y el filtro de
    /// categorías dentro del menú.
    private var quiet: Bool { crowWorld && FeatureFlag.quietScreens.isEnabled }

    var body: some View {
        NavigationStack(path: $path) {
            content
                .neuralBackground()
                // Con un período elegido, el título pasa a ser el período ("Esta semana").
                .navigationTitle(period == .all ? String(localized: "Colección") : period.title)
                // Como siempre en iOS: debajo del título, oculto hasta que se baja la lista (no fijo abajo).
                .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .automatic), prompt: "Buscar ideas, no palabras")
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Menu {
                            if FeatureFlag.vaultDateFilter.isEnabled {
                                Picker("Cuándo", selection: $period) {
                                    ForEach(VaultPeriod.allCases) { option in
                                        Text(option.title).tag(option)
                                    }
                                }
                            }
                            if quiet && !categories.isEmpty {
                                Picker("Categoría", selection: $selectedCategoryID) {
                                    Text("Todas").tag(LumbreCore.Category.ID?.none)
                                    ForEach(categories) { category in
                                        Text(category.name).tag(Optional(category.id))
                                    }
                                }
                            }
                            Button {
                                showCategories = true
                            } label: {
                                Label("Categorías", systemImage: "tag")
                            }
                            if FeatureFlag.importNotes.isEnabled {
                                Button {
                                    appModel.presentImport()
                                } label: {
                                    Label("Importar notas", systemImage: "square.and.arrow.down")
                                }
                            }
                        } label: {
                            BrandIcon(.sprig, system: "ellipsis")
                                .accessibilityLabel(Text("Más"))
                        }
                    }
                    .withoutGlass()
                }
                .navigationDestination(for: VaultRoute.self) { route in
                    Group {
                        switch route {
                        case let .concept(id, preview, entry):
                            ConceptDetailView(conceptID: id, preview: preview, entry: entry)
                        }
                    }
                    .brandBackButton()
                }
        }
        .task(id: dataVersion) { await load() }
        .onChange(of: appModel.isPro) { Task { await loadBridge() } }
        .task(id: query) { await search() }
        .onAppear { Analytics.screen("vault") }
        .onChange(of: appModel.pendingRoute, initial: true) { _, route in
            guard case .concept(let id) = route else { return }
            appModel.pendingRoute = nil
            path = [.concept(id, preview: concepts.first { $0.id == id }, entry: "spark_detail")]
        }
        .captureQueueMonitoring(pendingCount: $pendingCaptures, isWaitingForQuota: $capturesWaitForQuota)
        .onChange(of: pendingCaptures) { old, new in
            guard crowMotion, old > 0, new == 0, !capturesWaitForQuota else { return }
            withAnimation { showsReconnected = true }
            Task {
                try? await Task.sleep(for: .seconds(2.5))
                withAnimation { showsReconnected = false }
            }
        }
        .sheet(isPresented: $showCategories) {
            CategoryManagerView(concepts: concepts)
        }
    }

    // MARK: - Contenido

    private var content: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: quiet ? 0 : Space.s3) {
                if pendingCaptures > 0 {
                    PendingCapturesBanner(count: pendingCaptures, isWaitingForQuota: capturesWaitForQuota)
                } else if showsReconnected {
                    HStack(spacing: Space.s2) {
                        SnappedTwig(mending: true).frame(width: 28, height: 28)
                        Text("Volvió la conexión: ya se guardó lo que esperaba.")
                            .font(.footnote.weight(.medium))
                            .foregroundStyle(Palette.ink)
                    }
                    .transition(.opacity)
                }
                if let loadError {
                    LoadErrorView(error: loadError) { Task { await load() } }
                }
                if quiet {
                    quietHeader
                } else if !categories.isEmpty {
                    filters
                }
                if isSearchActive {
                    searchContent
                } else {
                    listContent
                }
            }
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s8)
            .animation(crowMotion ? .spring(duration: 0.3) : nil, value: concepts.map(\.id))
        }
        .crowRefreshable { await load() }
        // Con "tirar para actualizar" el rebote hace falta aunque el contenido entre.
        .scrollBounceBehavior(.always)
    }

    @ViewBuilder
    private var listContent: some View {
        if isLoading {
            CrowLoadingScreen()
        } else if concepts.isEmpty && loadError == nil {
            emptyVault
        } else {
            if let bridge, selectedCategoryID == nil, period == .all {
                BridgeTopicsCard(bridge: bridge, screen: "vault")
                    .onAppear { BridgeTopicsCard.trackShown(bridge, screen: "vault", alreadyTracked: &trackedBridge) }
            }
            let filtered = filter(concepts)
            let drafts = filtered.filter(\.isDraft)
            let ready = filtered.filter { !$0.isDraft }
            if quiet {
                if !drafts.isEmpty {
                    draftsLink(drafts)
                }
            } else if !drafts.isEmpty {
                sectionHeader("Borradores para confirmar",
                              detail: "Lumbre no estaba del todo seguro de estas ideas. Abrilas y confirmalas o corregilas.")
                ForEach(drafts) { concept in
                    conceptLink(concept, entry: "vault")
                }
                if !ready.isEmpty {
                    sectionHeader("Hallazgos", detail: nil)
                }
            }
            ForEach(ready) { concept in
                conceptLink(concept, entry: "vault")
            }
            if filtered.isEmpty {
                if period != .all {
                    EmptyStateView(LocalizedStringKey(period.emptyTitle), message: "Elegí otro período o mirá todos los hallazgos.",
                                   systemImage: "calendar", illustration: .emptyVault)
                    .padding(.top, Space.s8)
                } else {
                    EmptyStateView("Esta categoría no tiene hallazgos", message: "Elegí otra o mirá todos los hallazgos.",
                                   systemImage: "tag", illustration: .emptyVault)
                    .padding(.top, Space.s8)
                }
            }
        }
    }

    @ViewBuilder
    private var searchContent: some View {
        if let searchError {
            LoadErrorView(error: searchError) { Task { await search(debounce: false) } }
        } else if let results = searchResults.map(filter) {
            if results.isEmpty {
                EmptyStateView("Nada por acá",
                               message: selectedCategoryID == nil
                                   ? "Probá con otras palabras: la búsqueda entiende ideas, no solo coincidencias."
                                   : "Probá con otras palabras o sacá el filtro de categoría.",
                               systemImage: "magnifyingglass", illustration: .emptyVault)
                .padding(.top, Space.s8)
            } else {
                ForEach(results) { concept in
                    conceptLink(concept, entry: "search")
                }
            }
        } else if isSearching {
            HStack(spacing: Space.s2) {
                CrowLoader(width: 60)
                Text("Buscando ideas parecidas…")
                    .font(.callout)
                    .foregroundStyle(Palette.inkMuted)
            }
            .frame(maxWidth: .infinity)
            .padding(.top, Space.s8)
        }
    }

    private func conceptLink(_ concept: Concept, entry: String) -> some View {
        NavigationLink(value: VaultRoute.concept(concept.id, preview: concept, entry: entry)) {
            if quiet {
                // La ramita: cada hallazgo es una (universo del cuervo).
                QuietRow(concept.title, subtitle: concept.thesis, trailing: concept.category?.name) {
                    Twig()
                        .frame(width: 30)
                }
            } else {
                ConceptCard(concept)
            }
        }
        .buttonStyle(.plain)
        .accessibilityHint(Text("Abre el hallazgo"))
        .crowRowTransition(crowMotion)
    }

    /// Cuántos hallazgos hay y, si hay filtro, cuál.
    private var quietHeader: some View {
        Group {
            if let filterLabel {
                Button {
                    withAnimation(reduceMotion ? nil : .snappy) {
                        self.selectedCategoryID = nil
                        self.period = .all
                    }
                } label: {
                    Text("\(filterLabel) · Ver todos")
                }
                .foregroundStyle(Palette.ink)
            } else {
                Text(concepts.count == 1 ? "1 hallazgo" : "\(concepts.count) hallazgos")
                    .foregroundStyle(Palette.inkMuted)
            }
        }
        .font(.footnote)
        .padding(.bottom, Space.s2)
        .opacity(isLoading ? 0 : 1)
    }

    /// Los borradores, en una sola fila que lleva a su lista.
    private func draftsLink(_ drafts: [Concept]) -> some View {
        NavigationLink {
            Group {
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 0) {
                        Text("Lumbre no estaba del todo seguro de estas ideas. Abrilas y confirmalas o corregilas.")
                            .font(.footnote)
                            .foregroundStyle(Palette.inkMuted)
                            .padding(.bottom, Space.s2)
                        ForEach(drafts) { concept in
                            conceptLink(concept, entry: "vault")
                        }
                    }
                    .padding(.horizontal, Space.s4)
                }
                .neuralBackground()
                .navigationTitle("Borradores")
                .navigationBarTitleDisplayMode(.inline)
            }
            .brandBackButton()
        } label: {
            QuietLinkLabel(drafts.count == 1 ? "1 borrador por confirmar" : "\(drafts.count) borradores por confirmar")
        }
        .buttonStyle(.plain)
    }

    private func sectionHeader(_ title: LocalizedStringKey, detail: LocalizedStringKey?) -> some View {
        VStack(alignment: .leading, spacing: Space.s1) {
            Text(title)
                .lumbreSectionTitle()
                .foregroundStyle(Palette.ink)
                .accessibilityAddTraits(.isHeader)
            if let detail {
                Text(detail)
                    .font(.footnote)
                    .foregroundStyle(Palette.inkMuted)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.top, Space.s2)
    }

    private var filters: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: Space.s2) {
                chip(String(localized: "Todos"), systemImage: nil, isOn: selectedCategoryID == nil) { selectedCategoryID = nil }
                ForEach(categories) { category in
                    chip(category.name, systemImage: category.symbol, isOn: selectedCategoryID == category.id) {
                        if selectedCategoryID == category.id {
                            selectedCategoryID = nil
                        } else {
                            selectedCategoryID = category.id
                            Analytics.track(.vaultFiltered(domain: category.domain?.slug ?? "unclassified"))
                        }
                    }
                }
            }
        }
        .scrollClipDisabled()
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text("Filtrar por categoría"))
    }

    private func chip(_ title: String, systemImage: String?, isOn: Bool, action: @escaping () -> Void) -> some View {
        Button {
            withAnimation(reduceMotion ? nil : .snappy) { action() }
        } label: {
            LumbreChip(title, systemImage: systemImage, variant: isOn ? .on : .select)
                .frame(minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var emptyVault: some View {
        ContentUnavailableView {
            EmptyStateLabel("Todavía no hay hallazgos", systemImage: "square.stack.3d.up", illustration: .emptyVault)
        } description: {
            Text("Guardá una frase, un link o una nota de voz para tener material que conectar.")
        } actions: {
            Button("Capturar") {
                appModel.presentCapture(entry: "empty_vault")
            }
            .buttonStyle(.lumbre(.primary))
        }
        .padding(.top, Space.s8)
    }

    // MARK: - Datos

    private var isSearchActive: Bool {
        !query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private func filter(_ list: [Concept]) -> [Concept] {
        let byPeriod = period == .all ? list : list.filter { period.contains($0.createdAt) }
        guard let selectedCategoryID else { return byPeriod }
        return byPeriod.filter { $0.category?.id == selectedCategoryID }
    }

    /// Lo que está filtrado, para el encabezado: la categoría o, si solo hay período (que ya está en el título),
    /// cuántos hallazgos entran.
    private var filterLabel: String? {
        if let name = selectedCategoryID.flatMap({ id in categories.first(where: { $0.id == id })?.name }) { return name }
        guard period != .all else { return nil }
        let count = filter(concepts).count
        return count == 1 ? String(localized: "1 hallazgo") : String(localized: "\(count) hallazgos")
    }

    private func load() async {
        #if DEBUG
        // Pruebas del movimiento (paso 95f): `-mockLoadError` muestra el error y `-mockReconnect` la vuelta de la conexión.
        let arguments = ProcessInfo.processInfo.arguments
        if arguments.contains("-mockLoadError"), loadError == nil {
            loadError = CocoaError(.featureUnsupported)
            isLoading = false
            return
        }
        if arguments.contains("-mockReconnect"), pendingCaptures == 0, !showsReconnected {
            pendingCaptures = 1
            Task {
                try? await Task.sleep(for: .seconds(1.5))
                pendingCaptures = 0
            }
        }
        #endif
        do {
            async let concepts = api.concepts()
            async let categories = api.categories()
            let (loadedConcepts, loadedCategories) = try await (concepts, categories)
            self.concepts = loadedConcepts.sorted { $0.createdAt > $1.createdAt }
            self.categories = loadedCategories
            if let selectedCategoryID, !loadedCategories.contains(where: { $0.id == selectedCategoryID }) {
                self.selectedCategoryID = nil
            }
            loadError = nil
        } catch is CancellationError {
            return
        } catch {
            loadError = error
        }
        isLoading = false
        if isSearchActive { await search(debounce: false) }
        await loadBridge()
    }

    /// Una vez por semana el servidor le pide los temas a la IA; las demás devuelve la misma sugerencia.
    /// Si falla, la Red no muestra la tarjeta: no es un error para la persona.
    private func loadBridge() async {
        guard FeatureFlag.bridgeTopics.isEnabled, appModel.isPro, AIConsent.isGranted else {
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

    /// Búsqueda semántica con debounce: un pedido (y un `vault_searched`) por búsqueda, no por tecla.
    private func search(debounce: Bool = true) async {
        let text = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else {
            searchResults = nil
            searchError = nil
            isSearching = false
            return
        }
        if debounce {
            searchResults = nil
            do { try await Task.sleep(for: .milliseconds(400)) } catch { return }
        }
        isSearching = true
        defer { isSearching = false }
        do {
            let results = try await api.searchConcepts(text)
            guard !Task.isCancelled else { return }
            searchResults = results
            searchError = nil
            Analytics.track(.vaultSearched(words: TextRecognition.wordCount(text), results: results.count))
        } catch is CancellationError {
            return
        } catch {
            searchError = error
        }
    }
}

#if DEBUG
#Preview("Colección") {
    VaultView()
        .environment(AppModel())
        .preferredColorScheme(.light)
        .tint(Palette.ink)
}

#Preview("Red vacía") {
    VaultView()
        .environment(\.api, MockLumbreAPI(onboarded: false))
        .environment(AppModel())
        .preferredColorScheme(.light)
        .tint(Palette.ink)
}
#endif

/// Cuándo se guardó un hallazgo, para filtrar Colección.
enum VaultPeriod: String, CaseIterable, Identifiable {
    case all, today, week, month, year

    var id: Self { self }

    var title: String {
        switch self {
        case .all: String(localized: "Todo")
        case .today: String(localized: "Hoy")
        case .week: String(localized: "Esta semana")
        case .month: String(localized: "Este mes")
        case .year: String(localized: "Este año")
        }
    }

    var emptyTitle: String {
        switch self {
        case .all: String(localized: "Todavía no hay hallazgos")
        case .today: String(localized: "Hoy no guardaste hallazgos")
        case .week: String(localized: "Esta semana no guardaste hallazgos")
        case .month: String(localized: "Este mes no guardaste hallazgos")
        case .year: String(localized: "Este año no guardaste hallazgos")
        }
    }

    func contains(_ date: Date, now: Date = .now, calendar: Calendar = .current) -> Bool {
        switch self {
        case .all: true
        case .today: calendar.isDate(date, inSameDayAs: now)
        case .week: calendar.isDate(date, equalTo: now, toGranularity: .weekOfYear)
        case .month: calendar.isDate(date, equalTo: now, toGranularity: .month)
        case .year: calendar.isDate(date, equalTo: now, toGranularity: .year)
        }
    }
}
