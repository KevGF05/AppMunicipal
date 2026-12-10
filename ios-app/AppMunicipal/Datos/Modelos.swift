import Foundation

// MARK: - Solicitudes

struct LoginRequest: Encodable { let email: String; let password: String }
struct PasswordChangeRequest: Encodable { let newPassword: String; let confirmPassword: String }
struct RejectRequest: Encodable { let reason: String }
struct PauseRequest: Encodable { let reason: String }
struct AssignRequest: Encodable { let technicianId: Int64; let priority: String; let observation: String? }
struct TechnicianRequest: Encodable { let firstName: String; let lastName: String; let phoneNumber: String }
struct StatusRequest: Encodable { let active: Bool }
struct ReportTypeRequest: Encodable { let name: String }

// MARK: - Respuestas

struct LoginResponse: Decodable {
    let token: String
    let name: String
    let role: String
    let passwordChangeRequired: Bool
}

struct MessageResponse: Decodable { let message: String }

struct ErrorResponse: Decodable { let message: String? }

struct CreateReportResponse: Decodable {
    let id: Int64
    let code: String
    let status: String
    let message: String?
}

struct TrackingResponse: Decodable {
    let code: String
    let status: String
    let updatedAt: String?
    let message: String?
    let pauseReason: String?
    let closureComment: String?
}

struct HistoryResponse: Decodable, Hashable {
    let previousStatus: String?
    let newStatus: String
    let actor: String?
    let comment: String?
    let createdAt: String?
}

struct ReportResponse: Decodable, Identifiable, Hashable {
    let id: Int64
    let code: String
    let type: String
    let description: String
    let address: String
    let latitude: Double
    let longitude: Double
    let initialPhotoUrl: String?
    let finalPhotoUrl: String?
    let status: String
    let priority: String?
    let assignedTechnicianId: Int64?
    let assignedTechnicianName: String?
    let pauseReason: String?
    let closureComment: String?
    let rejectionReason: String?
    let createdAt: String?
    let updatedAt: String?
    let history: [HistoryResponse]?
}

struct TechnicianResponse: Decodable, Identifiable, Hashable {
    let id: Int64
    let firstName: String?
    let lastName: String?
    let name: String
    let email: String
    let phoneNumber: String?
    let active: Bool
    let passwordChangeRequired: Bool
}

struct NotificationResponse: Decodable, Identifiable {
    let id: Int64
    let title: String
    let message: String
    let reportId: Int64?
    let read: Bool
    let createdAt: String?
}

struct ReportTypeResponse: Decodable, Identifiable, Hashable {
    let id: Int64
    let name: String
    let active: Bool
}

// MARK: - Valores del backend

enum Estado {
    static let creado = "CREADO"
    static let aprobado = "APROBADO"
    static let rechazado = "RECHAZADO"
    static let asignado = "ASIGNADO"
    static let enProceso = "EN_PROCESO"
    static let pausado = "PAUSADO"
    static let cerrado = "CERRADO"

    /// Estados en los que un técnico todavía tiene trabajo por hacer.
    static let enCurso: Set<String> = [asignado, enProceso, pausado]
}

enum Rol {
    static let administrador = "ADMINISTRADOR"
    static let tecnico = "TECNICO"
}

enum Prioridad {
    static let todas = ["BAJA", "MEDIA", "ALTA", "URGENTE"]
}
