import SwiftUI

/// Hoja para escribir un motivo. No se cierra hasta que el texto sea válido.
struct HojaMotivo: View {
    let titulo: String
    let mensaje: String
    let campo: String
    let accion: String
    let alConfirmar: (String) -> Void

    @Environment(\.dismiss) private var cerrar
    @State private var texto = ""
    @State private var error: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Cuerpo(mensaje)
                    CampoMultilinea(titulo: campo, texto: $texto, error: error)
                    Button(accion) { confirmar() }.buttonStyle(.municipal(.primario))
                }
                .padding(16)
            }
            .scrollDismissesKeyboard(.interactively)
            .pantalla(titulo)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { BotonCerrar { cerrar() } }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private func confirmar() {
        let motivo = texto.recortado
        guard motivo.count >= 5 else {
            error = "Escriba un motivo de al menos 5 caracteres."
            return
        }
        cerrar()
        alConfirmar(motivo)
    }
}
