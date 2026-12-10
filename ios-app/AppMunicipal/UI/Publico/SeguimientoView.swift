import SwiftUI

struct SeguimientoView: View {
    let codigoInicial: String?
    @State private var codigo = ""
    @State private var resultado: TrackingResponse?
    @State private var cargando = false
    @State private var iniciado = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Cuerpo("Ingrese únicamente el código entregado al enviar el reporte.")
                CampoTexto(titulo: "Código de seguimiento", texto: $codigo, mayusculas: .characters)
                    .submitLabel(.search)
                    .onSubmit { consultar() }
                if cargando { ProgressView().frame(maxWidth: .infinity) }
                Button("Consultar estado") { consultar() }
                    .buttonStyle(.municipal(.primario))
                    .disabled(cargando)
                if let resultado { tarjeta(resultado) }
            }
            .frame(maxWidth: 640)
            .padding(16)
            .frame(maxWidth: .infinity)
        }
        .scrollDismissesKeyboard(.interactively)
        .pantalla("Consultar estado")
        .onAppear {
            guard !iniciado else { return }
            iniciado = true
            codigo = codigoInicial ?? SeguimientosLocales.shared.todos.first?.codigo ?? ""
            if codigoInicial != nil { consultar() }
        }
    }

    private func tarjeta(_ r: TrackingResponse) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(verbatim: r.code).font(.title2.weight(.bold)).foregroundStyle(Tema.verde).textSelection(.enabled)
            EtiquetaEstado(estado: r.status)
            if let mensaje = r.message { Cuerpo(mensaje) }
            if r.status == Estado.pausado, let motivo = r.pauseReason, !motivo.recortado.isEmpty {
                RecuadroAviso(tipo: .pausa, titulo: "Motivo de la pausa", texto: motivo)
            }
            if r.status == Estado.cerrado, let cierre = r.closureComment, !cierre.recortado.isEmpty {
                RecuadroAviso(tipo: .cierre, titulo: "Trabajo realizado", texto: cierre)
            }
            Apoyo(Formato.fechaISO(r.updatedAt).map { "Última actualización: \($0)" } ?? "Última actualización no disponible")
        }
        .tarjeta()
    }

    private func consultar() {
        let buscado = codigo.recortado.uppercased()
        guard !buscado.isEmpty else {
            Avisos.shared.mostrar("Ingrese el código de seguimiento.")
            return
        }
        guard !cargando else { return }
        cargando = true
        Task {
            do {
                let r = try await Repositorio.shared.consultar(buscado)
                SeguimientosLocales.shared.guardar(codigo: r.code, estado: r.status)
                resultado = r
            } catch {
                resultado = nil
                Avisos.shared.mostrar(error)
            }
            cargando = false
        }
    }
}
