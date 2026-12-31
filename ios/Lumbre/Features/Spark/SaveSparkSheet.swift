import LumbreCore
import LumbreDesign
import SwiftUI

/// "Guardar idea": sin proyecto, en uno existente o en uno nuevo. Si la chispa ya estaba guardada, la mueve.
struct SaveSparkSheet: View {
    let spark: Spark
    let onSaved: (Project.ID?, String?) -> Void

    @Environment(\.api) private var api
    @Environment(AppModel.self) private var appModel
    @Environment(\.dismiss) private var dismiss
    @State private var projects: [Project] = []
    @State private var isLoading = true
    @State private var newName = ""
    @State private var isWorking = false
    @State private var errorMessage: String?
    /// El cuervo que picotea solo aparece si la carga tarda: si no, se ve un instante y no se entiende (paso 95l).
    @State private var showsLoader = false
    @FocusState private var isNaming: Bool

    var body: some View {
        brandBody
        .task {
            try? await Task.sleep(for: .milliseconds(500))
            showsLoader = true
        }
    }

    /// La misma hoja sin la lista del sistema: título en serif, filas con filete fino, el gancho para "sin proyecto" y
    /// la herramienta escalonada para cada proyecto, y el proyecto nuevo con un campo subrayado y un botón de la marca.
    private var brandBody: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Space.s6) {
                    Text(spark.status == .saved ? "Mover gancho" : "Guardar idea")
                        .lumbreDisplay(.title1)
                        .foregroundStyle(Palette.ink)
                    VStack(alignment: .leading, spacing: 0) {
                        sectionTitle("Dónde lo guardás")
                        brandRow(name: String(localized: "Sin proyecto"), detail: String(localized: "Queda guardado, sin proyecto"),
                                 isProject: false, projectID: nil, projectName: nil)
                        ForEach(projects) { project in
                            brandRow(name: project.name, detail: (project.sparkCount == 1 ? String(localized: "1 gancho") : String(localized: "\(project.sparkCount) ganchos")),
                                     isProject: true, projectID: project.id, projectName: project.name)
                        }
                        if isLoading && showsLoader {
                            CrowLoader(width: 40).frame(maxWidth: .infinity).padding(.vertical, Space.s3)
                        }
                    }
                    VStack(alignment: .leading, spacing: Space.s3) {
                        sectionTitle("Nuevo proyecto")
                        if canCreateProject {
                            TextField("Nombre del proyecto", text: $newName)
                                .focused($isNaming)
                                .submitLabel(.done)
                                .onSubmit(createAndSave)
                                .padding(.vertical, Space.s2)
                                .overlay(alignment: .bottom) { Rectangle().fill(Palette.ink).frame(height: 1) }
                            Button("Crear y guardar", action: createAndSave)
                                .buttonStyle(.lumbre(.secondary, fullWidth: true))
                                .disabled(trimmedName.isEmpty || isWorking)
                        } else {
                            Text("Con el plan gratis tenés un proyecto. Con Pro, todos los que quieras.")
                                .font(.footnote)
                                .foregroundStyle(Palette.inkMuted)
                            Button("Crear otro proyecto con Pro") { dismissThenPaywall() }
                                .buttonStyle(.lumbre(.pro, fullWidth: true))
                        }
                    }
                    if let errorMessage {
                        Text(errorMessage)
                            .font(.footnote)
                            .foregroundStyle(Palette.danger)
                    }
                }
                .padding(.horizontal, Space.s5)
                .padding(.top, Space.s2)
                .padding(.bottom, Space.s8)
            }
            .background(Palette.surface)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button { dismiss() } label: {
                        BrandIcon(.cross)
                            .accessibilityLabel(Text("Cancelar"))
                    }
                }
                .withoutGlass()
            }
            .disabled(isWorking)
            .task { await load() }
        }
        .presentationDetents([.medium, .large])
        .presentationCornerRadius(Radius.lg)
    }

    private func sectionTitle(_ title: LocalizedStringKey) -> some View {
        Text(title)
            .font(.caption.weight(.semibold))
            .textCase(.uppercase)
            .tracking(1.2)
            .foregroundStyle(Palette.inkMuted)
            .padding(.bottom, Space.s1)
    }

    private func brandRow(name: String, detail: String, isProject: Bool, projectID: Project.ID?, projectName: String?) -> some View {
        let isCurrent = spark.status == .saved && spark.projectID == projectID
        return Button {
            save(projectID: projectID, projectName: projectName)
        } label: {
            QuietRow(name, subtitle: detail, trailing: isCurrent ? String(localized: "Acá está") : nil) {
                Group {
                    if isProject { SectionIcon(.circuit) } else { BrandIcon(.hook) }
                }
                .foregroundStyle(Palette.ink)
                .frame(width: 28)
            }
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isCurrent ? .isSelected : [])
    }

    private var trimmedName: String {
        newName.split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }

    private var canCreateProject: Bool {
        appModel.isPro || projects.isEmpty
    }

    private func load() async {
        do {
            projects = try await api.projects()
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }

    private func save(projectID: Project.ID?, projectName: String?) {
        isWorking = true
        errorMessage = nil
        Task {
            defer { isWorking = false }
            do {
                try await api.saveSpark(id: spark.id, projectID: projectID)
                ReviewPrompt.sparkSaved()
                onSaved(projectID, projectName)
                appModel.dataChanged()
                dismiss()
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }

    private func createAndSave() {
        let name = trimmedName
        guard !name.isEmpty, !isWorking else { return }
        isWorking = true
        errorMessage = nil
        Task {
            do {
                let project = try await api.createProject(name: name)
                isWorking = false
                save(projectID: project.id, projectName: project.name)
            } catch LumbreAPIError.tooManyProjects {
                isWorking = false
                dismissThenPaywall()
            } catch {
                isWorking = false
                errorMessage = error.localizedDescription
            }
        }
    }

    /// El paywall se presenta desde la raíz: primero se cierra esta sheet.
    private func dismissThenPaywall() {
        dismiss()
        Task {
            try? await Task.sleep(for: .milliseconds(450))
            appModel.presentPaywall(trigger: "projects")
        }
    }
}

#if DEBUG
#Preview {
    Color.clear
        .sheet(isPresented: .constant(true)) {
            SaveSparkSheet(spark: MockData.recentSparks[1]) { _, _ in }
        }
        .environment(AppModel())
        .preferredColorScheme(.light)
}
#endif
