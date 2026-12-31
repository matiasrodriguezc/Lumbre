import LumbreCore
import LumbreDesign
import SwiftUI

/// Editar título y tesis de un concepto.
struct ConceptEditSheet: View {
    let concept: Concept
    /// `principle` es nil si no cambió; vacío lo borra (auditoría P5).
    let onSave: (_ title: String, _ thesis: String, _ principle: String?) async throws -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var title: String
    @State private var thesis: String
    @State private var principle: String
    @State private var isSaving = false
    @State private var errorMessage: String?

    init(concept: Concept, onSave: @escaping (_ title: String, _ thesis: String, _ principle: String?) async throws -> Void) {
        self.concept = concept
        self.onSave = onSave
        _title = State(initialValue: concept.title)
        _thesis = State(initialValue: concept.thesis)
        _principle = State(initialValue: concept.principle ?? "")
    }

    /// Auditoría P5: el principio es lo que el gancho usa para cruzar, así que se puede corregir.
    private var editsPrinciple: Bool { FeatureFlag.editablePrinciple.isEnabled }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Space.s4) {
                    field("Título", text: $title, lines: 1...3)
                    field("Tesis", text: $thesis, lines: 3...10)
                    if thesis.count > CaptureForm.thesisLimit {
                        Label("La tesis puede tener hasta 600 caracteres.", systemImage: "exclamationmark.circle")
                            .font(.footnote)
                            .foregroundStyle(Palette.danger)
                    }
                    if editsPrinciple {
                        VStack(alignment: .leading, spacing: Space.s1) {
                            field("Principio", text: $principle, lines: 2...6)
                            Text("Es lo que Lumbre usa para cruzar este hallazgo con otros. Si se entendió mal, corregilo con tus palabras.")
                                .font(.footnote)
                                .foregroundStyle(Palette.inkMuted)
                                .fixedSize(horizontal: false, vertical: true)
                            if principle.count > ConceptUpdate.principleLimit {
                                Label("El principio puede tener hasta 600 caracteres.", systemImage: "exclamationmark.circle")
                                    .font(.footnote)
                                    .foregroundStyle(Palette.danger)
                            }
                        }
                    } else if concept.principle != nil {
                        Text("El principio lo saca la conceptualización y no se edita.")
                            .font(.footnote)
                            .foregroundStyle(Palette.inkMuted)
                    }
                }
                .padding(Space.s4)
            }
            .foregroundStyle(Palette.ink)
            .background(Palette.surface)
            .navigationTitle("Editar hallazgo")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
                .withoutGlass()
                ToolbarItem(placement: .confirmationAction) {
                    if isSaving {
                        CrowLoader(width: 28)
                    } else {
                        Button("Guardar") { save() }
                            .disabled(!canSave)
                    }
                }
                .withoutGlass()
            }
            .alert("No se pudo guardar", isPresented: Binding(get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } })) {
                Button("Entendido", role: .cancel) {}
            } message: {
                Text(errorMessage ?? "")
            }
        }
        .interactiveDismissDisabled(isSaving)
    }

    private var cleanTitle: String { title.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var cleanThesis: String { thesis.trimmingCharacters(in: .whitespacesAndNewlines) }

    /// El principio a mandar: nil si no cambió (o si no se edita); "" lo borra.
    private var changedPrinciple: String? {
        guard editsPrinciple else { return nil }
        let clean = ConceptUpdate.cleanPrinciple(principle)
        return clean == concept.principle ? nil : (clean ?? "")
    }

    private var canSave: Bool {
        !cleanTitle.isEmpty && !cleanThesis.isEmpty && thesis.count <= CaptureForm.thesisLimit
            && principle.count <= ConceptUpdate.principleLimit
            && (cleanTitle != concept.title || cleanThesis != concept.thesis || changedPrinciple != nil)
    }

    private func field(_ label: LocalizedStringKey, text: Binding<String>, lines: ClosedRange<Int>) -> some View {
        VStack(alignment: .leading, spacing: Space.s1) {
            Text(label)
                .font(.headline)
            LumbreTextField(label, text: text, axis: .vertical, lines: lines)
        }
    }

    private func save() {
        isSaving = true
        Task {
            do {
                try await onSave(cleanTitle, cleanThesis, changedPrinciple)
                dismiss()
            } catch {
                errorMessage = error.localizedDescription
                isSaving = false
            }
        }
    }
}

/// Pro: elegir otro concepto para encender una chispa con los dos (`requestSpark(pick:)`).
struct CombinePickerSheet: View {
    let conceptID: Concept.ID
    let onSpark: (Spark) -> Void

    @Environment(\.api) private var api
    @Environment(AppModel.self) private var appModel
    @Environment(\.dismiss) private var dismiss
    @State private var concepts: [Concept]?
    @State private var filter = ""
    @State private var requesting: Concept.ID?
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            Group {
                if let concepts {
                    List(visible(concepts)) { concept in
                        Button {
                            combine(with: concept)
                        } label: {
                            HStack(spacing: Space.s3) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(concept.title)
                                        .font(.body.weight(.medium))
                                        .foregroundStyle(Palette.ink)
                                    Label(concept.categoryName, systemImage: concept.categorySymbol)
                                        .font(.footnote)
                                        .foregroundStyle(Palette.inkMuted)
                                }
                                Spacer(minLength: 0)
                                if requesting == concept.id { CrowLoader(width: 24) }
                            }
                            .frame(minHeight: 44)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .listRowBackground(Palette.surfaceAlt)
                    }
                    .scrollContentBackground(.hidden)
                    .overlay {
                        if visible(concepts).isEmpty {
                            ContentUnavailableView("Nada por acá", systemImage: "magnifyingglass",
                                                   description: Text("Probá con otras palabras."))
                        }
                    }
                } else {
                    CrowLoader().frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
            .background(Palette.surface)
            .searchable(text: $filter, placement: .navigationBarDrawer(displayMode: .always), prompt: "Filtrar hallazgos")
            .navigationTitle("Combinar con…")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
                .withoutGlass()
            }
            .disabled(requesting != nil)
            .task {
                let all = (try? await api.concepts()) ?? []
                // Una neurona que nació de una chispa no se combina con sus padres (ni al revés).
                let current = all.first { $0.id == conceptID }
                concepts = all.filter { other in other.id != conceptID && current?.isSparkRelative(of: other) != true }
            }
            .alert("No se pudo hacer el gancho", isPresented: Binding(get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } })) {
                Button("Entendido", role: .cancel) {}
            } message: {
                Text(errorMessage ?? "")
            }
        }
        .interactiveDismissDisabled(requesting != nil)
    }

    private func visible(_ concepts: [Concept]) -> [Concept] {
        let text = filter.trimmingCharacters(in: .whitespaces)
        guard !text.isEmpty else { return concepts }
        return concepts.filter { $0.title.localizedStandardContains(text) || $0.categoryName.localizedStandardContains(text) }
    }

    private func combine(with other: Concept) {
        guard AIConsent.isGranted else {
            dismiss()
            appModel.presentAIConsent()
            return
        }
        requesting = other.id
        Task {
            do {
                let spark = try await api.requestSpark(pick: (conceptID, other.id))
                Analytics.track(.sparkExtraRequested(mode: .pick, source: "pro"))
                dismiss()
                onSpark(spark)
            } catch LumbreAPIError.proRequired {
                dismiss()
                appModel.presentPaywall(trigger: "extra_sparks")
            } catch LumbreAPIError.quotaExceeded {
                errorMessage = String(localized: "Ya pediste todos los ganchos de hoy. Mañana podés seguir.")
            } catch {
                errorMessage = error.localizedDescription
            }
            requesting = nil
        }
    }
}
