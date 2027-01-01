import LumbreCore
import LumbreDesign
import SwiftUI

/// Paso opcional "¿Tenés algo entre manos?" (auditoría G2, flag `onboarding_project`): un proyecto y qué se quiere
/// resolver. Se crea y queda en la mira, así el primer gancho ya trabaja para eso. Se puede saltear.
struct ProjectStepView: View {
    @Environment(OnboardingModel.self) private var model
    @Environment(\.api) private var api
    @State private var saveError: String?
    @FocusState private var focus: Field?

    private enum Field { case name, problem }

    var body: some View {
        @Bindable var model = model
        OnboardingScaffold(step: .project, title: "¿Tenés algo entre manos?",
                           subtitle: "Un proyecto y qué querés resolver. Los ganchos de cada mañana van a trabajar para eso.") {
            VStack(alignment: .leading, spacing: Space.s5) {
                // Crear un proyecto: la herramienta escalonada se corta escalón por escalón (paso 95e).
                SteppedToolCut()
                    .frame(width: 88)
                    .frame(maxWidth: .infinity)
                field("Nombre del proyecto") {
                    TextField("La revista del barrio", text: Binding(
                        get: { model.projectDraft.name },
                        set: { model.projectDraft.name = String($0.prefix(80)) }
                    ))
                    .focused($focus, equals: .name)
                    .submitLabel(.next)
                    .onSubmit { focus = .problem }
                }
                field("¿Qué querés resolver?") {
                    TextField("Que la lean más de diez personas", text: Binding(
                        get: { model.projectDraft.problem },
                        set: { model.projectDraft.problem = String($0.prefix(Project.maxProblem)) }
                    ), axis: .vertical)
                    .lineLimit(2...5)
                    .focused($focus, equals: .problem)
                }
            }
        } footer: {
            if model.canSaveProject {
                Button {
                    Task { await saveAndContinue() }
                } label: {
                    if model.isSavingProject || model.isFinishing {
                        CrowLoader(width: 30, ink: Palette.onAccent)
                            .accessibilityLabel(Text("Guardando"))
                    } else {
                        Text("Guardar y seguir")
                    }
                }
                .buttonStyle(.lumbre(.primary, fullWidth: true))
                .lumbreBusy(model.isSavingProject || model.isFinishing)
            } else {
                Button {
                    model.complete(.project)
                } label: {
                    if model.isFinishing {
                        CrowLoader(width: 30)
                            .accessibilityLabel(Text("Guardando"))
                    } else {
                        Text("Ahora no")
                    }
                }
                .buttonStyle(.lumbre(.secondary, fullWidth: true))
                .lumbreBusy(model.isFinishing)
                Text("Lo podés sumar cuando quieras, desde Proyectos.")
                    .font(.footnote)
                    .foregroundStyle(Palette.inkMuted)
                    .multilineTextAlignment(.center)
            }
        }
        .alert("No se pudo guardar", isPresented: Binding(get: { saveError != nil }, set: { if !$0 { saveError = nil } })) {
            Button("Entendido", role: .cancel) {}
        } message: {
            Text(saveError ?? "")
        }
    }

    private func field(_ title: LocalizedStringKey, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            Text(title)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(Palette.inkMuted)
            content()
                .font(.body)
                .foregroundStyle(Palette.ink)
                .padding(Space.s3)
                .frame(minHeight: 44)
                .background(Palette.surfaceAlt, in: RoundedRectangle(cornerRadius: Radius.sm, style: .continuous))
                .accessibilityLabel(Text(title))
        }
    }

    private func saveAndContinue() async {
        focus = nil
        do {
            try await model.saveProject(api: api)
            model.complete(.project)
        } catch {
            saveError = error.localizedDescription
        }
    }
}

#if DEBUG
#Preview("Proyecto") {
    NavigationStack { ProjectStepView() }
        .environment(OnboardingModel(profile: nil))
        .preferredColorScheme(.light)
}
#endif
