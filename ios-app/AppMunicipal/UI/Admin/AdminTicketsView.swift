import SwiftUI

struct AdminTicketsView: View {
    enum Filtro: Hashable { case pendientes, enCurso, cerrados, rechazados }

    @EnvironmentObject private var navegacion: Navegacion
    @State private var reportes: [ReportResponse]?
    @State private var filtro = Filtro.pendientes

    private var filtrados: [ReportResponse] {
        (reportes ?? []).filter {
            switch filtro {
            case .pendientes: return $0.status == Estado.creado || $0.status == Estado.aprobado
            case .enCurso: return Estado.enCurso.contains($0.status)
            case .cerrados: return $0.status == Estado.cerrado
            case .rechazados: return $0.status == Estado.rechazado
            }
        }
    }

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 12) {
                ChipsFiltro(
                    opciones: [(.pendientes, "Pendientes"), (.enCurso, "En curso"), (.cerrados, "Cerrados"), (.rechazados, "Rechazados")],
                    seleccion: $filtro
                )
                .padding(.horizontal, -16)
                if reportes == nil {
                    ProgressView().padding(.top, 48)
                } else if filtrados.isEmpty {
                    EstadoVacio(
                        titulo: "Nada por aquí",
                        detalle: "No hay tickets con este filtro. Pruebe con otro estado o deslice para actualizar."
                    )
                } else {
                    ForEach(filtrados) { r in
                        Button { navegacion.abrir(.adminDetalle(r.id)) } label: { FilaReporte(reporte: r) }
                            .buttonStyle(.plain)
                    }
                }
            }
            .frame(maxWidth: 640)
            .padding(16)
            .frame(maxWidth: .infinity)
        }
        .pantalla("Tickets municipales")
        .cargarAlAparecer { await cargar() }
        .deslizarParaActualizar {
            Notificaciones.shared.sincronizarAhora()
            await cargar()
        }
    }

    private func cargar() async {
        do {
            reportes = try await Repositorio.shared.listarAdmin()
        } catch where !error.esCancelacion {
            reportes = reportes ?? []
            Avisos.shared.mostrar(error)
        } catch {}
    }
}
