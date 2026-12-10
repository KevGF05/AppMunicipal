import SwiftUI

extension View {
    /// Menú de cierre de sesión y arranque de avisos, comunes a los dos paneles.
    func panelPersonal() -> some View { modifier(PanelPersonal()) }
}

private struct PanelPersonal: ViewModifier {
    @EnvironmentObject private var navegacion: Navegacion

    func body(content: Content) -> some View {
        content
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Menu {
                        Button(role: .destructive) { navegacion.cerrarSesion() } label: {
                            Label("Cerrar sesión", systemImage: "rectangle.portrait.and.arrow.right")
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle").foregroundStyle(.white)
                    }
                    .accessibilityLabel("Más opciones")
                }
            }
            .onAppear {
                Notificaciones.shared.pedirPermiso()
                Notificaciones.shared.iniciarMonitor()
                Notificaciones.shared.sincronizarAhora()
            }
    }
}
