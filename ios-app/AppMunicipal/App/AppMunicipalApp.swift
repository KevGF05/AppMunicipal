import SwiftUI
import UIKit

@main
struct AppMunicipalApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var delegado

    var body: some Scene {
        WindowGroup { VistaRaiz() }
    }
}

final class AppDelegate: NSObject, UIApplicationDelegate {
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        Notificaciones.shared.configurar()
        return true
    }
}
