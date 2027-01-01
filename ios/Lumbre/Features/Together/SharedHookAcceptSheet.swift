import LumbreCore
import LumbreDesign
import SwiftUI

/// Quien abre el link: ve el título del hallazgo que le pasaron, elige uno de los suyos y sale el gancho de los dos.
struct SharedHookAcceptSheet: View {
    let token: String

    @Environment(\.api) private var api
    @Environment(AppModel.self) private var appModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var phase: Phase = .loading
    @State private var concepts: [Concept]?
    @State private var selected: Concept.ID?
    @State private var name = ""
    @State private var errorMessage: String?
    @State private var isAskingAccount = false
    @State private var isAskingConsent = false

    enum Phase: Equatable {
        case loading
        case preview(SharedHookPreview)
        case making(SharedHookPreview)
        case done(SharedHook)
        case failed
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                content
                    .padding(.horizontal, Space.s4)
                    .padding(.top, Space.s2)
                    .padding(.bottom, Space.s8)
                    .frame(maxWidth: 640, alignment: .leading)
            }
            .background(Palette.bg)
            // El botón queda a mano aunque la lista de hallazgos sea larga.
            .safeAreaInset(edge: .bottom) {
                if showsMakeButton {
                    makeButton
                        .padding(.horizontal, Space.s4)
                        .padding(.vertical, Space.s3)
                        .background(Palette.bg)
                }
            }
            .navigationTitle(Text(verbatim: ""))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                SheetCloseToolbarItem(isDisabled: isMaking) { dismiss() }
            }
            .animation(reduceMotion ? nil : .snappy, value: phase)
        }
        .interactiveDismissDisabled(isMaking)
        .task { await loadPreview() }
        .onAppear { Analytics.screen("shared_hook_accept") }
        .onChange(of: appModel.isGuest) { _, isGuest in
            if !isGuest { Task { await loadConcepts() } }
        }
        .sheet(isPresented: $isAskingAccount) { CreateAccountSheet() }
        .sheet(isPresented: $isAskingConsent) {
            AIConsentSheet { granted in
                AIConsent.record(granted, api: api)
                isAskingConsent = false
                if granted { make() }
            }
        }
    }

    private var showsMakeButton: Bool {
        guard case .preview(let preview) = phase, preview.state == .open, !appModel.isGuest else { return false }
        return concepts?.isEmpty == false
    }

    private var makeButton: some View {
        Button(action: make) {
            Label { Text("Hacé gancho") } icon: { BrandIcon(.hook) }
        }
        .buttonStyle(.lumbre(.primary, fullWidth: true))
        .disabled(selected == nil)
    }

    private var isMaking: Bool {
        if case .making = phase { return true }
        return false
    }

    @ViewBuilder
    private var content: some View {
        switch phase {
        case .loading:
            CrowLoader()
                .frame(maxWidth: .infinity, minHeight: 320)
        case .failed:
            closed(String(localized: "No pudimos abrir este link. Probá de nuevo en un rato."))
        case .preview(let preview):
            switch preview.state {
            case .open: open(preview)
            case .expired: closed(String(localized: "Este link venció: duran \(SharedHookLink.inviteDays) días. Pedile uno nuevo a quien te lo pasó."))
            case .taken: closed(String(localized: "Este link ya lo usó otra persona. Cada link hace un solo gancho."))
            case .own: closed(String(localized: "Este link es tuyo. Mandáselo a alguien para que lo cruce con uno de sus hallazgos."))
            case .joined: closed(String(localized: "Ya hiciste este gancho. Está en Proyectos › Con alguien."))
            }
        case .making(let preview):
            VStack(spacing: Space.s4) {
                CrowLoader()
                Text("Cruzando «\(preview.title)» con el tuyo…")
                    .font(.body)
                    .foregroundStyle(Palette.inkMuted)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, minHeight: 320)
            .accessibilityElement(children: .combine)
        case .done(let hook):
            VStack(alignment: .leading, spacing: Space.s6) {
                SharedHookContent(hook: hook)
                Text("Queda en Proyectos › Con alguien, para los dos.")
                    .font(.footnote)
                    .foregroundStyle(Palette.inkMuted)
                Button("Listo") { dismiss() }
                    .buttonStyle(.lumbre(.primary, fullWidth: true))
            }
        }
    }

    // MARK: - Abierto

    private func open(_ preview: SharedHookPreview) -> some View {
        VStack(alignment: .leading, spacing: Space.s6) {
            VStack(alignment: .leading, spacing: Space.s3) {
                Text("Hacé gancho con alguien")
                    .lumbreDisplay(.title2)
                    .accessibilityAddTraits(.isHeader)
                HStack(alignment: .top, spacing: Space.s4) {
                    Text(preview.name.map { String(localized: "\($0) te pasó un hallazgo para cruzarlo con uno tuyo.") }
                         ?? String(localized: "Te pasaron un hallazgo para cruzarlo con uno tuyo."))
                        .font(.body)
                        .foregroundStyle(Palette.ink)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                    // El único rosa de la hoja.
                    CrowPose(eyeLit: true)
                        .frame(width: 56)
                        .accessibilityHidden(true)
                }
                VStack(alignment: .leading, spacing: Space.s1) {
                    Text(preview.name.map { String(localized: "El de \($0)") } ?? String(localized: "El que te pasaron"))
                        .font(.caption.weight(.medium))
                        .textCase(.uppercase)
                        .tracking(0.8)
                        .foregroundStyle(Palette.inkMuted)
                    Text(preview.title)
                        .font(.body.weight(.semibold))
                        .foregroundStyle(Palette.ink)
                        .fixedSize(horizontal: false, vertical: true)
                    Text("Su principio lo ves en el gancho.")
                        .font(.footnote)
                        .foregroundStyle(Palette.inkMuted)
                }
                .padding(Space.s4)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Palette.surface, in: RoundedRectangle(cornerRadius: Radius.md, style: .continuous))
                .accessibilityElement(children: .combine)
            }

            if appModel.isGuest {
                VStack(alignment: .leading, spacing: Space.s3) {
                    Text("Para hacer gancho con alguien necesitás una cuenta: así el gancho queda guardado para los dos.")
                        .font(.body)
                        .foregroundStyle(Palette.ink)
                        .fixedSize(horizontal: false, vertical: true)
                    Button("Crear cuenta") {
                        Analytics.track(.accountPromptShown(trigger: "shared_hook"))
                        isAskingAccount = true
                    }
                    .buttonStyle(.lumbre(.primary, fullWidth: true))
                }
            } else {
                picker
                SharedHookNameField(name: $name)
                if let errorMessage {
                    ActionNotice(text: "\(errorMessage)", symbol: "exclamationmark.triangle.fill", color: Palette.danger)
                }
            }
        }
    }

    @ViewBuilder
    private var picker: some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            Text("Elegí uno de los tuyos")
                .lumbreSectionTitle()
                .accessibilityAddTraits(.isHeader)
            SharedHookPrivacyNote(text: "Del tuyo viajan solo el título y el principio. Tus notas, la fuente y el resto de tu Colección, no.")
                .padding(.bottom, Space.s2)
            if let concepts {
                if concepts.isEmpty {
                    Text("Todavía no tenés hallazgos. Guardá uno y volvé a abrir el link.")
                        .font(.body)
                        .foregroundStyle(Palette.inkMuted)
                        .fixedSize(horizontal: false, vertical: true)
                } else {
                    VStack(spacing: 0) {
                        ForEach(concepts) { concept in
                            conceptRow(concept)
                        }
                    }
                }
            } else {
                CrowLoader(width: 40)
                    .frame(maxWidth: .infinity, minHeight: 80)
            }
        }
    }

    private func conceptRow(_ concept: Concept) -> some View {
        let isSelected = selected == concept.id
        return Button {
            selected = concept.id
        } label: {
            VStack(alignment: .leading, spacing: 2) {
                Text(concept.title)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(Palette.ink)
                    .multilineTextAlignment(.leading)
                Text(concept.categoryName)
                    .font(.footnote)
                    .foregroundStyle(Palette.inkMuted)
            }
            .padding(.vertical, Space.s2)
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .axonRow {
                BrandIcon(isSelected ? .hook : .twig)
                    .foregroundStyle(isSelected ? Palette.ink : Palette.inkMuted)
            }
            .padding(.horizontal, Space.s2)
            .background(isSelected ? Palette.surface : Color.clear, in: RoundedRectangle(cornerRadius: Radius.md, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }

    private func closed(_ message: String) -> some View {
        VStack(alignment: .leading, spacing: Space.s4) {
            Text("Hacé gancho con alguien")
                .lumbreDisplay(.title2)
                .accessibilityAddTraits(.isHeader)
            HStack(alignment: .top, spacing: Space.s4) {
                Text(message)
                    .font(.body)
                    .foregroundStyle(Palette.ink)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                CrowPose(eyeLit: false)
                    .frame(width: 56)
                    .accessibilityHidden(true)
            }
            Button("Entendido") { dismiss() }
                .buttonStyle(.lumbre(.secondary, fullWidth: true))
        }
    }

    // MARK: - Acciones

    private func loadPreview() async {
        do {
            let preview = try await api.sharedHookPreview(token: token)
            Analytics.track(.sharedHookLinkOpened(state: preview.state.rawValue))
            if preview.state == .joined, let id = preview.hookID,
               let hook = try? await api.sharedHooks().first(where: { $0.id == id }) {
                phase = .done(hook)
                return
            }
            phase = .preview(preview)
            if preview.state == .open, !appModel.isGuest { await loadConcepts() }
        } catch {
            phase = .failed
        }
    }

    private func loadConcepts() async {
        let all = (try? await api.concepts()) ?? []
        concepts = all.filter { !$0.isDraft }
    }

    private func make() {
        guard case .preview(let preview) = phase, let conceptID = selected else { return }
        guard AIConsent.isGranted else {
            isAskingConsent = true
            return
        }
        errorMessage = nil
        let cleanName = SharedHookLink.cleanName(name)
        phase = .making(preview)
        Task {
            do {
                let hook = try await api.acceptSharedHook(token: token, conceptID: conceptID, name: cleanName)
                Analytics.track(.sharedHookMade(withName: cleanName != nil))
                phase = .done(hook)
                appModel.dataChanged()
                AccessibilityNotification.Announcement(String(localized: "Gancho hecho")).post()
            } catch LumbreAPIError.accountRequired {
                phase = .preview(preview)
                isAskingAccount = true
            } catch {
                // El servidor dice por qué con un código que la app no traduce (vencido, tomado, propio): se vuelve a
                // mirar el link y se muestra su estado. Si sigue abierto, fue otra cosa (cupo, la IA).
                let fresh = try? await api.sharedHookPreview(token: token)
                if let fresh, fresh.state != .open {
                    phase = .preview(fresh)
                } else {
                    phase = .preview(fresh ?? preview)
                    errorMessage = (error as? LumbreAPIError)?.errorDescription ?? LumbreAPIError.unexpected.errorDescription
                }
            }
        }
    }
}
