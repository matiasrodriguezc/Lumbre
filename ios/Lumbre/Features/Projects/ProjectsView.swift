import LumbreCore
import LumbreDesign
import SwiftUI

enum ProjectRoute: Hashable {
    case detail(Project)
}

/// Proyectos: dónde se agrupan las ideas guardadas. 1 en free, ilimitados en Pro.
struct ProjectsView: View {
    @Environment(\.api) private var api
    @Environment(AppModel.self) private var appModel
    @Environment(\.dataVersion) private var dataVersion
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.crowMotion) private var crowMotion
    @State private var path = NavigationPath()
    /// Con `crow_motion`, al crear un proyecto se corta la herramienta escalonada (paso 95e).
    @State private var justCreated = false
    @State private var hasLoaded = false
    @State private var projects: [Project] = []
    @State private var isLoading = true
    @State private var loadError: Error?
    @State private var editor: ProjectEditor?
    @State private var deleting: Project?
    @State private var actionError: String?
    @Environment(\.crowWorld) private var crowWorld
    /// Pantallas más simples (paso 95h): sin el botón de carpeta del sistema, filas sin tarjeta y
    /// «+ Nuevo proyecto» al final de la lista.
    private var quiet: Bool { crowWorld && FeatureFlag.quietScreens.isEnabled }
    /// Proyectos en la mira (paso 99).
    private var aimOn: Bool { FeatureFlag.projectAim.isEnabled }
    /// El de la mira primero.
    private var sortedProjects: [Project] { aimOn ? projects.sorted { $0.isAimed && !$1.isAimed } : projects }

    var body: some View {
        NavigationStack(path: $path) {
            Group {
                if let loadError, projects.isEmpty {
                    ScrollView { LoadErrorView(error: loadError) { Task { await load() } } }
                } else if isLoading && projects.isEmpty {
                    ScrollView { CrowLoadingScreen() }
                } else if !isLoading && projects.isEmpty {
                    emptyState
                } else {
                    list
                }
            }
            .neuralBackground()
            .navigationTitle("Proyectos")
            .toolbar {
                if !quiet {
                    ToolbarItem(placement: .primaryAction) {
                        Button(action: startCreating) {
                            Label("Nuevo proyecto", systemImage: "folder.badge.plus")
                        }
                    }
                    .withoutGlass()
                }
            }
            .navigationDestination(for: ProjectRoute.self) { route in
                Group {
                    switch route {
                    case .detail(let project): ProjectDetailView(project: project)
                    }
                }
                .brandBackButton()
            }
            .sparkDestinations()
            .task(id: dataVersion) { await load() }
            .crowRefreshable { await load() }
            // Con "tirar para actualizar" el rebote hace falta aunque el contenido entre.
            .scrollBounceBehavior(.always)
            .onAppear { Analytics.screen("projects") }

            .projectEditor($editor) { await load() }
            .confirmationDialog(
                "¿Borrar este proyecto?",
                isPresented: Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } }),
                titleVisibility: .visible,
                presenting: deleting
            ) { project in
                Button("Borrar proyecto", role: .destructive) { delete(project) }
            } message: { _ in
                Text("Sus ganchos quedan guardados, sin proyecto.")
            }
        }
    }

    @ViewBuilder
    private var list: some View {
        if quiet {
            listContent.listStyle(.plain)
        } else {
            listContent
        }
    }

    private var listContent: some View {
        List {
            if justCreated {
                Section {
                    HStack(spacing: Space.s3) {
                        SteppedToolCut()
                            .frame(width: 50)
                            // Inclinada como el ícono de Proyectos: la herramienta escalonada.
                            .rotationEffect(.degrees(-40))
                            .frame(width: 44, height: 40)
                        Text("Proyecto creado")
                            .font(.footnote.weight(.medium))
                            .foregroundStyle(Palette.ink)
                    }
                    .accessibilityElement(children: .combine)
                }
                .listRowBackground(Palette.surface)
            }
            Section {
                ForEach(sortedProjects) { project in
                    Group {
                        if quiet {
                            // Sin la flecha del sistema: la fila entera lleva al proyecto.
                            QuietRow(project.name, subtitle: subtitle(project)) {
                                if aimOn && project.isAimed {
                                    AimMark()
                                } else {
                                    SectionIcon(.circuit)
                                        .foregroundStyle(Palette.ink)
                                        .frame(width: 28)
                                        .accessibilityHidden(true)
                                }
                            }
                            .background {
                                NavigationLink(value: ProjectRoute.detail(project)) { EmptyView() }
                                    .opacity(0)
                            }
                        } else {
                            NavigationLink(value: ProjectRoute.detail(project)) {
                                ProjectRow(project: project)
                            }
                        }
                    }
                    .listRowBackground(quiet ? Color.clear : Palette.surface)
                    .listRowSeparator(quiet ? .hidden : .automatic)
                    .listRowInsets(quiet ? EdgeInsets(top: 0, leading: Space.s4, bottom: 0, trailing: Space.s4) : nil)
                    .swipeActions(edge: .trailing) {
                        Button("Borrar", role: .destructive) { deleting = project }
                        Button(aimOn ? "Editar" : "Renombrar") { editor = aimOn ? .edit(project) : .rename(project) }
                    }
                    .contextMenu {
                        if aimOn {
                            if project.isAimed {
                                Button { setAim(nil) } label: { Label("Sacar de la mira", systemImage: "eye.slash") }
                            } else if project.hasProblem {
                                Button { setAim(project.id) } label: { Label("Poner en la mira", systemImage: "scope") }
                            }
                        }
                        Button {
                            editor = aimOn ? .edit(project) : .rename(project)
                        } label: {
                            Label(aimOn ? "Editar" : "Renombrar", systemImage: "pencil")
                        }
                        Button(role: .destructive) {
                            deleting = project
                        } label: {
                            Label("Borrar", systemImage: "trash")
                        }
                    }
                }
                if quiet {
                    Button(action: startCreating) {
                        Text("+ Nuevo proyecto")
                            .font(.body.weight(.semibold))
                            .foregroundStyle(Palette.ink)
                            .padding(.vertical, Space.s2)
                    }
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
                    .listRowInsets(EdgeInsets(top: 0, leading: Space.s4, bottom: 0, trailing: Space.s4))
                }
            } header: {
                if aimOn && quiet {
                    Text("El cuervo talla el gancho de cada mañana para el proyecto que tiene en la mira.")
                        .font(.footnote)
                        .foregroundStyle(Palette.inkMuted)
                        .textCase(nil)
                        .padding(.bottom, Space.s2)
                }
            } footer: {
                if !quiet && !appModel.isPro && !projects.isEmpty {
                    Text("Con el plan gratis tenés un proyecto. Con Pro, todos los que quieras.")
                }
            }
            if let actionError {
                Section {
                    Label(actionError, systemImage: "exclamationmark.triangle.fill")
                        .foregroundStyle(Palette.danger)
                }
                .listRowBackground(Palette.surface)
            }
        }
        .scrollContentBackground(.hidden)
    }

    private var emptyState: some View {
        ContentUnavailableView {
            EmptyStateLabel("Todavía no hay proyectos", systemImage: "square.grid.2x2", illustration: .emptyCircuits)
        } description: {
            Text("Un proyecto junta las ideas que querés llevar adelante. Creá uno o guardá un gancho desde Hoy y elegí dónde sumarlo.")
        } actions: {
            Button("Crear proyecto", action: startCreating)
                .buttonStyle(.lumbre(.secondary))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func subtitle(_ project: Project) -> String {
        let count = project.sparkCount == 1 ? String(localized: "1 gancho") : String(localized: "\(project.sparkCount) ganchos")
        return aimOn && project.isAimed ? String(localized: "En la mira · \(count)") : count
    }

    private func setAim(_ id: Project.ID?) {
        Task {
            do {
                try await api.setProjectAim(id)
                Analytics.track(.projectAimChanged(aimed: id != nil, context: "list"))
                appModel.dataChanged()
                await load()
            } catch {
                actionError = error.localizedDescription
            }
        }
    }

    private func startCreating() {
        if !appModel.isPro && !projects.isEmpty {
            appModel.presentPaywall(trigger: "projects")
        } else {
            editor = .create
        }
    }

    private func load() async {
        do {
            let before = projects.count
            projects = try await api.projects()
            loadError = nil
            if crowMotion, hasLoaded, projects.count > before { showCreated() }
            hasLoaded = true
        } catch {
            loadError = error
        }
        isLoading = false
    }

    private func showCreated() {
        // Con `toast_after_close` (paso 95j), el aviso de la app: sale cuando la hoja del proyecto nuevo ya se cerró.
        if FeatureFlag.toastAfterClose.isEnabled {
            appModel.showToast(String(localized: "Proyecto creado"), art: .projectTool, after: .milliseconds(150))
            return
        }
        withAnimation { justCreated = true }
        Task {
            try? await Task.sleep(for: .seconds(2.5))
            withAnimation { justCreated = false }
        }
    }

    private func delete(_ project: Project) {
        Task {
            do {
                try await api.deleteProject(id: project.id)
                withAnimation(reduceMotion ? nil : .default) { projects.removeAll { $0.id == project.id } }
                actionError = nil
                appModel.dataChanged()
            } catch {
                actionError = error.localizedDescription
            }
        }
    }
}

private struct ProjectRow: View {
    let project: Project

    var body: some View {
        HStack(spacing: Space.s3) {
            SectionIcon(.circuit)
                .foregroundStyle(Palette.inkMuted)
                .frame(width: 28)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(project.name)
                    .font(.headline)
                    .foregroundStyle(Palette.ink)
                Text(project.sparkCount == 1 ? String(localized: "1 gancho") : String(localized: "\(project.sparkCount) ganchos"))
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(Palette.inkMuted)
            }
        }
        .padding(.vertical, Space.s1)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Crear y renombrar

enum ProjectEditor: Identifiable {
    case create
    case rename(Project)
    /// Con `project_aim` (paso 99): la hoja con el nombre y el problema.
    case edit(Project)

    var id: String {
        switch self {
        case .create: "create"
        case .rename(let project): project.id.uuidString
        case .edit(let project): "edit-" + project.id.uuidString
        }
    }
}

extension View {
    /// Alerta con un campo para crear o renombrar un proyecto. `onDone` corre después de guardar.
    func projectEditor(_ editor: Binding<ProjectEditor?>, onDone: @escaping () async -> Void) -> some View {
        modifier(ProjectEditorModifier(editor: editor, onDone: onDone))
    }
}

private struct ProjectEditorModifier: ViewModifier {
    @Binding var editor: ProjectEditor?
    let onDone: () async -> Void

    @Environment(\.api) private var api
    @Environment(AppModel.self) private var appModel
    @State private var name = ""
    @State private var errorMessage: String?

    /// Con `project_aim`, crear y editar van en la hoja con el problema; sin el flag, la alerta de siempre.
    private var usesSheet: Bool { FeatureFlag.projectAim.isEnabled }

    func body(content: Content) -> some View {
        content
            .sheet(item: Binding(get: { usesSheet ? editor : nil }, set: { editor = $0 })) { current in
                ProjectFormSheet(editing: current.project, onDone: onDone)
            }
            .alert(
                title,
                isPresented: Binding(get: { !usesSheet && editor != nil }, set: { if !$0 { editor = nil } }),
                presenting: editor
            ) { current in
                TextField("Nombre del proyecto", text: $name)
                Button("Cancelar", role: .cancel) {}
                Button(current.isCreate ? "Crear" : "Guardar") { save(current) }
            }
            .onChange(of: editor?.id) {
                if case .rename(let project) = editor { name = project.name } else { name = "" }
            }
            .alert("No pudimos guardar el proyecto", isPresented: Binding(get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } })) {
                Button("Aceptar", role: .cancel) {}
            } message: {
                Text(errorMessage ?? "")
            }
    }

    private var title: LocalizedStringKey {
        if case .rename = editor { return "Renombrar proyecto" }
        return "Nuevo proyecto"
    }

    private func save(_ current: ProjectEditor) {
        let clean = name.split(whereSeparator: \.isWhitespace).joined(separator: " ")
        guard !clean.isEmpty else { return }
        Task {
            do {
                switch current {
                case .create:
                    _ = try await api.createProject(name: clean)
                case .rename(let project), .edit(let project):
                    try await api.renameProject(id: project.id, to: clean)
                }
                appModel.dataChanged()
                await onDone()
            } catch LumbreAPIError.tooManyProjects {
                appModel.presentPaywall(trigger: "projects")
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }
}

private extension ProjectEditor {
    var project: Project? {
        switch self {
        case .create: nil
        case .rename(let project), .edit(let project): project
        }
    }

    var isCreate: Bool {
        if case .create = self { return true }
        return false
    }
}

#if DEBUG
#Preview {
    ProjectsView()
        .environment(AppModel())
        .preferredColorScheme(.light)
}
#endif
