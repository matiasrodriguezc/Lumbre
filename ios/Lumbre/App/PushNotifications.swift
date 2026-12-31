import LumbreCore
import os
import SwiftUI
import UIKit
import UserNotifications

private let logger = Logger(subsystem: "com.matiasrodriguezc.lumbre", category: "push")

/// Delegado de la app: registra el token de APNs, abre la chispa al tocar una notificación
/// y escucha las transacciones de StoreKit. Es dueño del backend y del estado global para que
/// una notificación que abre la app en frío tenga a quién avisarle.
@MainActor
final class AppDelegate: NSObject, UIApplicationDelegate, @preconcurrency UNUserNotificationCenterDelegate {
    let api: any LumbreAPI = AppEnvironment.api
    let appModel = AppModel()
    let purchases: any PurchaseService = LumbreApp.makePurchaseService()

    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        purchases.startObservingTransactions()
        Task {
            // Si ya dio permiso antes, el token puede haber cambiado: se vuelve a registrar en cada arranque.
            if await PushPermission.status() == .authorized {
                application.registerForRemoteNotifications()
            }
        }
        return true
    }

    func application(_ application: UIApplication, didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data) {
        let token = deviceToken.map { String(format: "%02x", $0) }.joined()
        #if DEBUG
        let sandbox = true
        #else
        let sandbox = false
        #endif
        let api = api
        Task {
            do {
                try await api.registerPushToken(token, sandbox: sandbox)
            } catch {
                logger.error("No se pudo registrar el token de push: \(String(describing: error), privacy: .public)")
            }
        }
    }

    func application(_ application: UIApplication, didFailToRegisterForRemoteNotificationsWithError error: Error) {
        // En el simulador y sin la capability de push (falta la cuenta de Apple Developer) esto es esperable.
        logger.notice("APNs no disponible: \(error.localizedDescription, privacy: .public)")
    }

    // MARK: UNUserNotificationCenterDelegate

    /// Con la app abierta, la chispa del día se muestra igual como banner.
    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        [.banner, .sound, .list]
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse) async {
        let content = response.notification.request.content
        let userInfo = content.userInfo
        let type = (userInfo["type"] as? String) ?? "daily_spark"
        let minutes = Int(Date.now.timeIntervalSince(response.notification.date) / 60)
        Analytics.track(.notificationOpened(type: type, minutesAfterSent: max(0, minutes)))

        // Las push sin gancho (resumen semanal, seguimiento, volver sin culpa `comeback` y la semana liviana
        // `weekly_nudge`) abren Hoy.
        if let rawID = userInfo["spark_id"] as? String, let sparkID = UUID(uuidString: rawID) {
            appModel.open(.spark(sparkID, entry: "push"))
        } else {
            appModel.open(.today)
        }
    }
}

/// Permiso de notificaciones.
enum PushPermission {
    static func status() async -> UNAuthorizationStatus {
        await UNUserNotificationCenter.current().notificationSettings().authorizationStatus
    }

    /// Pide el permiso del sistema si todavía no se pidió. Devuelve si quedó aceptado y si se mostró el pedido del sistema.
    /// Si acepta, registra el dispositivo en APNs.
    @MainActor
    static func request() async -> (granted: Bool, systemPromptShown: Bool) {
        let before = await status()
        guard before == .notDetermined else {
            let granted = before == .authorized || before == .provisional
            if granted { UIApplication.shared.registerForRemoteNotifications() }
            return (granted, false)
        }
        let granted = (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge])) ?? false
        if granted { UIApplication.shared.registerForRemoteNotifications() }
        return (granted, true)
    }
}

/// Notificación local de respaldo a la hora del gancho, para que el loop funcione sin APNs mientras no hay claves
/// (paso 32, H1). Cuando el backend mande la push diaria, se apaga con el flag `local_spark_reminder` para no avisar
/// dos veces.
///
/// Auditoría del 31/12/2026: antes era un aviso que se repetía todos los días para siempre, y pisaba la regla del
/// backend de callarse después de 5 avisos sin abrir (`push_quiet_after`, G4). Ahora son avisos sueltos para los
/// próximos 5 días, que se vuelven a programar cada vez que se abre la app: si la persona no entra en 5 días, dejan
/// de sonar solos, como la push. El de hoy se saca cuando ya abrió el gancho del día.
enum SparkReminder {
    /// El identificador del aviso que se repetía (versiones anteriores): se borra al reprogramar.
    static let legacyIdentifier = "daily-spark-local"
    /// Como `push_quiet_after` del backend.
    static let quietAfter = 5

    /// Programa los avisos de los próximos días. No hace nada sin permiso o con el flag apagado.
    /// `openedToday`: el gancho de hoy ya se abrió, así que hoy no avisa.
    static func schedule(at time: SparkTime, openedToday: Bool = false, now: Date = .now) async {
        let center = UNUserNotificationCenter.current()
        await cancelAll()
        guard FeatureFlag.localSparkReminder.isEnabled else { return }
        let status = await center.notificationSettings().authorizationStatus
        guard status == .authorized || status == .provisional else { return }

        let content = UNMutableNotificationContent()
        content.title = String(localized: "Tu gancho de hoy está listo")
        content.body = String(localized: "Dos hallazgos de tu colección se conectaron. Entrá a ver qué gancho salió.")
        content.sound = .default
        content.userInfo = ["type": "daily_spark"]

        for date in fireDates(at: time, openedToday: openedToday, now: now) {
            let components = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: date)
            let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
            do {
                try await center.add(UNNotificationRequest(identifier: identifier(for: date), content: content, trigger: trigger))
            } catch {
                logger.error("No se pudo programar el aviso local: \(error.localizedDescription, privacy: .public)")
            }
        }
    }

    /// Las próximas `quietAfter` horas del gancho, desde ahora. Hoy entra solo si la hora no pasó y no lo abrió.
    static func fireDates(at time: SparkTime, openedToday: Bool, now: Date = .now, calendar: Calendar = .current) -> [Date] {
        var dates: [Date] = []
        var offset = 0
        while dates.count < quietAfter, offset <= quietAfter {
            defer { offset += 1 }
            guard let day = calendar.date(byAdding: .day, value: offset, to: now),
                  let date = calendar.date(bySettingHour: time.hour, minute: time.minute, second: 0, of: day), date > now else { continue }
            if offset == 0, openedToday { continue }
            dates.append(date)
        }
        return dates
    }

    /// Ya abrió el gancho del día: el aviso de hoy sobra.
    static func todayOpened() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [identifier(for: .now)])
    }

    static func cancel() {
        Task { await cancelAll() }
    }

    private static func cancelAll() async {
        let center = UNUserNotificationCenter.current()
        let pending = await center.pendingNotificationRequests().map(\.identifier).filter { $0.hasPrefix(legacyIdentifier) }
        center.removePendingNotificationRequests(withIdentifiers: pending + [legacyIdentifier])
    }

    private static func identifier(for date: Date) -> String {
        let day = Calendar.current.dateComponents([.year, .month, .day], from: date)
        return "\(legacyIdentifier)-\(day.year ?? 0)-\(day.month ?? 0)-\(day.day ?? 0)"
    }
}
