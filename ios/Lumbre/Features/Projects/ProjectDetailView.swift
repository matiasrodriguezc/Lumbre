import LumbreCore
import LumbreDesign
import SwiftUI

/// Un proyecto con sus ideas guardadas y el export a Markdown.
struct ProjectDetailView: View {
    let project: Project

    @Environment(\.api) private var api
    @Environment(AppModel.self) private var appModel
    @Environment(\.dataVersion) private var dataVersion
    @Environment(\.dismiss) private var dismiss
    @State private var name: String
    @State private var sparks: [Spark] = []
    @State private var markdown: MarkdownDocument?
    @State private var isLoading = true
    @State private var loadError: Error?
    @State private var editor: ProjectEditor?
    @State private var isDeleting = false
    /// Paso 99: el proyecto como está ahora (el problema cambia al editarlo) y "Estoy trabado".
    @State private var current: Project
    @State private var isStuck = false
    @State private var stuckSpark: Spark?
    private var aimOn: Bool { FeatureFlag.projectAim.isEnabled }

    init(project: Project) {
        self.project = project
        _name = State(initialValue: project.name)
        _current = State(initialValue: project)
    }

    /// Filas de relleno para el esqueleto de carga (van tapadas con `.redacted`, el texto no se ve).
    private static let placeholderSparks: [Spark] = (0..<3).map { _ in
        let concept = Concept(category: nil, title: "Hallazgo", thesis: "", sourceType: .text, createdAt: .now)
        return Spark(conceptA: concept, conceptB: concept, title: "Un gancho para este proyecto", body: "", createdAt: .now)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s3) {
                if aimOn && loadError == nil { problemHeader }
                if let loadError {
                    LoadErrorView(error: loadError) { Task { await load() } }
                } else if isLoading && sparks.isEmpty {
                    if aimOn {
                        // El problema ya está arriba: lo que carga es solo la lista, en esqueleto.
                        ForEach(Self.placeholderSparks) { spark in
                            SparkRow(spark: spark, showsProject: false)
                        }
                        .redacted(reason: .placeholder)
                        .accessibilityHidden(true)
                    } else {
                        CrowLoadingScreen()
                    }
                } else if !isLoading && sparks.isEmpty {
                    EmptyStateView("Todavía no hay ganchos en este proyecto",
                                   message: "Cuando guardes un gancho, elegí este proyecto para sumarlo.",
                                   systemImage: "bookmark", illustration: .emptyCircuits) {
                        Button("Ir a Hoy") { appModel.open(.today) }
                            .buttonStyle(.lumbre(.secondary))
                    }
                    .padding(.top, Space.s8)
                } else {
                    Text(sparks.count == 1 ? String(localized: "1 gancho") : String(localized: "\(sparks.count) ganchos"))
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(Palette.inkMuted)
                    ForEach(sparks) { spark in
                        NavigationLink(value: SparkRoute.detail(spark.id)) {
                            SparkRow(spark: spark, showsProject: false)
                        }
                        .buttonStyle(.plain)
                        .contextMenu {
                            if appModel.isPro && FeatureFlag.planner.isEnabled {
                                NavigationLink(value: SparkRoute.planner(spark.id, entry: "project")) {
                                    Label("Planificar", systemImage: "text.bubble")
                                }
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s8)
        }
        .neuralBackground()
        .navigationTitle(name)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Menu {
                    if let markdown {
                        ShareLink(item: markdown, preview: SharePreview(name)) {
                            Label("Exportar a Markdown", systemImage: "doc.text")
                        }
                    }
                    if aimOn {
                        if current.isAimed {
                            Button { setAim(false) } label: { Label("Sacar de la mira", systemImage: "eye.slash") }
                        } else if current.hasProblem {
                            Button { setAim(true) } label: { Label("Poner en la mira", systemImage: "scope") }
                        }
                        Button { editor = .edit(current) } label: { Label("Editar", systemImage: "pencil") }
                    } else {
                        Button {
                            editor = .rename(Project(id: project.id, name: name, sparkCount: sparks.count, createdAt: project.createdAt))
                        } label: {
                            Label("Renombrar", systemImage: "pencil")
                        }
                    }
                    Button(role: .destructive) {
                        isDeleting = true
                    } label: {
                        Label("Borrar proyecto", systemImage: "trash")
                    }
                } label: {
                    BrandIcon(.sprig, system: "ellipsis")
                        .accessibilityLabel(Text("Más acciones"))
                }
            }
            .withoutGlass()
        }
        .task(id: dataVersion) { await load() }
        .crowRefreshable { await load() }
        // Con "tirar para actualizar" el rebote hace falta aunque el contenido entre.
        .scrollBounceBehavior(.always)
        .onAppear { Analytics.screen("project_detail") }
        .projectEditor($editor) { await load() }
        .sheet(isPresented: $isStuck) {
            StuckSheet(project: current) { spark in
                Task {
                    // La hoja se cierra primero; después se abre el gancho nuevo.
                    try? await Task.sleep(for: .milliseconds(450))
                    stuckSpark = spark
                }
            }
        }
        .navigationDestination(item: $stuckSpark) { spark in
            Group {
                SparkDetailView(sparkID: spark.id)
            }
            .brandBackButton()
        }
        .confirmationDialog("¿Borrar este proyecto?", isPresented: $isDeleting, titleVisibility: .visible) {
            Button("Borrar proyecto", role: .destructive, action: delete)
        } message: {
            Text("Sus ganchos quedan guardados, sin proyecto.")
        }
    }

    private func load() async {
        do {
            async let sparks = api.sparks(inProject: project.id)
            async let projects = api.projects()
            async let text = api.exportProjectMarkdown(id: project.id)
            let (loadedSparks, loadedProjects, loadedText) = try await (sparks, projects, text)
            self.sparks = loadedSparks
            if let found = loadedProjects.first(where: { $0.id == project.id }) {
                name = found.name
                current = found
            }
            markdown = MarkdownDocument(title: name, text: loadedText, object: "project")
            loadError = nil
        } catch {
            loadError = error
        }
        isLoading = false
    }

    /// El problema en serif, quién y qué no se puede, la mira y "Estoy trabado".
    @ViewBuilder
    private var problemHeader: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            if current.isAimed {
                HStack(spacing: Space.s2) {
                    AimMark()
                    Text("En la mira")
                        .font(.caption.weight(.semibold))
                        .textCase(.uppercase)
                        .tracking(1.2)
                        .foregroundStyle(Palette.inkMuted)
                }
            }
            Button { editor = .edit(current) } label: {
                if let problem = current.problem, current.hasProblem {
                    Text(problem)
                        .lumbreDisplay(.title2)
                        .foregroundStyle(Palette.ink)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                } else {
                    Text("+ Contá qué querés resolver")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(Palette.ink)
                }
            }
            .buttonStyle(.plain)
            .accessibilityHint(Text("Editar el proyecto"))
            let details = [current.audience, current.constraints].compactMap { $0 }.filter { !$0.isEmpty }
            if !details.isEmpty {
                Text(details.joined(separator: " · "))
                    .font(.footnote)
                    .foregroundStyle(Palette.inkMuted)
            }
            if FeatureFlag.stuckButton.isEnabled && current.hasProblem {
                Button { isStuck = true } label: {
                    Label { Text("Estoy trabado") } icon: { BrandIcon(.twig, system: "arrow.triangle.branch") }
                }
                .buttonStyle(.lumbre(.secondary))
                .padding(.top, Space.s1)
            }
            Rectangle().fill(Palette.border).frame(height: 1).padding(.top, Space.s3)
        }
        .padding(.top, Space.s2)
        .padding(.bottom, Space.s2)
    }

    private func setAim(_ aimed: Bool) {
        Task {
            do {
                try await api.setProjectAim(aimed ? project.id : nil)
                Analytics.track(.projectAimChanged(aimed: aimed, context: "project"))
                appModel.dataChanged()
                await load()
            } catch {
                loadError = error
            }
        }
    }

    private func delete() {
        Task {
            do {
                try await api.deleteProject(id: project.id)
                appModel.dataChanged()
                dismiss()
            } catch {
                loadError = error
            }
        }
    }
}

#if DEBUG
#Preview {
    NavigationStack {
        ProjectDetailView(project: MockData.project)
            .sparkDestinations()
    }
    .environment(AppModel())
    .preferredColorScheme(.light)
}
#endif
