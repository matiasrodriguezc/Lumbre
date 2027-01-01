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
    @State private var path = NavigationPath()
    @State private var hasLoaded = false
    @State private var projects: [Project] = []
    @State private var isLoading = true
    @State private var loadError: Error?
    @State private var editor: ProjectEditor?
    @State private var deleting: Project?
    @State private var actionError: String?
    /// Con alguien (flag `shared_hook`): la fila aparece cuando hay al menos un gancho o un link esperando.
    @State private var sharedHooks: [SharedHook] = []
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
                } else if !isLoading && projects.isEmpty && sharedHooks.isEmpty {
                    emptyState
                } else {
                    list
                }
            }
            .neuralBackground()
            .navigationTitle("Proyectos")
            .toolbar {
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
            .sharedHookDestinations()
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

    private var list: some View {
        listContent.listStyle(.plain)
    }

    private var listContent: some View {
        List {
            Section {
                ForEach(sortedProjects) { project in
                    Group {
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
                        // Auditoría E25: VoiceOver la lee como botón y la abre.
                        .accessibilityAddTraits(.isButton)
                        .accessibilityAction { path.append(ProjectRoute.detail(project)) }
                    }
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
                    .listRowInsets(EdgeInsets(top: 0, leading: Space.s4, bottom: 0, trailing: Space.s4))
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
                Button(action: startCreating) {
                    VStack(alignment: .leading, spacing: Space.s1) {
                        Text("+ Nuevo proyecto")
                            .font(.body.weight(.semibold))
                            .foregroundStyle(Palette.ink)
                        if showsFreeHint {
                            // Auditoría E18: antes de que el botón abra el paywall, se dice por qué.
                            Text("Con el plan gratis tenés un proyecto. Con Pro, todos los que quieras.")
                                .font(.footnote)
                                .foregroundStyle(Palette.inkMuted)
                                .multilineTextAlignment(.leading)
                        }
                    }
                    .padding(.vertical, Space.s2)
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
                .listRowInsets(EdgeInsets(top: 0, leading: Space.s4, bottom: 0, trailing: Space.s4))
            } header: {
                if aimOn {
                    // Auditoría E18: "que tiene en la mira" no decía quién.
                    Text("Cada mañana, el gancho se talla para el proyecto que tenés en la mira.")
                        .font(.footnote)
                        .foregroundStyle(Palette.inkMuted)
                        .textCase(nil)
                        .padding(.bottom, Space.s2)
                }
            }
            if FeatureFlag.sharedHook.isEnabled && !sharedHooks.isEmpty {
                Section {
                    togetherRow
                }
            }
            if let actionError {
                Section {
                    ActionNotice(text: "\(actionError)", symbol: "exclamationmark.triangle.fill", color: Palette.danger)
                }
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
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

    /// Free con su proyecto ya creado: "+ Nuevo proyecto" lleva a Pro, y la línea lo avisa (flag `free_project_hint`).
    private var showsFreeHint: Bool {
        FeatureFlag.freeProjectHint.isEnabled && !appModel.isPro && !projects.isEmpty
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

    /// Una sola fila tranquila: los ganchos con alguien no compiten con los proyectos.
    private var togetherRow: some View {
        let ready = sharedHooks.filter(\.isReady).count
        let waiting = sharedHooks.filter { $0.status == .waiting }.count
        var parts: [String] = []
        if ready > 0 { parts.append(ready == 1 ? String(localized: "1 gancho") : String(localized: "\(ready) ganchos")) }
        if waiting > 0 { parts.append(waiting == 1 ? String(localized: "1 esperando") : String(localized: "\(waiting) esperando")) }
        return QuietRow(String(localized: "Con alguien"), subtitle: parts.joined(separator: " · ")) {
            BrandIcon(.hook)
                .foregroundStyle(Palette.ink)
                .frame(width: 28)
                .accessibilityHidden(true)
        }
        .background {
            NavigationLink(value: SharedHookRoute.list) { EmptyView() }
                .opacity(0)
        }
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { path.append(SharedHookRoute.list) }
        .listRowBackground(Color.clear)
        .listRowSeparator(.hidden)
        .listRowInsets(EdgeInsets(top: Space.s4, leading: Space.s4, bottom: 0, trailing: Space.s4))
    }

    private func load() async {
        if FeatureFlag.sharedHook.isEnabled, let hooks = try? await api.sharedHooks() {
            sharedHooks = hooks
        }
        do {
            let before = projects.count
            projects = try await api.projects()
            loadError = nil
            if hasLoaded, projects.count > before { showCreated() }
            hasLoaded = true
        } catch {
            loadError = error
        }
        isLoading = false
    }

    private func showCreated() {
        // El aviso de la app (paso 95j): sale cuando la hoja del proyecto nuevo ya se cerró.
        appModel.showToast(String(localized: "Proyecto creado"), art: .projectTool, after: .milliseconds(150))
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
