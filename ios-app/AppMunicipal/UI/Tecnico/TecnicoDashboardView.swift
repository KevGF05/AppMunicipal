import SwiftUI

struct TecnicoDashboardView: View {
    @EnvironmentObject private var navegacion: Navegacion
    @State private var activos = 0
    @State private var cerrados = 0
    @State private var resumen = "Cargando resumen de trabajos…"

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Seccion("Mi jornada")
                TarjetaPanel(
                    icono: "ticket.fill", titulo: "Tickets asignados", numero: "\(activos)",
                    etiquetaNumero: Formato.plural(activos, "activo", "activos"), detalle: resumen
                ) { navegacion.abrir(.tecnicoTickets) }
                TarjetaPanel(
                    icono: "clock.arrow.circlepath", amarillo: true, titulo: "Historial de tickets", numero: "\(cerrados)",
                    detalle: "\(cerrados) " + Formato.plural(cerrados, "trabajo completado", "trabajos completados")
                ) { navegacion.abrir(.tecnicoHistorial) }
                TarjetaPanel(
                    icono: "plus.rectangle.on.folder.fill", titulo: "Crear ticket de patrullaje",
                    detalle: "Reporte una incidencia detectada durante su recorrido."
                ) { navegacion.abrir(.registro(modoTecnico: true)) }
            }
            .frame(maxWidth: 640)
            .padding(16)
            .frame(maxWidth: .infinity)
        }
        .pantalla("Panel técnico", subtitulo: "Sesión: \(SesionStore.shared.nombre)")
        .panelPersonal()
        .cargarAlAparecer { await cargar() }
        .deslizarParaActualizar {
            Notificaciones.shared.sincronizarAhora()
            await cargar()
        }
    }

    private func cargar() async {
        do {
            let reportes = try await Repositorio.shared.listarTecnico()
            let enCurso = reportes.filter { Estado.enCurso.contains($0.status) }
            let pausados = enCurso.filter { $0.status == Estado.pausado }.count
            activos = enCurso.count
            cerrados = reportes.filter { $0.status == Estado.cerrado }.count
            if enCurso.isEmpty {
                resumen = "No tiene trabajos pendientes en este momento."
            } else if pausados > 0 {
                resumen = "\(activos) " + Formato.plural(activos, "activo", "activos") + " · \(pausados) en pausa"
            } else {
                resumen = "\(activos) " + Formato.plural(
                    activos, "trabajo listo para atender o en proceso.", "trabajos listos para atender o en proceso."
                )
            }
        } catch {
            Avisos.shared.mostrar(error)
        }
    }
}
