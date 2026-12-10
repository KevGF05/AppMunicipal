import BackgroundTasks
import UIKit
import UserNotifications

/// Avisos de tickets para el personal.
///
/// - En primer plano se consulta el servidor cada 30 segundos, igual que en Android.
/// - En segundo plano se usa BGAppRefreshTask. A diferencia de WorkManager, iOS decide
///   cuándo ejecutarla: 15 minutos es el mínimo solicitado, no un intervalo garantizado.
@MainActor
final class Notificaciones: NSObject, UNUserNotificationCenterDelegate {
    static let shared = Notificaciones()
    nonisolated static let tareaSegundoPlano = "com.kevingalindo.reportesviales.refresh"

    private var monitor: Task<Void, Never>?
    private var sincronizando = false
    private let sesion = SesionStore.shared

    private var puedeSincronizar: Bool { sesion.sesionActiva && !sesion.requiereCambioPassword }

    // MARK: Ciclo de vida

    /// Debe llamarse antes de que termine el arranque de la app.
    func configurar() {
        UNUserNotificationCenter.current().delegate = self
        BGTaskScheduler.shared.register(forTaskWithIdentifier: Self.tareaSegundoPlano, using: .main) { tarea in
            MainActor.assumeIsolated { Notificaciones.shared.ejecutarEnSegundoPlano(tarea) }
        }
    }

    func pedirPermiso() {
        Task { _ = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) }
    }

    func iniciarMonitor() {
        guard monitor == nil, puedeSincronizar else { return }
        monitor = Task { [weak self] in
            while !Task.isCancelled {
                guard let self, self.puedeSincronizar else { break }
                await self.sincronizar()
                try? await Task.sleep(nanoseconds: 30_000_000_000)
            }
            if !Task.isCancelled { self?.monitor = nil }
        }
    }

    func detenerMonitor() {
        monitor?.cancel()
        monitor = nil
    }

    func sincronizarAhora() { Task { await sincronizar() } }

    func programarSegundoPlano() {
        guard puedeSincronizar else { return }
        let solicitud = BGAppRefreshTaskRequest(identifier: Self.tareaSegundoPlano)
        solicitud.earliestBeginDate = Date(timeIntervalSinceNow: 15 * 60)
        try? BGTaskScheduler.shared.submit(solicitud)
    }

    func cancelar() {
        detenerMonitor()
        BGTaskScheduler.shared.cancel(taskRequestWithIdentifier: Self.tareaSegundoPlano)
        UNUserNotificationCenter.current().removeAllDeliveredNotifications()
    }

    // MARK: Sincronización

    private func sincronizar() async {
        guard puedeSincronizar, !sincronizando else { return }
        sincronizando = true
        defer { sincronizando = false }
        guard let pendientes = try? await Repositorio.shared.notificacionesNoLeidas() else { return }
        for item in pendientes where await mostrar(item) {
            _ = try? await Repositorio.shared.marcarNotificacionLeida(item.id)
        }
    }

    /// Devuelve `false` sin permiso: así el aviso sigue pendiente en el servidor.
    private func mostrar(_ item: NotificationResponse) async -> Bool {
        guard puedeSincronizar else { return false }
        let centro = UNUserNotificationCenter.current()
        guard await centro.notificationSettings().authorizationStatus == .authorized else { return false }

        let contenido = UNMutableNotificationContent()
        contenido.title = item.title
        contenido.body = item.message
        contenido.sound = .default
        if let id = item.reportId { contenido.userInfo["reportId"] = NSNumber(value: id) }
        let solicitud = UNNotificationRequest(identifier: "ticket-\(item.id)", content: contenido, trigger: nil)
        return (try? await centro.add(solicitud)) != nil
    }

    private func ejecutarEnSegundoPlano(_ tarea: BGTask) {
        programarSegundoPlano()
        let trabajo = Task {
            await sincronizar()
            tarea.setTaskCompleted(success: !Task.isCancelled)
        }
        tarea.expirationHandler = { trabajo.cancel() }
    }

    // MARK: UNUserNotificationCenterDelegate

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .list, .sound])
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        let id = (response.notification.request.content.userInfo["reportId"] as? NSNumber)?.int64Value
        DispatchQueue.main.async {
            MainActor.assumeIsolated { Navegacion.shared.abrirTicket(id) }
            completionHandler()
        }
    }
}
