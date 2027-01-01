import LumbreCore
import LumbreDesign
import SwiftUI

/// Desde un hallazgo: el link para pasárselo a alguien, que lo cruza con uno suyo.
struct SharedHookInviteSheet: View {
    let concept: Concept

    @Environment(\.api) private var api
    @Environment(AppModel.self) private var appModel
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var invite: SharedHookInvite?
    @State private var isCreating = false
    @State private var errorMessage: String?
    @State private var isAskingAccount = false
    @State private var isAskingConsent = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Space.s6) {
                    header
                    VStack(alignment: .leading, spacing: Space.s2) {
                        Text("Lo que va a ver")
                            .lumbreSectionTitle()
                            .accessibilityAddTraits(.isHeader)
                        SharedHookSideCard(label: String(localized: "Tu hallazgo"),
                                           side: SharedHookSide(title: concept.title, principle: concept.principle, name: nil))
                        SharedHookPrivacyNote(text: "Solo viajan el título y el principio de este hallazgo. Tus notas, la fuente y el resto de tu Colección, no. Antes de aceptar, la otra persona ve solo el título.")
                    }
                    if appModel.isGuest {
                        guestBlock
                    } else if let invite {
                        ready(invite)
                    } else {
                        SharedHookNameField(name: $name)
                        createButton
                    }
                    if let errorMessage {
                        ActionNotice(text: "\(errorMessage)", symbol: "exclamationmark.triangle.fill", color: Palette.danger)
                    }
                }
                .padding(.horizontal, Space.s4)
                .padding(.top, Space.s2)
                .padding(.bottom, Space.s8)
            }
            .background(Palette.bg)
            .navigationTitle(Text(verbatim: ""))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { SheetCloseToolbarItem { dismiss() } }
        }
        .onAppear { Analytics.screen("shared_hook_invite") }
        .sheet(isPresented: $isAskingAccount) { CreateAccountSheet() }
        .sheet(isPresented: $isAskingConsent) {
            AIConsentSheet { granted in
                AIConsent.record(granted, api: api)
                isAskingConsent = false
                if granted { create() }
            }
        }
    }

    /// El único rosa de la hoja: el ojo del cuervo.
    private var header: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            Text("Hacé gancho con alguien")
                .lumbreDisplay(.title2)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            HStack(alignment: .top, spacing: Space.s4) {
                VStack(alignment: .leading, spacing: Space.s2) {
                    Text("Ando en grupos chicos, casi siempre de tres o cuatro. Pasale este hallazgo a alguien: lo cruza con uno suyo y sale un gancho de los dos.")
                        .font(.body)
                        .foregroundStyle(Palette.ink)
                        .fixedSize(horizontal: false, vertical: true)
                    Text("Los cuervos de Nueva Caledonia andan en grupos de 2 a 30, casi siempre chicos, que parecen familias (Kenward y otros, 2004).")
                        .font(.footnote)
                        .foregroundStyle(Palette.inkMuted)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
                CrowPose(eyeLit: true)
                    .frame(width: 56)
                    .accessibilityHidden(true)
            }
        }
    }

    private var guestBlock: some View {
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
    }

    private var createButton: some View {
        Button(action: create) {
            if isCreating {
                CrowLoader(width: 30, ink: Palette.onAccent)
            } else {
                Text("Crear el link")
            }
        }
        .buttonStyle(.lumbre(.primary, fullWidth: true))
        .lumbreBusy(isCreating)
        .disabled(isCreating)
    }

    private func ready(_ invite: SharedHookInvite) -> some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            ShareLink(item: Self.shareText(invite.link)) {
                Label { Text("Mandar el link") } icon: { BrandIcon(.hook) }
            }
            .buttonStyle(.lumbre(.primary, fullWidth: true))
            Text("Vence el \(invite.expiresAt.formatted(.dateTime.day().month(.wide))) y lo usa una sola persona. El gancho queda en Proyectos › Con alguien, para los dos.")
                .font(.footnote)
                .foregroundStyle(Palette.inkMuted)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    /// El texto que va con el link. No lleva el título del hallazgo: eso lo cuenta la persona si quiere.
    static func shareText(_ link: URL) -> String {
        SharedHookLink.shareText(
            link: link,
            storeLink: StoreLinks.appStore(campaign: "shared_hook"),
            intro: String(localized: "Hagamos un gancho en Lumbre: cruzá uno de tus hallazgos con uno mío."),
            storeLine: String(localized: "¿No tenés Lumbre? Bajala y después abrí el link:")
        )
    }

    private func create() {
        guard !isCreating else { return }
        guard AIConsent.isGranted else {
            isAskingConsent = true
            return
        }
        isCreating = true
        errorMessage = nil
        let cleanName = SharedHookLink.cleanName(name)
        Task {
            do {
                invite = try await api.createSharedHookInvite(conceptID: concept.id, name: cleanName)
                Analytics.track(.sharedHookInviteCreated(withName: cleanName != nil))
                appModel.dataChanged()
            } catch LumbreAPIError.accountRequired {
                isAskingAccount = true
            } catch {
                errorMessage = (error as? LumbreAPIError)?.errorDescription ?? LumbreAPIError.unexpected.errorDescription
            }
            isCreating = false
        }
    }
}
