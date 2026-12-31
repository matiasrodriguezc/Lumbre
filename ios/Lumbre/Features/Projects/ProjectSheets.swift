import LumbreCore
import LumbreDesign
import SwiftUI

// MARK: - Proyecto en la mira (paso 99)

/// La marca del proyecto en la mira: la cabeza del cuervo despierta, con el ojo rosa. Hay uno solo por persona,
/// así que en la lista hay un solo rosa.
struct AimMark: View {
    var body: some View {
        CrowCounter(isAwake: true)
            .frame(width: 28, height: 24)
            .accessibilityHidden(true)
    }
}

/// Crear o editar un proyecto con su problema: nombre, qué querés resolver, más detalle y si va en la mira.
struct ProjectFormSheet: View {
    let editing: Project?
    let onDone: () async -> Void

    @Environment(\.api) private var api
    @Environment(AppModel.self) private var appModel
    @Environment(\.dismiss) private var dismiss
    @State private var draft = ProjectDraft()
    @State private var aim = false
    /// Tocó el interruptor sin haber escrito el problema: se lleva el foco al campo y queda prendido apenas lo escriba.
    @State private var wantsAimWithoutProblem = false
    /// Lo prendió a mano sin el problema: el aviso se marca en tinta.
    @State private var nudged = false
    @State private var showsDetail = false
    @State private var isWorking = false
    @State private var errorMessage: String?
    @FocusState private var focus: Field?

    private enum Field { case name, problem, audience, constraints }

    init(editing: Project?, onDone: @escaping () async -> Void) {
        self.editing = editing
        self.onDone = onDone
        if let editing {
            _draft = State(initialValue: ProjectDraft(editing))
            _aim = State(initialValue: editing.isAimed)
            _showsDetail = State(initialValue: !(editing.audience ?? "").isEmpty || !(editing.constraints ?? "").isEmpty)
        }
    }

    private var hasProblem: Bool { !draft.problem.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    private var canSave: Bool { !draft.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !isWorking }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Space.s6) {
                    Text(editing == nil ? "Nuevo proyecto" : "Editar proyecto")
                        .lumbreDisplay(.title1)
                        .foregroundStyle(Palette.ink)

                    field("Nombre") {
                        TextField("La revista del barrio", text: $draft.name)
                            .focused($focus, equals: .name)
                            .submitLabel(.next)
                            .onSubmit { focus = .problem }
                    }

                    field("¿Qué querés resolver?") {
                        TextField("Que la lean más de diez personas", text: limited(\.problem, Project.maxProblem), axis: .vertical)
                            .lineLimit(2...5)
                            .focused($focus, equals: .problem)
                    }

                    if showsDetail {
                        field("Para quién es") {
                            TextField("Opcional", text: limited(\.audience, Project.maxDetail))
                                .focused($focus, equals: .audience)
                        }
                        field("Qué no se puede") {
                            TextField("Opcional: plata, tiempo, tono", text: limited(\.constraints, Project.maxDetail))
                                .focused($focus, equals: .constraints)
                        }
                    } else {
                        Button {
                            withAnimation { showsDetail = true }
                            focus = .audience
                        } label: {
                            Text("+ Más detalle")
                                .font(.caption.weight(.semibold))
                                .textCase(.uppercase)
                                .tracking(1.1)
                                .foregroundStyle(Palette.ink)
                        }
                        .buttonStyle(.plain)
                    }

                    if FeatureFlag.projectAim.isEnabled {
                        VStack(alignment: .leading, spacing: Space.s2) {
                            Toggle(isOn: Binding(
                                get: { aim || wantsAimWithoutProblem },
                                set: { on in
                                    if on && !hasProblem {
                                        wantsAimWithoutProblem = true
                                        nudged = true
                                        focus = .problem
                                    } else {
                                        aim = on
                                        wantsAimWithoutProblem = false
                                    }
                                })) {
                                Text("Que el gancho de cada mañana trabaje para este proyecto")
                                    .font(.subheadline.weight(.medium))
                                    .foregroundStyle(Palette.ink)
                            }
                            .tint(Palette.ink)
                            Text(hasProblem
                                 ? "El cuervo trae una ramita cerca del problema y otra de lejos."
                                 : "Para ponerlo en la mira, contá qué querés resolver.")
                                .font(.footnote)
                                // Si lo prendió sin el problema, el aviso se marca en tinta.
                                .foregroundStyle(nudged && !hasProblem ? Palette.ink : Palette.inkMuted)
                        }
                        .padding(.top, Space.s1)
                    }

                    Button(editing == nil ? "Crear proyecto" : "Guardar", action: save)
                        .buttonStyle(.lumbre(.primary, fullWidth: true))
                        .disabled(!canSave)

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
                        BrandIcon(.cross, system: "xmark")
                            .accessibilityLabel(Text("Cancelar"))
                    }
                }
                .withoutGlass()
            }
            .onChange(of: hasProblem) { _, has in
                if has && wantsAimWithoutProblem {
                    aim = true
                    wantsAimWithoutProblem = false
                } else if !has && aim {
                    // Si borra el problema, el proyecto sale de la mira pero recuerda que lo quería ahí.
                    aim = false
                    wantsAimWithoutProblem = true
                }
            }
            .task {
                guard editing == nil else { return }
                focus = .name
                // Si ningún otro proyecto está en la mira, el nuevo arranca en la mira.
                let others = (try? await api.projects()) ?? []
                // Sin otro proyecto en la mira, el nuevo va a la mira apenas tenga el problema escrito.
                if !others.contains(where: \.isAimed) {
                    if hasProblem { aim = true } else { wantsAimWithoutProblem = true }
                }
            }
        }
        .presentationDetents([.large])
        .presentationCornerRadius(Radius.lg)
    }

    private func field(_ title: LocalizedStringKey, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            Text(title)
                .font(.caption.weight(.semibold))
                .textCase(.uppercase)
                .tracking(1.2)
                .foregroundStyle(Palette.inkMuted)
            content()
                .font(.body)
                .foregroundStyle(Palette.ink)
                .padding(.vertical, Space.s2)
                .overlay(alignment: .bottom) { Rectangle().fill(Palette.ink).frame(height: 1) }
        }
    }

    /// El campo no deja pasar el largo que acepta la base.
    private func limited(_ key: WritableKeyPath<ProjectDraft, String>, _ max: Int) -> Binding<String> {
        Binding(get: { draft[keyPath: key] }, set: { draft[keyPath: key] = String($0.prefix(max)) })
    }

    private func save() {
        guard canSave else { return }
        isWorking = true
        let wantsAim = FeatureFlag.projectAim.isEnabled && aim && hasProblem
        Task {
            defer { isWorking = false }
            do {
                if let editing {
                    try await api.updateProject(id: editing.id, draft)
                    if wantsAim != editing.isAimed {
                        try await api.setProjectAim(wantsAim ? editing.id : nil)
                    }
                } else {
                    _ = try await api.createProject(draft, aim: wantsAim)
                }
                Analytics.track(.projectSaved(created: editing == nil, hasProblem: hasProblem, aimed: wantsAim))
                appModel.dataChanged()
                dismiss()
                await onDone()
            } catch LumbreAPIError.tooManyProjects {
                dismiss()
                try? await Task.sleep(for: .milliseconds(400))
                appModel.presentPaywall(trigger: "projects")
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }
}

// MARK: - Estoy trabado

/// "¿Qué te frena?": según la respuesta, un gancho extra para el proyecto con la ramita lejana más lejos, o una
/// consigna para hoy. En free, una vez por semana.
struct StuckSheet: View {
    let project: Project
    let onSpark: (Spark) -> Void

    @Environment(\.api) private var api
    @Environment(AppModel.self) private var appModel
    @Environment(\.dismiss) private var dismiss
    @State private var choosingOther = false
    @State private var note = ""
    @State private var isWorking = false
    @State private var prompt: StuckPrompt?
    @State private var errorMessage: String?
    @State private var usedUp = false
    @FocusState private var isWriting: Bool

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Space.s6) {
                    if let prompt {
                        promptView(prompt)
                    } else {
                        question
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
                        BrandIcon(.cross, system: "xmark")
                            .accessibilityLabel(Text("Cerrar"))
                    }
                }
                .withoutGlass()
            }
            .disabled(isWorking)
        }
        .presentationDetents([.medium, .large])
        .presentationCornerRadius(Radius.lg)
        .onAppear { Analytics.screen("stuck") }
    }

    @ViewBuilder
    private var question: some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            Text("¿Qué te frena?")
                .lumbreDisplay(.title1)
                .foregroundStyle(Palette.ink)
            Text(project.name)
                .font(.subheadline)
                .foregroundStyle(Palette.inkMuted)
        }
        VStack(alignment: .leading, spacing: 0) {
            reasonRow(.start, "No sé por dónde empezar")
            reasonRow(.noneFit, "Tengo ideas, pero ninguna me cierra")
            reasonRow(.same, "Siempre se me ocurre lo mismo")
            if choosingOther {
                VStack(alignment: .leading, spacing: Space.s3) {
                    TextField("Contalo en una línea", text: Binding(get: { note }, set: { note = String($0.prefix(Project.maxDetail)) }))
                        .focused($isWriting)
                        .submitLabel(.send)
                        .onSubmit { ask(.other) }
                        .padding(.vertical, Space.s2)
                        .overlay(alignment: .bottom) { Rectangle().fill(Palette.ink).frame(height: 1) }
                    Button("Pedir un gancho") { ask(.other) }
                        .buttonStyle(.lumbre(.secondary, fullWidth: true))
                        .disabled(note.trimmingCharacters(in: .whitespaces).isEmpty)
                }
                .padding(.top, Space.s3)
            } else {
                Button {
                    withAnimation { choosingOther = true }
                    isWriting = true
                } label: {
                    QuietRow(String(localized: "Otra cosa…")) {
                        BrandIcon(.sprig, system: "ellipsis").foregroundStyle(Palette.ink).frame(width: 28)
                    }
                }
                .buttonStyle(.plain)
            }
        }
        if isWorking {
            CrowLoader(width: 44).frame(maxWidth: .infinity)
        }
        if usedUp {
            VStack(alignment: .leading, spacing: Space.s3) {
                Text(appModel.isPro ? "Por hoy ya está. Mañana el cuervo vuelve." : "Ya usaste el de esta semana.")
                    .font(.footnote)
                    .foregroundStyle(Palette.inkMuted)
                if !appModel.isPro {
                    Button("Sin límite con Pro") {
                        dismiss()
                        Task {
                            try? await Task.sleep(for: .milliseconds(400))
                            appModel.presentPaywall(trigger: "stuck")
                        }
                    }
                    .buttonStyle(.lumbre(.pro, fullWidth: true))
                }
            }
        } else if !appModel.isPro {
            Text("Con el plan gratis, una vez por semana.")
                .font(.footnote)
                .foregroundStyle(Palette.inkMuted)
        }
        if let errorMessage {
            Text(errorMessage)
                .font(.footnote)
                .foregroundStyle(Palette.danger)
        }
    }

    private func reasonRow(_ reason: StuckReason, _ title: String.LocalizationValue) -> some View {
        Button { ask(reason) } label: {
            QuietRow(String(localized: title)) {
                BrandIcon(reason == .start ? .feather : .twig, system: reason == .start ? "pencil" : "arrow.triangle.branch")
                    .foregroundStyle(Palette.ink)
                    .frame(width: 28)
            }
        }
        .buttonStyle(.plain)
    }

    private func promptView(_ prompt: StuckPrompt) -> some View {
        VStack(alignment: .leading, spacing: Space.s5) {
            Text("Para hoy")
                .font(.caption.weight(.semibold))
                .textCase(.uppercase)
                .tracking(1.2)
                .foregroundStyle(Palette.inkMuted)
            Text(prompt.text)
                .lumbreDisplay(.title2)
                .foregroundStyle(Palette.ink)
                .fixedSize(horizontal: false, vertical: true)
            QuillLine()
                .frame(width: 120, height: 24)
                .accessibilityHidden(true)
            Button("Listo") { dismiss() }
                .buttonStyle(.lumbre(.primary, fullWidth: true))
        }
    }

    private func ask(_ reason: StuckReason) {
        guard !isWorking else { return }
        let clean = note.trimmingCharacters(in: .whitespacesAndNewlines)
        isWorking = true
        errorMessage = nil
        Task {
            defer { isWorking = false }
            do {
                let result = try await api.stuck(projectID: project.id, reason: reason, note: reason == .other ? clean : nil)
                appModel.dataChanged()
                switch result {
                case .prompt(let found):
                    withAnimation { prompt = found }
                case .spark(let spark):
                    dismiss()
                    onSpark(spark)
                }
            } catch LumbreAPIError.quotaExceeded {
                withAnimation { usedUp = true }
            } catch LumbreAPIError.notEnoughConcepts {
                errorMessage = String(localized: "Todavía hay pocos hallazgos para cruzar. Guardá algunos más y volvé.")
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }
}

extension StuckPrompt {
    var text: String {
        switch self {
        case .tenBad: String(localized: "Escribí diez ideas malas a propósito. La séptima suele no ser tan mala.")
        case .smallestTest: String(localized: "¿Cuál es la prueba más chica que podés hacer hoy, en menos de una hora?")
        case .explainTwoLines: String(localized: "Contale el problema a alguien en dos líneas. Si no entra, todavía es grande.")
        case .stealOne: String(localized: "Buscá a alguien que resolvió algo parecido en otro campo y copiale una sola cosa.")
        case .worstVersion: String(localized: "Hacé la peor versión posible, rápido. Después mirá qué le cambiarías.")
        case .onePerson: String(localized: "Pensá en una sola persona que lo necesita. ¿Qué le resolvería esta semana?")
        }
    }
}
