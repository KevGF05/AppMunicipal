import Foundation

enum Formato {
    private static let local = Locale(identifier: "es_HN")

    /// El backend devuelve fechas ISO sin zona horaria (2026-08-12T14:05:33.123).
    static func fechaISO(_ valor: String?) -> String? {
        guard let valor, !valor.recortado.isEmpty else { return nil }
        let limpio = String(valor.replacingOccurrences(of: "T", with: " ").prefix { $0 != "." })
        for patron in ["yyyy-MM-dd HH:mm:ss", "yyyy-MM-dd HH:mm"] {
            if let fecha = formateador(patron, Locale(identifier: "en_US_POSIX")).date(from: limpio) {
                return formateador("d 'de' MMMM, HH:mm", local).string(from: fecha)
            }
        }
        return limpio
    }

    static func fechaCorta(_ fecha: Date) -> String { formateador("dd/MM/yyyy HH:mm", local).string(from: fecha) }

    static func coordenadas(_ lat: Double, _ lon: Double) -> String {
        String(format: "Latitud: %.6f · Longitud: %.6f", lat, lon)
    }

    static func direccionPorCoordenadas(_ lat: Double, _ lon: Double) -> String {
        String(format: "Ubicación en latitud %.6f, longitud %.6f", lat, lon)
    }

    static func plural(_ n: Int, _ uno: String, _ varios: String) -> String { n == 1 ? uno : varios }

    static func estado(_ valor: String?) -> String {
        switch valor {
        case Estado.creado: return "Creado"
        case Estado.aprobado: return "Aprobado"
        case Estado.rechazado: return "Rechazado"
        case Estado.asignado: return "Asignado"
        case Estado.enProceso: return "En proceso"
        case Estado.pausado: return "En pausa"
        case Estado.cerrado: return "Cerrado"
        default: return valor ?? ""
        }
    }

    static func prioridad(_ valor: String?) -> String {
        switch valor {
        case "BAJA": return "Baja"
        case "MEDIA": return "Media"
        case "ALTA": return "Alta"
        case "URGENTE": return "Urgente"
        default: return valor ?? ""
        }
    }

    private static func formateador(_ patron: String, _ locale: Locale) -> DateFormatter {
        let f = DateFormatter()
        f.locale = locale
        f.dateFormat = patron
        return f
    }
}
