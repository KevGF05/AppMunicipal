import SwiftUI

struct LoginView: View {
    let sesionExpirada: Bool
    @EnvironmentObject private var navegacion: Navegacion
    @State private var correo = ""
    @State private var password = ""
    @State private var errorCorreo: String?
    @State private var errorPassword: String?
    @State private var cargando = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Cuerpo("Solo administradores y técnicos autorizados.")
                if sesionExpirada {
                    RecuadroAviso(
                        tipo: .pausa, titulo: "Sesión expirada",
                        texto: "La sesión expiró después de 30 minutos de inactividad. Inicie sesión nuevamente."
                    )
                }
                CampoTexto(
                    titulo: "Correo", texto: $correo, error: errorCorreo,
                    teclado: .emailAddress, contenido: .username, mayusculas: .never
                )
                CampoPassword(titulo: "Contraseña", texto: $password, error: errorPassword)
                    .submitLabel(.go)
                    .onSubmit { entrar() }
                if cargando { ProgressView().frame(maxWidth: .infinity) }
                Button("Iniciar sesión") { entrar() }
                    .buttonStyle(.municipal(.primario))
                    .disabled(cargando)
            }
            .frame(maxWidth: 520)
            .padding(16)
            .frame(maxWidth: .infinity)
        }
        .scrollDismissesKeyboard(.interactively)
        .pantalla("Acceso del personal")
    }

    private func entrar() {
        let email = correo.recortado
        errorCorreo = email.isEmpty ? "Ingrese el correo." : nil
        errorPassword = password.isEmpty ? "Ingrese la contraseña." : nil
        guard errorCorreo == nil, errorPassword == nil, !cargando else { return }
        cargando = true
        Task {
            do {
                let r = try await Repositorio.shared.login(email: email, password: password)
                // Si se volvió al inicio durante la espera, no se abre el panel por sorpresa.
                if case .login? = navegacion.ruta.last {
                    SesionStore.shared.guardar(r)
                    password = ""
                    navegacion.abrirPanel()
                }
            } catch {
                Avisos.shared.mostrar(error)
            }
            cargando = false
        }
    }
}
