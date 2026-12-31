import LumbreCore
import LumbreDesign
import SwiftUI
import UIKit

// MARK: - Principios propios (paso 101, flag own_principles)

/// Escribe o edita hasta 3 principios de criterio. El planificador los usa para preguntar, nunca para decidir.
/// `source`: `prompt` (el pedido después de 3 ideas con plan) o `profile`.
struct PrinciplesEditor: View {
    let source: String
    /// En la hoja del pedido: muestra "Cancelar". En el perfil se vuelve con la flecha.
    var onCancel: (() -> Void)?

    @Environment(AppModel.self) private var appModel
    @Environment(\.api) private var api
    @Environment(\.dismiss) private var dismiss
    @State private var drafts = ["", "", ""]
    @State private var isSaving = false
    @State private var errorMessage: String?
    @FocusState private var focused: Int?

    static let maxLength = 140

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s4) {
                QuillMark()
                Text("Dos o tres frases con las que decidís si una idea vale la pena. El planificador las usa para preguntarte, nunca para decidir por vos.")
                    .font(.callout)
                    .foregroundStyle(Palette.inkMuted)
                    .fixedSize(horizontal: false, vertical: true)
                ForEach(drafts.indices, id: \.self) { index in
                    field(index)
                }
                Text("Por ejemplo: «Nada que no pueda explicar en una frase» o «Primero lo que se puede probar esta semana».")
                    .font(.footnote)
                    .foregroundStyle(Palette.inkMuted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(Space.s4)
        }
        .neuralBackground()
        .navigationTitle("Tus principios")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if let onCancel {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") {
                        releaseKeyboard()
                        onCancel()
                    }
                }
                .withoutGlass()
            }
            ToolbarItem(placement: .confirmationAction) {
                if isSaving {
                    CrowLoader(width: 28)
                } else {
                    Button("Guardar") { Task { await save() } }
                        .disabled(!hasChanges)
                }
            }
            .withoutGlass()
        }
        .onAppear {
            Analytics.screen("principles")
            let current = appModel.profile?.principles ?? []
            drafts = (current + ["", "", ""]).prefix(3).map { $0 }
            if current.isEmpty { focused = 0 }
        }
        .alert("No se pudo guardar", isPresented: Binding(get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } })) {
            Button("Entendido", role: .cancel) {}
        } message: {
            Text(errorMessage ?? "")
        }
    }

    private func field(_ index: Int) -> some View {
        TextField(String(localized: "Principio \(index + 1)"), text: $drafts[index], axis: .vertical)
            .lineLimit(1...3)
            .focused($focused, equals: index)
            .submitLabel(index < 2 ? .next : .done)
            .onChange(of: drafts[index]) { _, value in
                // Con `axis: .vertical`, Enter escribe un salto de línea en vez de enviar: un principio es una sola
                // frase, así que el salto se saca y pasa al campo siguiente.
                var clean = value
                if clean.contains(where: \.isNewline) {
                    clean.removeAll(where: \.isNewline)
                    focused = index < 2 ? index + 1 : nil
                }
                if clean.count > Self.maxLength { clean = String(clean.prefix(Self.maxLength)) }
                if clean != value { drafts[index] = clean }
            }
            .padding(Space.s3)
            .background(Palette.surface, in: RoundedRectangle(cornerRadius: Radius.md))
            .overlay(RoundedRectangle(cornerRadius: Radius.md).stroke(Palette.border))
            .accessibilityHint(Text("Hasta \(Self.maxLength) caracteres."))
    }

    private var cleaned: [String] { ProfileUpdate.cleanPrinciples(drafts) }

    private var hasChanges: Bool {
        // Desde el pedido, guardar marca que ya se pidieron aunque no cambie nada; desde el perfil, solo si cambió.
        cleaned != (appModel.profile?.principles ?? []) || (source == "prompt" && !cleaned.isEmpty)
    }

    /// Soltar solo el FocusState no alcanza: al cerrar la hoja, UIKit deja el teclado abierto sobre el planificador.
    private func releaseKeyboard() {
        focused = nil
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }

    private func save() async {
        focused = nil
        isSaving = true
        defer { isSaving = false }
        do {
            let profile = try await api.updateProfile(ProfileUpdate(principles: cleaned, markPrinciplesAsked: true))
            appModel.setProfile(profile)
            Analytics.track(.principlesSaved(count: cleaned.count, source: source))
            releaseKeyboard()
            dismiss()
        } catch {
            errorMessage = ErrorContent(error).message
        }
    }
}

/// El pedido en el planificador, después de 3 ideas con plan: una sola vez. "Ahora no" no lo vuelve a mostrar;
/// los principios se pueden escribir después desde el perfil.
struct PrinciplesPromptCard: View {
    let plannedIdeas: Int
    let onWrite: () -> Void
    let onDismiss: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            Text("Ya planificaste tres ideas")
                .lumbreSectionTitle()
                .foregroundStyle(Palette.ink)
            Text("¿Con qué criterio decidís si una idea vale la pena? Escribí dos o tres principios y el planificador los va a usar para preguntarte.")
                .font(.callout)
                .foregroundStyle(Palette.inkMuted)
                .fixedSize(horizontal: false, vertical: true)
            ViewThatFits(in: .horizontal) {
                HStack(spacing: Space.s2) { buttons }
                VStack(alignment: .leading, spacing: Space.s2) { buttons }
            }
        }
        .padding(Space.s4)
        .background(Palette.surface, in: RoundedRectangle(cornerRadius: Radius.lg))
        .overlay(RoundedRectangle(cornerRadius: Radius.lg).stroke(Palette.border))
        .padding(.top, Space.s2)
        .onAppear { Analytics.track(.principlesPromptShown(plannedIdeas: plannedIdeas)) }
    }

    @ViewBuilder private var buttons: some View {
        Button("Escribirlos", action: onWrite)
            .buttonStyle(.lumbre(.primary))
        Button("Ahora no", action: onDismiss)
            .buttonStyle(.lumbre(.secondary))
    }
}
