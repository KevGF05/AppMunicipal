import Foundation

struct EntradaReporte {
    var tipo: String
    var ubicacion: String
    var latitud: Double?
    var longitud: Double?
    var detalle: String
    var tieneFoto: Bool
    var aceptaProteccionDatos: Bool
}

struct ErroresReporte: Equatable {
    var tipo: String?
    var ubicacion: String?
    var detalle: String?
    var foto: String?
    var consentimiento: String?

    var esValido: Bool { self == ErroresReporte() }
}

enum ValidadorReporte {
    static func validar(_ e: EntradaReporte) -> ErroresReporte {
        var r = ErroresReporte()

        if e.tipo.isEmpty {
            r.tipo = "Seleccione el tipo de reporte."
        } else if e.tipo.count > 80 {
            r.tipo = "El tipo de reporte es demasiado largo."
        }

        if let lat = e.latitud, let lon = e.longitud {
            if !lat.isFinite || !lon.isFinite {
                r.ubicacion = "Las coordenadas seleccionadas no son válidas."
            } else if e.ubicacion.isEmpty {
                r.ubicacion = "Confirme la ubicación en el mapa."
            } else if e.ubicacion.count > 300 {
                r.ubicacion = "La dirección no puede superar 300 caracteres."
            }
        } else {
            r.ubicacion = "Seleccione la ubicación exacta en el mapa."
        }

        if e.detalle.isEmpty {
            r.detalle = "Describa el problema reportado."
        } else if e.detalle.count < 10 {
            r.detalle = "El detalle debe contener al menos 10 caracteres."
        } else if e.detalle.count > 500 {
            r.detalle = "El detalle no puede superar 500 caracteres."
        }

        if !e.tieneFoto { r.foto = "Debe adjuntar una evidencia fotográfica." }
        if !e.aceptaProteccionDatos { r.consentimiento = "Debe confirmar la protección de datos." }
        return r
    }
}

enum ValidadorPassword {
    static func errorNueva(_ valor: String) -> String? {
        if !valor.contains(where: \.isLetter) || !valor.contains(where: \.isNumber) {
            return "Incluya al menos una letra y un número."
        }
        return valor.count < 8 ? "Use al menos 8 caracteres." : nil
    }
}

enum ValidadorTecnico {
    static func telefonoValido(_ valor: String) -> Bool {
        valor.range(of: "^[+0-9() -]{8,30}$", options: .regularExpression) != nil
    }

    /// Vista previa del correo que generará el servidor.
    static func correo(nombre: String, apellido: String) -> String? {
        let n = normalizar(nombre), a = normalizar(apellido)
        guard !n.isEmpty, let inicial = a.first else { return nil }
        return "\(n)\(inicial)@pmunicipalidad.hn"
    }

    static func partesNombre(_ t: TechnicianResponse) -> (nombre: String, apellido: String) {
        let n = t.firstName?.recortado ?? "", a = t.lastName?.recortado ?? ""
        if !n.isEmpty && !a.isEmpty { return (n, a) }
        let piezas = t.name.split(whereSeparator: \.isWhitespace).map(String.init)
        switch piezas.count {
        case 0: return ("", "")
        case 1: return (piezas[0], "Municipal")
        default: return (piezas[0], piezas[piezas.count - 1])
        }
    }

    private static func normalizar(_ valor: String) -> String {
        valor.folding(options: .diacriticInsensitive, locale: Locale(identifier: "en_US_POSIX"))
            .lowercased()
            .filter { $0.isASCII && ($0.isLetter || $0.isNumber) }
    }
}

extension String {
    var recortado: String { trimmingCharacters(in: .whitespacesAndNewlines) }

    /// Recorta y deja un solo espacio entre palabras.
    var espaciosNormalizados: String {
        split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }
}
