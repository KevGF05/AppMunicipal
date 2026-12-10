import SwiftUI

struct AdminDashboardView: View {
    @EnvironmentObject private var navegacion: Navegacion
    @State private var nuevos = 0
    @State private var resumen = "Cargando resumen de trabajos…"

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Seccion("Resumen")
                TarjetaPanel(
                    icono: "ticket.fill", titulo: "Tickets", numero: "\(nuevos)",
                    etiquetaNumero: Formato.plural(nuevos, "ticket nuevo", "tickets nuevos"), detalle: resumen
                ) { navegacion.abrir(.adminTickets) }
                TarjetaPanel(
                    icono: "person.2.fill", amarillo: true, titulo: "Administrar técnicos",
                    detalle: "Crear, editar, activar o desactivar personal técnico."
                ) { navegacion.abrir(.adminTecnicos) }
                TarjetaPanel(
                    icono: "plus.rectangle.on.folder.fill", titulo: "Tipos de reporte",
                    detalle: "Crear, editar, activar o desactivar tipos de reporte."
                ) { navegacion.abrir(.adminTipos) }
            }
            .frame(maxWidth: 640)
            .padding(16)
            .frame(maxWidth: .infinity)
        }
        .pantalla("Panel administrativo", subtitulo: "Sesión: \(SesionStore.shared.nombre)")
        .panelPersonal()
        .cargarAlAparecer { await cargar() }
        .deslizarParaActualizar {
            Notificaciones.shared.sincronizarAhora()
            await cargar()
        }
    }

    private func cargar() async {
        do {
            let reportes = try await Repositorio.shared.listarAdmin()
            nuevos = reportes.filter { $0.status == Estado.creado }.count
            let activos = reportes.filter { $0.status == Estado.aprobado || Estado.enCurso.contains($0.status) }.count
            resumen = activos == 0 ? "No hay trabajos activos en este momento."
                : "\(activos) " + Formato.plural(activos, "trabajo pendiente o en ejecución.", "trabajos pendientes o en ejecución.")
        } catch {
            Avisos.shared.mostrar(error)
        }
    }
}
