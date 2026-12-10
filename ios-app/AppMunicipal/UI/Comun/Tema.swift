import SwiftUI
import UIKit

/// Colores de la app Android (values/ y values-night/).
enum Tema {
    static let verde = par(0x26733A, 0x6FC97F)
    static let verdeBoton = par(0x26733A, 0x2B7F41)
    static let verdeSuave = par(0xE7F3EA, 0x1E3524)
    static let amarillo = par(0xE2B93B, 0xFFD54F)
    static let amarilloSuave = par(0xFFF7D6, 0x3A3418)
    static let fondo = par(0xF4F6F8, 0x111417)
    static let superficie = par(0xFFFFFF, 0x1B1F23)
    static let superficieAlterna = par(0xEEF2F5, 0x23282D)
    static let texto = par(0x1F2937, 0xF5F7FA)
    static let textoApoyo = par(0x5F6B7A, 0xB9C2CC)
    static let borde = par(0xD9E1E8, 0x39414A)
    static let peligro = par(0xB42318, 0xFF8A80)
    static let barraClara = Color(uiColor: hex(0x26733A))
    static let barraOscura = Color(uiColor: hex(0x14311C))
    static let textoSobreAmarillo = Color(uiColor: hex(0x1F2937))

    static let avisoPausaFondo = par(0xFFF3CC, 0x3A3418)
    static let avisoPausaTexto = par(0x7A5B00, 0xF2D27A)
    static let avisoCierreFondo = par(0xE7F3EA, 0x1E3524)
    static let avisoCierreTexto = par(0x1B5429, 0x8FD69C)

    struct Etiqueta { let fondo: Color; let texto: Color }

    private static let azul = Etiqueta(fondo: par(0xE3F0FB, 0x15304A), texto: par(0x14538A, 0x9FC9EC))
    private static let verdeEtiqueta = Etiqueta(fondo: avisoCierreFondo, texto: avisoCierreTexto)
    private static let rojo = Etiqueta(fondo: par(0xFDE8E6, 0x40201C), texto: par(0x96190F, 0xFFACA3))
    private static let morado = Etiqueta(fondo: par(0xEAE7FB, 0x252048), texto: par(0x3B2E9B, 0xB9B0F5))
    private static let naranja = Etiqueta(fondo: par(0xFDEEDC, 0x3D2A15), texto: par(0x8A4B0B, 0xF0B072))
    private static let amarilloEtiqueta = Etiqueta(fondo: avisoPausaFondo, texto: avisoPausaTexto)
    private static let gris = Etiqueta(fondo: par(0xE8ECEF, 0x262C32), texto: par(0x3A4550, 0xB9C2CC))

    static func estado(_ valor: String?) -> Etiqueta {
        switch valor {
        case Estado.creado: return azul
        case Estado.aprobado: return verdeEtiqueta
        case Estado.rechazado: return rojo
        case Estado.asignado: return morado
        case Estado.enProceso: return naranja
        case Estado.pausado: return amarilloEtiqueta
        default: return gris
        }
    }

    static func prioridad(_ valor: String?) -> Etiqueta {
        switch valor {
        case "MEDIA": return azul
        case "ALTA": return naranja
        case "URGENTE": return rojo
        default: return gris
        }
    }

    static func activo(_ valor: Bool) -> Etiqueta { valor ? verdeEtiqueta : gris }

    private static func par(_ claro: UInt32, _ oscuro: UInt32) -> Color {
        Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? hex(oscuro) : hex(claro) })
    }

    private static func hex(_ v: UInt32) -> UIColor {
        UIColor(
            red: CGFloat((v >> 16) & 0xFF) / 255, green: CGFloat((v >> 8) & 0xFF) / 255,
            blue: CGFloat(v & 0xFF) / 255, alpha: 1
        )
    }
}
