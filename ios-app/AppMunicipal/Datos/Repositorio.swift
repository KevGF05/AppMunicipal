import Foundation

/// Operaciones disponibles en la API. Corresponde a AppRepository en Android.
final class Repositorio {
    static let shared = Repositorio()
    private let api: ClienteAPI

    init(api: ClienteAPI = .shared) { self.api = api }

    // MARK: Ciudadanía

    func crearReporte(
        tipo: String, descripcion: String, direccion: String,
        latitud: Double, longitud: Double, foto: Data
    ) async throws -> CreateReportResponse {
        try await api.enviarFormulario(
            "api/public/reportes",
            campos: [
                ("tipo", tipo),
                ("descripcion", descripcion),
                ("direccion", direccion),
                ("latitud", String(latitud)),
                ("longitud", String(longitud))
            ],
            campoFoto: "foto",
            foto: foto
        )
    }

    func consultar(_ codigo: String) async throws -> TrackingResponse {
        let permitidos = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "-_"))
        let seguro = codigo.addingPercentEncoding(withAllowedCharacters: permitidos) ?? codigo
        return try await api.obtener("api/public/reportes/\(seguro)")
    }

    func tiposReportePublicos() async throws -> [ReportTypeResponse] {
        try await api.obtener("api/public/tipos-reporte")
    }

    // MARK: Cuenta

    func login(email: String, password: String) async throws -> LoginResponse {
        try await api.enviarJSON("POST", "api/auth/login", cuerpo: LoginRequest(email: email, password: password))
    }

    func cambiarPassword(nueva: String, confirmacion: String) async throws -> MessageResponse {
        try await api.enviarJSON(
            "PATCH", "api/account/password",
            cuerpo: PasswordChangeRequest(newPassword: nueva, confirmPassword: confirmacion)
        )
    }

    func notificacionesNoLeidas() async throws -> [NotificationResponse] {
        try await api.obtener("api/notificaciones", query: ["soloNoLeidas": "true"])
    }

    func marcarNotificacionLeida(_ id: Int64) async throws -> NotificationResponse {
        try await api.enviarJSON("PATCH", "api/notificaciones/\(id)/leida")
    }

    // MARK: Administración

    func listarAdmin() async throws -> [ReportResponse] { try await api.obtener("api/admin/reportes") }

    func obtenerAdmin(_ id: Int64) async throws -> ReportResponse { try await api.obtener("api/admin/reportes/\(id)") }

    func aprobar(_ id: Int64) async throws -> ReportResponse {
        try await api.enviarJSON("PATCH", "api/admin/reportes/\(id)/aprobar")
    }

    func rechazar(_ id: Int64, motivo: String) async throws -> ReportResponse {
        try await api.enviarJSON("PATCH", "api/admin/reportes/\(id)/rechazar", cuerpo: RejectRequest(reason: motivo))
    }

    func asignar(_ id: Int64, tecnico: Int64, prioridad: String, observacion: String?) async throws -> ReportResponse {
        try await api.enviarJSON(
            "PATCH", "api/admin/reportes/\(id)/asignar",
            cuerpo: AssignRequest(technicianId: tecnico, priority: prioridad, observation: observacion)
        )
    }

    func reasignar(_ id: Int64, tecnico: Int64, prioridad: String, observacion: String?) async throws -> ReportResponse {
        try await api.enviarJSON(
            "PATCH", "api/admin/reportes/\(id)/reasignar",
            cuerpo: AssignRequest(technicianId: tecnico, priority: prioridad, observation: observacion)
        )
    }

    func tecnicos(soloActivos: Bool) async throws -> [TechnicianResponse] {
        try await api.obtener("api/admin/tecnicos", query: ["soloActivos": soloActivos ? "true" : "false"])
    }

    func crearTecnico(nombre: String, apellido: String, telefono: String) async throws -> TechnicianResponse {
        try await api.enviarJSON(
            "POST", "api/admin/tecnicos",
            cuerpo: TechnicianRequest(firstName: nombre, lastName: apellido, phoneNumber: telefono)
        )
    }

    func editarTecnico(_ id: Int64, nombre: String, apellido: String, telefono: String) async throws -> TechnicianResponse {
        try await api.enviarJSON(
            "PUT", "api/admin/tecnicos/\(id)",
            cuerpo: TechnicianRequest(firstName: nombre, lastName: apellido, phoneNumber: telefono)
        )
    }

    func cambiarEstadoTecnico(_ id: Int64, activo: Bool) async throws -> TechnicianResponse {
        try await api.enviarJSON("PATCH", "api/admin/tecnicos/\(id)/estado", cuerpo: StatusRequest(active: activo))
    }

    func resetPasswordTecnico(_ id: Int64) async throws -> TechnicianResponse {
        try await api.enviarJSON("PATCH", "api/admin/tecnicos/\(id)/reset-password")
    }

    func tiposReporteAdmin() async throws -> [ReportTypeResponse] { try await api.obtener("api/admin/tipos-reporte") }

    func crearTipoReporte(_ nombre: String) async throws -> ReportTypeResponse {
        try await api.enviarJSON("POST", "api/admin/tipos-reporte", cuerpo: ReportTypeRequest(name: nombre))
    }

    func editarTipoReporte(_ id: Int64, nombre: String) async throws -> ReportTypeResponse {
        try await api.enviarJSON("PUT", "api/admin/tipos-reporte/\(id)", cuerpo: ReportTypeRequest(name: nombre))
    }

    func cambiarEstadoTipoReporte(_ id: Int64, activo: Bool) async throws -> ReportTypeResponse {
        try await api.enviarJSON("PATCH", "api/admin/tipos-reporte/\(id)/estado", cuerpo: StatusRequest(active: activo))
    }

    // MARK: Técnico

    func listarTecnico() async throws -> [ReportResponse] { try await api.obtener("api/tecnico/reportes") }

    func obtenerTecnico(_ id: Int64) async throws -> ReportResponse { try await api.obtener("api/tecnico/reportes/\(id)") }

    func iniciar(_ id: Int64) async throws -> ReportResponse {
        try await api.enviarJSON("PATCH", "api/tecnico/reportes/\(id)/iniciar")
    }

    func pausar(_ id: Int64, motivo: String) async throws -> ReportResponse {
        try await api.enviarJSON("PATCH", "api/tecnico/reportes/\(id)/pausar", cuerpo: PauseRequest(reason: motivo))
    }

    func reanudar(_ id: Int64) async throws -> ReportResponse {
        try await api.enviarJSON("PATCH", "api/tecnico/reportes/\(id)/reanudar")
    }

    func cerrar(_ id: Int64, comentario: String, foto: Data) async throws -> ReportResponse {
        try await api.enviarFormulario(
            "api/tecnico/reportes/\(id)/cerrar",
            campos: [("comentario", comentario)],
            campoFoto: "fotoFinal",
            foto: foto
        )
    }
}
