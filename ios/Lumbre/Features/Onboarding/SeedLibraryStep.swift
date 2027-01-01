import LumbreCore
import LumbreDesign
import SwiftUI

// MARK: - Semillas de un toque

/// Paso de semillas del onboarding corto (auditoría G1, flag `short_onboarding`): se eligen hallazgos de ejemplo de la
/// biblioteca con un toque; escribir uno propio (o pegarlo) e importar notas quedan como opciones. Se puede saltear:
/// Hoy muestra entonces la biblioteca en su estado vacío.
struct SeedLibraryStepView: View {
    @Environment(OnboardingModel.self) private var model
    @Environment(AppModel.self) private var appModel
    @Environment(\.api) private var api
    @State private var saveError: String?
    @State private var writesOwn = false

    var body: some View {
        OnboardingScaffold(step: .seeds, title: "Tus primeros hallazgos",
                           subtitle: "Tocá los que te llamen la atención, mejor de mundos distintos. Con estos sale tu primer gancho.") {
            VStack(alignment: .leading, spacing: Space.s4) {
                // Cada hallazgo suma una ramita a la pila (paso 95e). Sin ninguno, no ocupa lugar.
                if model.filledSeedCount > 0 {
                    TwigPile(count: model.filledSeedCount)
                        .frame(maxWidth: .infinity)
                        .transition(.opacity)
                }
                SeedLibraryPicker(
                    fields: model.libraryFields,
                    isPicked: model.isPicked,
                    canPickMore: model.canPickMore,
                    onToggle: { id in withAnimation(.snappy) { model.togglePick(id) } }
                )
                hint
                ownSeed
                if FeatureFlag.importNotes.isEnabled {
                    Button {
                        appModel.presentImport()
                    } label: {
                        Label { Text("Importar mis notas") } icon: { BrandIcon(.twig) }
                    }
                    .buttonStyle(.lumbre(.ghost))
                    .accessibilityHint(Text("Markdown, Obsidian o Apple Notes"))
                }
            }
            // Mientras se guardan, la lista queda quieta: un toque en el medio no cambia lo que se está guardando.
            .disabled(model.isSavingSeeds)
        } footer: {
            if model.filledSeedCount == 0 {
                Button("Saltear") { model.complete(.seeds) }
                    .buttonStyle(.lumbre(.secondary, fullWidth: true))
            } else {
                Button {
                    Task { await saveAndContinue() }
                } label: {
                    if model.isSavingSeeds {
                        CrowLoader(width: 30, ink: Palette.onAccent)
                            .accessibilityLabel(Text("Guardando"))
                    } else {
                        Text(buttonTitle)
                    }
                }
                .buttonStyle(.lumbre(.primary, fullWidth: true))
                .lumbreBusy(model.isSavingSeeds)
            }
        }
        .alert("No se pudo guardar", isPresented: Binding(get: { saveError != nil }, set: { if !$0 { saveError = nil } })) {
            Button("Entendido", role: .cancel) {}
        } message: {
            Text(saveError ?? "")
        }
    }

    /// Una línea bajo la lista, según lo elegido: cruzar mundos, el tope, o nada.
    @ViewBuilder
    private var hint: some View {
        let text: LocalizedStringKey? = if !model.canPickMore {
            "Con seis alcanza para empezar. Después sumás los tuyos desde Capturar."
        } else if model.pickedSeeds.count >= 2 && model.pickedFieldCount == 1 {
            "Sumá uno de otro campo: los cruces entre mundos lejanos dan mejores ganchos."
        } else {
            nil
        }
        if let text {
            Text(text)
                .font(.footnote)
                .foregroundStyle(Palette.inkMuted)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    /// Escribir (o pegar) uno propio, plegado hasta que se lo pide.
    @ViewBuilder
    private var ownSeed: some View {
        if writesOwn || model.seeds[0].isFilled {
            SeedCard(index: 0)
        } else {
            Button {
                withAnimation(.snappy) { writesOwn = true }
            } label: {
                Label { Text("Escribir o pegar uno propio") } icon: { BrandIcon(.feather) }
            }
            .buttonStyle(.lumbre(.ghost))
        }
    }

    private var buttonTitle: LocalizedStringKey {
        let pending = model.pendingSeedCount
        if pending == 0 { return "Continuar" }
        return pending == 1 ? "Guardar hallazgo y seguir" : "Guardar \(pending) hallazgos y seguir"
    }

    private func saveAndContinue() async {
        do {
            try await model.saveSeeds(api: api)
            model.complete(.seeds)
        } catch {
            saveError = error.localizedDescription
        }
    }
}

// MARK: - La biblioteca

/// Los campos como filtros y, debajo, los hallazgos de ejemplo del campo elegido. Se usa en el onboarding y en el
/// estado vacío de Hoy.
struct SeedLibraryPicker: View {
    let fields: [LibraryField]
    let isPicked: (LibrarySeed.ID) -> Bool
    let canPickMore: Bool
    let onToggle: (LibrarySeed.ID) -> Void

    @State private var fieldID: LibraryField.ID?

    private var field: LibraryField? {
        fields.first { $0.id == fieldID } ?? fields.first
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: Space.s2) {
                    ForEach(fields) { item in
                        let isOn = item.id == field?.id
                        let count = item.seeds.filter { isPicked($0.id) }.count
                        Button {
                            withAnimation(.snappy) { fieldID = item.id }
                        } label: {
                            LumbreChip(count > 0 ? "\(item.name) · \(count)" : item.name, variant: isOn ? .on : .select)
                                .frame(minHeight: 44)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(Text(item.name))
                        .accessibilityValue(count > 0 ? Text("\(count) elegidos") : Text(""))
                        .accessibilityAddTraits(isOn ? .isSelected : [])
                    }
                }
            }
            .contentMargins(.horizontal, Space.s4, for: .scrollContent)
            .padding(.horizontal, -Space.s4)

            if let field {
                VStack(spacing: Space.s2) {
                    ForEach(field.seeds) { seed in
                        SeedLibraryRow(seed: seed, isPicked: isPicked(seed.id), isEnabled: isPicked(seed.id) || canPickMore) {
                            onToggle(seed.id)
                        }
                    }
                }
                .id(field.id)
                .transition(.opacity)
            }
        }
    }
}

/// Un hallazgo de ejemplo: título, la idea en una frase y la marca de elegido.
private struct SeedLibraryRow: View {
    let seed: LibrarySeed
    let isPicked: Bool
    let isEnabled: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(alignment: .top, spacing: Space.s3) {
                VStack(alignment: .leading, spacing: Space.s1) {
                    Text(seed.title)
                        .font(.headline)
                        .foregroundStyle(Palette.ink)
                    Text(seed.thesis)
                        .font(.subheadline)
                        .foregroundStyle(Palette.inkMuted)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                SelectionMark(isSelected: isPicked)
            }
            .padding(Space.s4)
            .background(Palette.surface, in: RoundedRectangle(cornerRadius: Radius.md, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled)
        .opacity(isEnabled ? 1 : 0.5)
        .sensoryFeedback(.selection, trigger: isPicked)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isPicked ? [.isButton, .isSelected] : .isButton)
    }
}

// MARK: - Desde Hoy vacío

/// Hoy sin material (por ejemplo, si se salteó el paso de semillas): un botón que abre la biblioteca de ejemplos.
/// Solo con el flag `short_onboarding`.
struct SeedLibraryShortcut: View {
    @State private var isShowing = false

    var body: some View {
        if FeatureFlag.shortOnboarding.isEnabled {
            Button("Elegir hallazgos de ejemplo") { isShowing = true }
                .buttonStyle(.lumbre(.primary))
                .sheet(isPresented: $isShowing) { SeedLibrarySheet() }
        }
    }
}

/// La biblioteca en una hoja: elegir y guardar, sin pasar por el onboarding.
struct SeedLibrarySheet: View {
    @Environment(AppModel.self) private var appModel
    @Environment(\.api) private var api
    @Environment(\.dismiss) private var dismiss
    @State private var picked: [LibrarySeed.ID] = []
    /// Los que ya se guardaron, por si falla uno en el medio y se reintenta.
    @State private var saved: Set<LibrarySeed.ID> = []
    @State private var isSaving = false
    @State private var saveError: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Space.s4) {
                    Text("Tocá los que te llamen la atención, mejor de mundos distintos. Con estos sale tu primer gancho.")
                        .font(.body)
                        .foregroundStyle(Palette.inkMuted)
                        .fixedSize(horizontal: false, vertical: true)
                    if !picked.isEmpty {
                        TwigPile(count: picked.count)
                            .frame(maxWidth: .infinity)
                    }
                    SeedLibraryPicker(
                        fields: SeedLibrary.fields(for: appModel.profile?.creativeProfiles ?? []),
                        isPicked: { picked.contains($0) },
                        canPickMore: picked.count < OnboardingModel.maxPicks,
                        onToggle: toggle
                    )
                    // Mientras se guardan, la lista queda quieta.
                    .disabled(isSaving)
                    if let saveError {
                        ActionNotice(text: "\(saveError)", symbol: "exclamationmark.triangle.fill", color: Palette.danger)
                    }
                }
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s6)
            }
            .safeAreaInset(edge: .bottom) {
                Button {
                    Task { await save() }
                } label: {
                    if isSaving {
                        CrowLoader(width: 30, ink: Palette.onAccent)
                            .accessibilityLabel(Text("Guardando"))
                    } else if picked.count <= 1 {
                        // Sin elegir, el botón queda apagado: "Guardar 0 hallazgos" no se lee bien.
                        Text("Guardar hallazgo")
                    } else {
                        Text("Guardar \(picked.count) hallazgos")
                    }
                }
                .buttonStyle(.lumbre(.primary, fullWidth: true))
                .disabled(picked.isEmpty)
                .lumbreBusy(isSaving)
                .padding(.horizontal, Space.s4)
                .padding(.top, Space.s3)
                .padding(.bottom, Space.s2)
                .background(Palette.surface)
            }
            .background(Palette.surface)
            .navigationTitle("Hallazgos de ejemplo")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                SheetCloseToolbarItem { dismiss() }
            }
            .onAppear { Analytics.screen("seed_library") }
        }
        .presentationDetents([.large])
    }

    private func toggle(_ id: LibrarySeed.ID) {
        if let index = picked.firstIndex(of: id) {
            picked.remove(at: index)
        } else if picked.count < OnboardingModel.maxPicks {
            picked.append(id)
        }
    }

    private func save() async {
        isSaving = true
        saveError = nil
        defer { isSaving = false }
        do {
            for (offset, id) in picked.enumerated() where !saved.contains(id) {
                guard let (seed, field) = SeedLibrary.seed(id) else { continue }
                try await SeedLibrary.save(seed, in: field, api: api)
                saved.insert(id)
                Analytics.track(.seedIdeaAdded(index: offset + 1, input: "library_today"))
            }
            appModel.dataChanged()
            dismiss()
            appModel.showToast(String(localized: "Hallazgos guardados"))
        } catch {
            saveError = error.localizedDescription
        }
    }
}

#if DEBUG
#Preview("Semillas de un toque") {
    let model = OnboardingModel(profile: nil)
    model.profiles = [.software, .business]
    return NavigationStack { SeedLibraryStepView() }
        .environment(model)
        .environment(AppModel())
        .preferredColorScheme(.light)
}
#endif
