import LumbreCore
import LumbreDesign
import Observation
import SwiftUI

/// El link de "Hacé gancho con alguien" que abrió la persona (`lumbre://hook-with/<token>`). Queda guardado hasta que
/// la app está lista para mostrarlo: si todavía no terminó el onboarding, aparece apenas lo termina.
@MainActor
@Observable
final class SharedHookInbox {
    static let shared = SharedHookInbox()
    private static let storageKey = "sharedHook.pendingToken"

    var token: String? {
        didSet { UserDefaults.standard.set(token, forKey: Self.storageKey) }
    }

    private init() {
        token = UserDefaults.standard.string(forKey: Self.storageKey)
    }

    func receive(_ token: String) {
        guard FeatureFlag.sharedHook.isEnabled, SharedHookLink.isValidToken(token) else { return }
        self.token = token
    }
}

/// Presenta la hoja para aceptar el link, cuando ya hay perfil y terminó el onboarding.
struct SharedHookInboxPresenter: ViewModifier {
    @Environment(AppModel.self) private var appModel
    @State private var inbox = SharedHookInbox.shared

    private var isReady: Bool { appModel.profile != nil && !appModel.needsOnboarding }

    func body(content: Content) -> some View {
        content.sheet(item: Binding(
            get: { isReady ? inbox.token.map(SharedHookToken.init) : nil },
            set: { if $0 == nil { inbox.token = nil } }
        )) { item in
            SharedHookAcceptSheet(token: item.id)
        }
    }
}

struct SharedHookToken: Identifiable, Hashable {
    let id: String
}

extension View {
    /// Abre los links de "Hacé gancho con alguien". Va una vez, en la raíz.
    func sharedHookInbox() -> some View {
        modifier(SharedHookInboxPresenter())
    }
}

// MARK: - Piezas comunes

/// Un lado del gancho: el título y el principio, lo único que se comparte.
struct SharedHookSideCard: View {
    let label: String
    let side: SharedHookSide

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s1) {
            Text(label)
                .font(.caption.weight(.medium))
                .textCase(.uppercase)
                .tracking(0.8)
                .foregroundStyle(Palette.inkMuted)
            Text(side.title)
                .font(.body.weight(.semibold))
                .foregroundStyle(Palette.ink)
                .fixedSize(horizontal: false, vertical: true)
            if let principle = side.principle, !principle.isEmpty {
                Text(principle)
                    .font(.callout)
                    .foregroundStyle(Palette.inkMuted)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(Space.s4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.surface, in: RoundedRectangle(cornerRadius: Radius.md, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

/// El gancho entre los dos: el texto y los dos hallazgos, con quién lo hizo.
struct SharedHookContent: View {
    let hook: SharedHook

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s5) {
            VStack(alignment: .leading, spacing: Space.s3) {
                Text(partnerLine)
                    .font(.caption.weight(.medium))
                    .textCase(.uppercase)
                    .tracking(0.8)
                    .foregroundStyle(Palette.inkMuted)
                Text(hook.title ?? "")
                    .lumbreDisplay(.title2)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                Text(hook.body ?? "")
                    .font(.body)
                    .foregroundStyle(Palette.ink)
                    .fixedSize(horizontal: false, vertical: true)
                    .textSelection(.enabled)
            }
            VStack(alignment: .leading, spacing: Space.s2) {
                Text("Los dos hallazgos")
                    .lumbreSectionTitle()
                    .accessibilityAddTraits(.isHeader)
                if let mine = hook.mine {
                    SharedHookSideCard(label: String(localized: "El tuyo"), side: mine)
                }
                if let theirs = hook.theirs {
                    SharedHookSideCard(label: Self.theirLabel(theirs), side: theirs)
                }
                Text("Cada uno ve solo el título y el principio del hallazgo del otro. Nada más de su Colección.")
                    .font(.footnote)
                    .foregroundStyle(Palette.inkMuted)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var partnerLine: String {
        if let name = hook.theirs?.name { return String(localized: "Con \(name)") }
        return String(localized: "Con alguien")
    }

    static func theirLabel(_ side: SharedHookSide) -> String {
        side.name.map { String(localized: "El de \($0)") } ?? String(localized: "El de la otra persona")
    }
}

/// "Qué ve la otra persona": se dice antes de compartir nada.
struct SharedHookPrivacyNote: View {
    let text: LocalizedStringKey

    var body: some View {
        HStack(alignment: .top, spacing: Space.s2) {
            BrandIcon(.leaf)
                .foregroundStyle(Palette.ink)
                .accessibilityHidden(true)
            Text(text)
                .font(.footnote)
                .foregroundStyle(Palette.inkMuted)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

/// El campo del nombre, opcional: cómo te ve la otra persona en este gancho.
struct SharedHookNameField: View {
    @Binding var name: String

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            Text("Tu nombre (opcional)")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Palette.ink)
            LumbreTextField("Cómo te conocen", text: $name)
                .textContentType(.givenName)
                .onChange(of: name) { _, value in
                    if value.count > SharedHookLink.nameLimit { name = String(value.prefix(SharedHookLink.nameLimit)) }
                }
            Text("Lo ve solo la otra persona, y solo en este gancho. Vacío, no ve ningún nombre.")
                .font(.footnote)
                .foregroundStyle(Palette.inkMuted)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
