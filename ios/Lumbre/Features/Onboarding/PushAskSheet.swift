import LumbreCore
import LumbreDesign
import SwiftUI

/// El permiso de avisos se pide después del primer reveal, cuando ya se vio qué es un gancho (auditoría G3, flag
/// `push_after_reveal`), y no en el onboarding. Una sola vez, y solo si el sistema todavía no lo preguntó.
@MainActor
@Observable
final class PushAsk {
    static let shared = PushAsk()

    var isPresented = false
    private static let askedKey = "pushAsk.asked"

    /// Se cerró el modal del reveal: si corresponde, aparece la hoja un momento después, cuando ya bajó el fundido.
    func revealClosed() {
        guard FeatureFlag.pushAfterReveal.isEnabled, !UserDefaults.standard.bool(forKey: Self.askedKey) else { return }
        Task {
            guard await PushPermission.status() == .notDetermined else {
                UserDefaults.standard.set(true, forKey: Self.askedKey)
                return
            }
            try? await Task.sleep(for: .milliseconds(700))
            UserDefaults.standard.set(true, forKey: Self.askedKey)
            isPresented = true
        }
    }
}

/// "¿Mañana te aviso a esta hora?": la hora del gancho (la del perfil, 08:00 si no se eligió) y el pedido del permiso.
struct PushAskSheet: View {
    @Environment(AppModel.self) private var appModel
    @Environment(\.api) private var api
    @Environment(\.dismiss) private var dismiss
    @State private var time = Date.now
    @State private var isRequesting = false

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s4) {
            // El ladeo: algo nuevo, un aviso.
            Crow(.tilt)
                .frame(width: 72)
                .padding(.top, Space.s5)
            Text("¿Mañana te aviso a esta hora?")
                .lumbreDisplay(.title2)
                .foregroundStyle(Palette.ink)
                .accessibilityAddTraits(.isHeader)
                .fixedSize(horizontal: false, vertical: true)
            Text("Un aviso por día, cuando sale tu gancho. Nada más.")
                .font(.body)
                .foregroundStyle(Palette.inkMuted)
                .fixedSize(horizontal: false, vertical: true)
            DatePicker("Hora del gancho", selection: $time, displayedComponents: .hourAndMinute)
                .font(.body)
                .foregroundStyle(Palette.ink)
                .frame(minHeight: 44)
            Spacer(minLength: 0)
            VStack(spacing: Space.s2) {
                Button {
                    Task { await allow() }
                } label: {
                    if isRequesting {
                        CrowLoader(width: 30, ink: Palette.onAccent)
                            .accessibilityLabel(Text("Guardando"))
                    } else {
                        Text("Avisame")
                    }
                }
                .buttonStyle(.lumbre(.primary, fullWidth: true))
                .lumbreBusy(isRequesting)
                Button("Ahora no") {
                    Analytics.track(.pushPermissionResponded(granted: false, systemPromptShown: false))
                    dismiss()
                }
                .buttonStyle(.lumbre(.secondary, fullWidth: true))
                Text("La podés cambiar en Perfil.")
                    .font(.footnote)
                    .foregroundStyle(Palette.inkMuted)
            }
            .disabled(isRequesting)
        }
        .padding(.horizontal, Space.s4)
        .padding(.bottom, Space.s2)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.surface)
        .presentationDetents([.medium, .large])
        .presentationCornerRadius(Radius.lg)
        .presentationBackground(Palette.surface)
        .onAppear {
            let current = appModel.profile?.sparkTime ?? .default
            time = Calendar.current.date(bySettingHour: current.hour, minute: current.minute, second: 0, of: .now) ?? .now
            Analytics.screen("push_ask")
            Analytics.track(.pushPermissionPrompted(context: "after_reveal"))
        }
    }

    private var selectedTime: SparkTime {
        let components = Calendar.current.dateComponents([.hour, .minute], from: time)
        return SparkTime(hour: components.hour ?? 8, minute: components.minute ?? 0)
    }

    /// Pide el permiso; si cambió la hora, la guarda en el perfil. El aviso local se programa con la hora final.
    private func allow() async {
        isRequesting = true
        defer { isRequesting = false }
        let result = await PushPermission.request()
        Analytics.track(.pushPermissionResponded(granted: result.granted, systemPromptShown: result.systemPromptShown))
        let chosen = selectedTime
        let current = appModel.profile?.sparkTime ?? .default
        if result.granted, chosen != current {
            Analytics.track(.sparkHourSet(hour: chosen.hour, isDefault: chosen == .default, context: "after_reveal"))
            if let profile = try? await api.updateProfile(ProfileUpdate(sparkTime: chosen, timezone: TimeZone.current.identifier)) {
                appModel.setProfile(profile)
            }
        }
        if result.granted {
            await SparkReminder.schedule(at: appModel.profile?.sparkTime ?? chosen)
        }
        dismiss()
    }
}

#if DEBUG
#Preview("¿Mañana te aviso?") {
    Color.clear
        .sheet(isPresented: .constant(true)) { PushAskSheet() }
        .environment(AppModel())
        .preferredColorScheme(.light)
}
#endif
