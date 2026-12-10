import Foundation
import Security

/// Sesión del personal. El token se guarda en el llavero de iOS (en Android estaba en
/// SharedPreferences); el resto de datos, que no son secretos, en UserDefaults.
final class SesionStore {
    static let shared = SesionStore()
    static let minutosInactividad = 30.0

    private let defaults: UserDefaults
    private let llavero = Llavero(servicio: "com.kevingalindo.reportesviales.sesion", cuenta: "token")

    private enum Clave {
        static let nombre = "sesion.nombre"
        static let rol = "sesion.rol"
        static let cambioPassword = "sesion.cambioPassword"
        static let ultimaActividad = "sesion.ultimaActividad"
    }

    init(defaults: UserDefaults = .standard) { self.defaults = defaults }

    var token: String? {
        guard let valor = llavero.leer(), !valor.isEmpty else { return nil }
        return valor
    }
    var nombre: String { defaults.string(forKey: Clave.nombre) ?? "" }
    var rol: String { defaults.string(forKey: Clave.rol) ?? "" }
    var requiereCambioPassword: Bool { defaults.bool(forKey: Clave.cambioPassword) }

    func guardar(_ r: LoginResponse) {
        llavero.guardar(r.token)
        defaults.set(r.name, forKey: Clave.nombre)
        defaults.set(r.role, forKey: Clave.rol)
        defaults.set(r.passwordChangeRequired, forKey: Clave.cambioPassword)
        tocarActividad()
    }

    func marcarActividad() {
        if token != nil { tocarActividad() }
    }

    func marcarPasswordActualizada() {
        defaults.set(false, forKey: Clave.cambioPassword)
        tocarActividad()
    }

    var expirada: Bool {
        guard token != nil, let ultima = defaults.object(forKey: Clave.ultimaActividad) as? Date else { return true }
        return Date().timeIntervalSince(ultima) >= Self.minutosInactividad * 60
    }

    var sesionActiva: Bool { !expirada }

    func limpiar() {
        llavero.borrar()
        [Clave.nombre, Clave.rol, Clave.cambioPassword, Clave.ultimaActividad].forEach(defaults.removeObject)
    }

    private func tocarActividad() { defaults.set(Date(), forKey: Clave.ultimaActividad) }
}

private struct Llavero {
    let servicio: String
    let cuenta: String

    private var consulta: [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: servicio,
            kSecAttrAccount as String: cuenta
        ]
    }

    func leer() -> String? {
        var q = consulta
        q[kSecReturnData as String] = true
        q[kSecMatchLimit as String] = kSecMatchLimitOne
        var resultado: CFTypeRef?
        guard SecItemCopyMatching(q as CFDictionary, &resultado) == errSecSuccess,
              let datos = resultado as? Data else { return nil }
        return String(data: datos, encoding: .utf8)
    }

    func guardar(_ valor: String) {
        borrar()
        var q = consulta
        q[kSecValueData as String] = Data(valor.utf8)
        // Accesible en segundo plano tras el primer desbloqueo, sin migrar a otro equipo.
        q[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        SecItemAdd(q as CFDictionary, nil)
    }

    func borrar() { SecItemDelete(consulta as CFDictionary) }
}
