import SwiftUI

struct CambiarPasswordView: View {
    @EnvironmentObject private var navegacion: Navegacion
    @State private var nueva = ""
    @State private var confirmacion = ""
    @State private var errorNueva: String?
    @State private var errorConfirmacion: String?
    @State private var cargando = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Cuerpo("Antes de continuar debe crear una contraseña personal. Use al menos 8 caracteres, una letra y un número.")
                CampoPassword(titulo: "Nueva contraseña", texto: $nueva, error: errorNueva, contenido: .newPassword)
                CampoPassword(titulo: "Confirmar contraseña", texto: $confirmacion, error: errorConfirmacion, contenido: .newPassword)
                if cargando { ProgressView().frame(maxWidth: .infinity) }
                Button("Guardar nueva contraseña") { guardar() }
                    .buttonStyle(.municipal(.primario))
                    .disabled(cargando)
                Button("Cerrar sesión") { navegacion.cerrarSesion() }
                    .buttonStyle(.municipal(.contorno))
            }
            .frame(maxWidth: 520)
            .padding(16)
            .frame(maxWidth: .infinity)
        }
        .scrollDismissesKeyboard(.interactively)
        .pantalla("Cambiar contraseña temporal")
        // La contraseña temporal debe cambiarse antes de seguir.
        .navigationBarBackButtonHidden(true)
    }

    private func guardar() {
        errorNueva = ValidadorPassword.errorNueva(nueva)
        errorConfirmacion = nueva == confirmacion ? nil : "Las contraseñas no coinciden."
        guard errorNueva == nil, errorConfirmacion == nil else { return }
        cargando = true
        Task {
            do {
                _ = try await Repositorio.shared.cambiarPassword(nueva: nueva, confirmacion: confirmacion)
                SesionStore.shared.marcarPasswordActualizada()
                navegacion.abrirPanel()
            } catch {
                Avisos.shared.mostrar(error)
            }
            cargando = false
        }
    }
}
