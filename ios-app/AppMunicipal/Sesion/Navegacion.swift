import SwiftUI

enum Ruta: Hashable {
    case registro(modoTecnico: Bool)
    case confirmacion(codigo: String, estado: String)
    case seguimiento(codigo: String?)
    case misReportes
    case login(sesionExpirada: Bool)
    case cambiarPassword
    case adminDashboard
    case adminTickets
    case adminDetalle(Int64)
    case adminTecnicos
    case adminTipos
    case tecnicoDashboard
    case tecnicoTickets
    case tecnicoHistorial
    case tecnicoDetalle(Int64)

    /// Pantallas que exigen una sesión vigente.
    var esPersonal: Bool {
        switch self {
        case .registro(let modoTecnico): return modoTecnico
        case .confirmacion, .seguimiento, .misReportes, .login: return false
        default: return true
        }
    }
}

/// Navegación y control de sesión de toda la app.
@MainActor
final class Navegacion: ObservableObject {
    static let shared = Navegacion()

    @Published var ruta: [Ruta] = []
    private let sesion: SesionStore

    init(sesion: SesionStore = .shared) { self.sesion = sesion }

    var enZonaPersonal: Bool { ruta.contains(where: \.esPersonal) }

    func abrir(_ destino: Ruta) { ruta.append(destino) }
    func volver() { if !ruta.isEmpty { ruta.removeLast() } }
    func volverAlInicio() { ruta = [] }

    func abrirPanel() {
        switch sesion.rol {
        case Rol.tecnico where sesion.requiereCambioPassword: ruta = [.cambiarPassword]
        case Rol.administrador: ruta = [.adminDashboard]
        case Rol.tecnico: ruta = [.tecnicoDashboard]
        default:
            cerrarSesion()
            ruta = [.login(sesionExpirada: false)]
        }
    }

    /// Abre el ticket de una notificación solo si la sesión sigue vigente.
    func abrirTicket(_ id: Int64?) {
        guard sesion.sesionActiva else {
            sesion.token == nil ? abrirLogin(expirada: false) : expirarSesion()
            return
        }
        sesion.marcarActividad()
        abrirPanel()
        guard let id, ruta != [.cambiarPassword] else { return }
        if ruta == [.adminDashboard] { ruta.append(.adminDetalle(id)) }
        if ruta == [.tecnicoDashboard] { ruta.append(.tecnicoDetalle(id)) }
    }

    func abrirLogin(expirada: Bool) { ruta = [.login(sesionExpirada: expirada)] }

    func cerrarSesion() {
        Notificaciones.shared.cancelar()
        sesion.limpiar()
        ruta = []
    }

    func expirarSesion() {
        Notificaciones.shared.cancelar()
        sesion.limpiar()
        abrirLogin(expirada: true)
    }

    /// Se llama con cada toque y al volver a la app. Las consultas automáticas al
    /// servidor no pasan por aquí, así que no prolongan la sesión.
    func registrarInteraccion() {
        guard enZonaPersonal else { return }
        if sesion.sesionActiva { sesion.marcarActividad() } else { expirarSesion() }
    }

    /// Comprobación periódica: cierra la pantalla protegida aunque nadie la toque.
    func comprobarExpiracion() {
        if enZonaPersonal && sesion.expirada { expirarSesion() }
    }
}

/// Mensajes breves en la parte inferior (Snackbar en Android).
@MainActor
final class Avisos: ObservableObject {
    static let shared = Avisos()
    @Published private(set) var mensaje: String?
    private var tarea: Task<Void, Never>?

    func mostrar(_ texto: String) {
        tarea?.cancel()
        mensaje = texto
        UIAccessibility.post(notification: .announcement, argument: texto)
        tarea = Task {
            try? await Task.sleep(nanoseconds: 4_000_000_000)
            if !Task.isCancelled { mensaje = nil }
        }
    }

    func mostrar(_ error: Error) {
        if !error.esCancelacion { mostrar(error.localizedDescription) }
    }

    func ocultar() { tarea?.cancel(); mensaje = nil }
}
