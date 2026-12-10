import SwiftUI
import UIKit

struct ConfirmacionView: View {
    let codigo: String
    let estado: String
    @EnvironmentObject private var navegacion: Navegacion

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                Image(systemName: "checkmark.circle.fill").font(.system(size: 56)).foregroundStyle(Tema.verde)
                    .accessibilityHidden(true)
                Cuerpo("Este código es la única forma de consultar su reporte. Cópielo o compártalo antes de salir.")
                    .multilineTextAlignment(.center)
                tarjetaCodigo
                Apoyo("Guardamos el código en este teléfono, dentro de Mis reportes.")
                Button("Consultar estado") { navegacion.abrir(.seguimiento(codigo: codigo)) }
                    .buttonStyle(.municipal(.primario))
                Button("Volver al inicio") { navegacion.volverAlInicio() }
                    .buttonStyle(.municipal(.contorno))
            }
            .frame(maxWidth: 640)
            .padding(16)
            .frame(maxWidth: .infinity)
        }
        .pantalla("Reporte enviado")
        // Atrás lleva al inicio: el formulario ya enviado no queda en la pila.
    }

    private var tarjetaCodigo: some View {
        VStack(spacing: 14) {
            Apoyo("Código de seguimiento")
            Text(verbatim: codigo)
                .font(.title.weight(.bold).monospaced())
                .foregroundStyle(Tema.verde)
                .minimumScaleFactor(0.5)
                .lineLimit(1)
                .textSelection(.enabled)
            HStack(spacing: 12) {
                Button {
                    UIPasteboard.general.string = codigo
                    Avisos.shared.mostrar("Código copiado al portapapeles.")
                } label: { Label("Copiar", systemImage: "doc.on.doc") }
                ShareLink(item: "Reporte municipal \(codigo). Consulte el estado en la App Municipal con este código de seguimiento.") {
                    Label("Compartir", systemImage: "square.and.arrow.up")
                }
            }
            .buttonStyle(.municipal(.secundario))
            Apoyo("Estado inicial")
            EtiquetaEstado(estado: estado)
        }
        .frame(maxWidth: .infinity)
        .tarjeta()
    }
}
