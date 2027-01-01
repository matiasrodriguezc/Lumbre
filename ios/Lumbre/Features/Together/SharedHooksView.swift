import LumbreCore
import LumbreDesign
import SwiftUI

/// Proyectos › Con alguien: los ganchos hechos con otra persona y los links que esperan.
/// Va en Proyectos y no en Hoy: Hoy tiene un solo protagonista (el gancho del día) y esto se visita cuando uno quiere.
struct SharedHooksView: View {
    @Environment(\.api) private var api
    @Environment(\.dataVersion) private var dataVersion
    @State private var hooks: [SharedHook]?
    @State private var loadError: Error?

    var body: some View {
        Group {
            if let hooks {
                list(hooks)
            } else if let loadError {
                ScrollView { LoadErrorView(error: loadError) { Task { await load() } } }
            } else {
                ScrollView { CrowLoadingScreen() }
            }
        }
        .neuralBackground()
        .navigationTitle("Con alguien")
        .navigationBarTitleDisplayMode(.large)
        .task(id: dataVersion) { await load() }
        .crowRefreshable { await load() }
        .onAppear { Analytics.screen("shared_hooks") }
    }

    private func list(_ hooks: [SharedHook]) -> some View {
        let ready = hooks.filter(\.isReady)
        let waiting = hooks.filter { $0.status == .waiting }
        return ScrollView {
            VStack(alignment: .leading, spacing: Space.s6) {
                Text("Ganchos entre un hallazgo tuyo y uno de otra persona. Cada uno ve solo el título y el principio del otro.")
                    .font(.footnote)
                    .foregroundStyle(Palette.inkMuted)
                    .fixedSize(horizontal: false, vertical: true)
                if ready.isEmpty && waiting.isEmpty {
                    Text("Todavía no hiciste ganchos con nadie. Abrí un hallazgo y tocá «Hacé gancho con alguien».")
                        .font(.body)
                        .foregroundStyle(Palette.ink)
                        .fixedSize(horizontal: false, vertical: true)
                }
                if !ready.isEmpty {
                    VStack(alignment: .leading, spacing: 0) {
                        ForEach(ready) { hook in
                            NavigationLink(value: SharedHookRoute.detail(hook)) {
                                readyRow(hook)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                if !waiting.isEmpty {
                    VStack(alignment: .leading, spacing: Space.s2) {
                        Text("Esperando")
                            .lumbreSectionTitle()
                            .accessibilityAddTraits(.isHeader)
                        ForEach(waiting) { hook in
                            waitingRow(hook)
                        }
                    }
                }
            }
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s8)
        }
        .scrollBounceBehavior(.always)
    }

    private func readyRow(_ hook: SharedHook) -> some View {
        HStack(spacing: Space.s3) {
            VStack(alignment: .leading, spacing: 2) {
                Text(hook.title ?? "")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(Palette.ink)
                    .multilineTextAlignment(.leading)
                Text(subtitle(hook))
                    .font(.footnote)
                    .foregroundStyle(Palette.inkMuted)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            QuietChevron()
        }
        .padding(.vertical, Space.s3)
        .frame(minHeight: 44)
        .axonRow { BrandIcon(.hook).foregroundStyle(Palette.ink) }
        .contentShape(Rectangle())
    }

    private func waitingRow(_ hook: SharedHook) -> some View {
        HStack(spacing: Space.s3) {
            VStack(alignment: .leading, spacing: 2) {
                Text(hook.mine?.title ?? "")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(Palette.ink)
                Text("Vence el \(hook.expiresAt.formatted(.dateTime.day().month(.wide)))")
                    .font(.footnote)
                    .foregroundStyle(Palette.inkMuted)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if let link = hook.inviteLink {
                ShareLink(item: SharedHookInviteSheet.shareText(link)) {
                    Text("Reenviar")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Palette.ink)
                        .frame(minWidth: 44, minHeight: 44)
                }
                .accessibilityLabel(Text("Reenviar el link de \(hook.mine?.title ?? "")"))
            }
        }
        .padding(.vertical, Space.s2)
        .axonRow { BrandIcon(.twig).foregroundStyle(Palette.inkMuted) }
    }

    private func subtitle(_ hook: SharedHook) -> String {
        let day = (hook.acceptedAt ?? hook.createdAt).formatted(.dateTime.day().month(.abbreviated))
        if let name = hook.theirs?.name { return String(localized: "Con \(name) · \(day)") }
        return String(localized: "Con alguien · \(day)")
    }

    private func load() async {
        do {
            hooks = try await api.sharedHooks()
            loadError = nil
        } catch {
            if hooks == nil { loadError = error }
        }
    }
}

enum SharedHookRoute: Hashable {
    case list
    case detail(SharedHook)
}

/// Un gancho con alguien: el texto, los dos hallazgos y reportar.
struct SharedHookDetailView: View {
    let hook: SharedHook

    @Environment(\.api) private var api
    @State private var isAskingReport = false
    @State private var notice: LocalizedStringKey?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s5) {
                SharedHookContent(hook: hook)
                if let notice {
                    ActionNotice(text: notice)
                }
            }
            .padding(.horizontal, Space.s4)
            .padding(.top, Space.s2)
            .padding(.bottom, Space.s8)
        }
        .neuralBackground()
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button("Reportar este gancho") { isAskingReport = true }
                } label: {
                    BrandIcon(.sprig)
                }
                .accessibilityLabel(Text("Más"))
            }
            .withoutGlass()
        }
        .onAppear {
            Analytics.screen("shared_hook_detail")
            Analytics.track(.sharedHookOpened(role: hook.role.rawValue))
        }
        .sheet(isPresented: $isAskingReport) {
            ReportSheet(title: "Reportar este gancho") { reason in
                isAskingReport = false
                report(reason)
            } onCancel: {
                isAskingReport = false
            }
        }
    }

    private func report(_ reason: ReportReason) {
        Task {
            do {
                try await api.reportSharedHook(id: hook.id, reason: reason, note: nil)
                Analytics.track(.aiContentReported(object: "shared_hook", reason: reason))
                notice = "Reporte enviado"
            } catch {
                notice = "No se pudo enviar el reporte. Probá de nuevo."
            }
        }
    }
}

extension View {
    /// La lista y el detalle de "Con alguien", apilados en el `NavigationStack` de Proyectos.
    func sharedHookDestinations() -> some View {
        navigationDestination(for: SharedHookRoute.self) { route in
            Group {
                switch route {
                case .list: SharedHooksView()
                case .detail(let hook): SharedHookDetailView(hook: hook)
                }
            }
            .brandBackButton()
        }
    }
}
