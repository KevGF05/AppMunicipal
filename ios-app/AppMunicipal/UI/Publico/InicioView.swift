import SwiftUI

struct InicioView: View {
    @EnvironmentObject private var navegacion: Navegacion
    @Environment(\.openURL) private var abrirURL
    @State private var mostrarSesionActiva = false
    private let sesion = SesionStore.shared

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                encabezado
                ciudadania
                personal
                aviso
            }
            .frame(maxWidth: 640)
            .padding(16)
            .frame(maxWidth: .infinity)
        }
        .background { FondoMunicipal() }
        .tint(Tema.verde)
        .toolbar(.hidden, for: .navigationBar)
        .alert("Sesión activa", isPresented: $mostrarSesionActiva) {
            Button("Continuar") {
                sesion.marcarActividad()
                navegacion.abrirPanel()
            }
            Button("Iniciar con otra cuenta") {
                navegacion.cerrarSesion()
                navegacion.abrirLogin(expirada: false)
            }
            Button("Cancelar", role: .cancel) {}
        } message: {
            Text(verbatim: "\(sesion.nombre)\n\(sesion.rol == Rol.administrador ? "Administrador" : "Técnico")")
        }
    }

    private var encabezado: some View {
        VStack(spacing: 8) {
            Text(verbatim: "App Municipal").font(.largeTitle.weight(.bold)).foregroundStyle(Tema.verde)
                .accessibilityAddTraits(.isHeader)
            Cuerpo("Reportes viales anónimos y gestión de tickets")
            Capsule().fill(Tema.amarillo).frame(width: 72, height: 4)
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .tarjeta(fondo: Tema.superficie.opacity(0.9), borde: Tema.amarillo)
    }

    private var ciudadania: some View {
        VStack(alignment: .leading, spacing: 12) {
            Seccion("Ciudadanía")
            Cuerpo("No necesita crear una cuenta. El reporte se registra de forma anónima.")
            Button("Reportar un problema") { navegacion.abrir(.registro(modoTecnico: false)) }
                .buttonStyle(.municipal(.primario))
            Button { navegacion.abrir(.misReportes) } label: { Label("Mis reportes", systemImage: "folder.fill") }
                .buttonStyle(.municipal(.secundario))
            Button("Consultar con un código") { navegacion.abrir(.seguimiento(codigo: nil)) }
                .buttonStyle(.municipal(.contorno))
        }
        .tarjeta(fondo: Tema.superficie.opacity(0.9), borde: Tema.amarillo)
    }

    private var personal: some View {
        VStack(alignment: .leading, spacing: 12) {
            Seccion("Personal municipal")
            Cuerpo("Acceso para administradores y técnicos autorizados.")
            Button("Acceso del personal") { abrirPersonal() }.buttonStyle(.municipal(.contorno))
        }
        .tarjeta(fondo: Tema.superficie.opacity(0.9), borde: Tema.amarillo)
    }

    private var aviso: some View {
        VStack(alignment: .leading, spacing: 12) {
            Seccion("Proyecto universitario independiente")
            Cuerpo("Esta aplicación no está afiliada, autorizada ni administrada por la Municipalidad de El Progreso, Yoro, Honduras. Los reportes se utilizan para una demostración académica y no se envían a las autoridades municipales. No es un canal oficial de atención ni de emergencias.")
            Button("Política de privacidad") { abrirURL(Configuracion.politicaPrivacidad) }
                .buttonStyle(.municipal(.contorno))
        }
        .tarjeta(borde: Tema.amarillo)
    }

    private func abrirPersonal() {
        if sesion.token == nil {
            navegacion.abrirLogin(expirada: false)
        } else if sesion.expirada {
            navegacion.expirarSesion()
        } else if sesion.rol == Rol.administrador || sesion.rol == Rol.tecnico {
            mostrarSesionActiva = true
        } else {
            navegacion.cerrarSesion()
            navegacion.abrirLogin(expirada: false)
        }
    }
}

private struct FondoMunicipal: View {
    var body: some View {
        GeometryReader { geo in
            Image("municipalidad_fondo")
                .resizable()
                .scaledToFill()
                .frame(width: geo.size.width, height: geo.size.height)
                .clipped()
                .overlay(Color.white.opacity(0.2))
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }
}
