import SwiftUI

/// Tickets activos e historial comparten la misma lista; solo cambia el filtro.
struct TecnicoListaView: View {
    enum Tipo { case activos, historial }
    let tipo: Tipo

    @EnvironmentObject private var navegacion: Navegacion
    @State private var reportes: [ReportResponse]?

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 12) {
                if let reportes {
                    if reportes.isEmpty {
                        EstadoVacio(
                            titulo: tipo == .activos ? "Sin trabajos pendientes" : "Aún no hay trabajos completados",
                            detalle: tipo == .activos ? "Cuando el administrador le asigne un ticket aparecerá aquí."
                                : "Los tickets que cierre quedarán registrados en esta pantalla."
                        )
                    }
                    ForEach(reportes) { r in
                        Button { navegacion.abrir(.tecnicoDetalle(r.id)) } label: { FilaReporte(reporte: r) }
                            .buttonStyle(.plain)
                    }
                } else {
                    ProgressView().padding(.top, 48)
                }
            }
            .frame(maxWidth: 640)
            .padding(16)
            .frame(maxWidth: .infinity)
        }
        .pantalla(tipo == .activos ? "Tickets asignados" : "Historial de tickets", subtitulo: subtitulo)
        .cargarAlAparecer { await cargar() }
        .deslizarParaActualizar {
            if tipo == .activos { Notificaciones.shared.sincronizarAhora() }
            await cargar()
        }
    }

    private var subtitulo: String? {
        guard let n = reportes?.count else { return nil }
        return "\(n) " + (tipo == .activos
            ? Formato.plural(n, "ticket activo", "tickets activos")
            : Formato.plural(n, "trabajo completado", "trabajos completados"))
    }

    private func cargar() async {
        do {
            reportes = try await Repositorio.shared.listarTecnico().filter {
                tipo == .activos ? Estado.enCurso.contains($0.status) : $0.status == Estado.cerrado
            }
        } catch where !error.esCancelacion {
            reportes = reportes ?? []
            Avisos.shared.mostrar(error)
        } catch {}
    }
}
