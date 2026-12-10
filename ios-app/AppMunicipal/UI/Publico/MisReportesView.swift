import SwiftUI
import UIKit

struct MisReportesView: View {
    @EnvironmentObject private var navegacion: Navegacion
    @ObservedObject private var locales = SeguimientosLocales.shared
    @State private var porQuitar: SeguimientoLocal?

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 12) {
                if locales.todos.isEmpty {
                    EstadoVacio(
                        titulo: "Todavía no ha enviado reportes",
                        detalle: "Cuando envíe uno, el código de seguimiento quedará guardado aquí."
                    )
                    Button("Crear un reporte") { navegacion.abrir(.registro(modoTecnico: false)) }
                        .buttonStyle(.municipal(.primario))
                } else {
                    let n = locales.todos.count
                    Apoyo("\(n) " + Formato.plural(n, "reporte guardado en este teléfono", "reportes guardados en este teléfono"))
                    ForEach(locales.todos) { fila($0) }
                }
            }
            .frame(maxWidth: 640)
            .padding(16)
            .frame(maxWidth: .infinity)
        }
        .pantalla("Mis reportes", subtitulo: "Códigos enviados desde este teléfono")
        .cargarAlAparecer { await refrescar() }
        .deslizarParaActualizar { await refrescar() }
        .alert("Quitar de la lista", isPresented: Binding(
            get: { porQuitar != nil }, set: { if !$0 { porQuitar = nil } }
        ), presenting: porQuitar) { item in
            Button("Quitar", role: .destructive) {
                locales.eliminar(item.codigo)
                Avisos.shared.mostrar("Código quitado de la lista.")
            }
            Button("Cancelar", role: .cancel) {}
        } message: { item in
            Text(verbatim: "Se quitará \(item.codigo) de este teléfono. El reporte sigue registrado y podrá consultarlo si conserva el código.")
        }
    }

    private func fila(_ item: SeguimientoLocal) -> some View {
        HStack(alignment: .top) {
            Button { navegacion.abrir(.seguimiento(codigo: item.codigo)) } label: {
                VStack(alignment: .leading, spacing: 8) {
                    Text(verbatim: item.codigo).font(.headline).foregroundStyle(Tema.verde)
                    if let tipo = item.tipo, !tipo.isEmpty { Cuerpo(tipo) }
                    EtiquetaEstado(estado: item.estado)
                    Apoyo("Consultado el \(Formato.fechaCorta(item.fecha))")
                }
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            // En Android se quita con una pulsación larga; aquí además hay un menú visible.
            Menu {
                Button { copiar(item) } label: { Label("Copiar código", systemImage: "doc.on.doc") }
                Button(role: .destructive) { porQuitar = item } label: { Label("Quitar de la lista", systemImage: "trash") }
            } label: {
                Image(systemName: "ellipsis.circle").font(.title3).frame(width: 44, height: 44)
            }
            .accessibilityLabel("Opciones de \(item.codigo)")
        }
        .tarjeta()
        .contextMenu {
            Button { copiar(item) } label: { Label("Copiar código", systemImage: "doc.on.doc") }
            Button(role: .destructive) { porQuitar = item } label: { Label("Quitar de la lista", systemImage: "trash") }
        }
    }

    private func copiar(_ item: SeguimientoLocal) {
        UIPasteboard.general.string = item.codigo
        Avisos.shared.mostrar("Código copiado al portapapeles.")
    }

    private func refrescar() async {
        var huboError = false
        for item in locales.todos {
            do {
                let r = try await Repositorio.shared.consultar(item.codigo)
                locales.actualizarEstado(codigo: r.code, estado: r.status)
            } catch {
                if error.esCancelacion { return }
                huboError = true
            }
        }
        if huboError {
            Avisos.shared.mostrar("No fue posible actualizar los estados. Se muestra la última información guardada.")
        }
    }
}
