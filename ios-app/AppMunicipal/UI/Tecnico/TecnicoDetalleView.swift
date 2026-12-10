import SwiftUI

struct TecnicoDetalleView: View {
    let id: Int64

    @State private var reporte: ReportResponse?
    @State private var cargando = false
    @State private var fotoFinal: UIImage?
    @State private var datosFoto: Data?
    @State private var comentario = ""
    @State private var pedirPausa = false
    @State private var confirmarReanudar = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if cargando { ProgressView().frame(maxWidth: .infinity) }
                if let reporte { contenido(reporte) }
            }
            .frame(maxWidth: 640)
            .padding(16)
            .frame(maxWidth: .infinity)
        }
        .scrollDismissesKeyboard(.interactively)
        .pantalla("Detalle del ticket", subtitulo: reporte?.code)
        .task { if reporte == nil { await cargar() } }
        .deslizarParaActualizar { await cargar() }
        .sheet(isPresented: $pedirPausa) {
            HojaMotivo(
                titulo: "Pausar trabajo",
                mensaje: "Indique el motivo. Quedará registrado en el historial del ticket. Por ejemplo: falta repuesto o se requiere apoyo adicional.",
                campo: "Motivo de la pausa", accion: "Pausar trabajo"
            ) { motivo in
                ejecutar("Ticket pausado.") { try await Repositorio.shared.pausar(id, motivo: motivo) }
            }
        }
        .alert("Reanudar trabajo", isPresented: $confirmarReanudar) {
            Button("Reanudar trabajo") { ejecutar("Trabajo reanudado.") { try await Repositorio.shared.reanudar(id) } }
            Button("Cancelar", role: .cancel) {}
        } message: {
            Text("El ticket volverá al estado En proceso.")
        }
    }

    @ViewBuilder private func contenido(_ r: ReportResponse) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(verbatim: r.code).font(.title2.weight(.bold)).foregroundStyle(Tema.verde).textSelection(.enabled)
            Text(verbatim: r.type).font(.headline).foregroundStyle(Tema.texto)
            HStack { EtiquetaEstado(estado: r.status); EtiquetaPrioridad(prioridad: r.priority) }
            Divider()
            Text("Ubicación").font(.footnote.weight(.semibold)).foregroundStyle(Tema.textoApoyo)
            Cuerpo(r.address).textSelection(.enabled)
            Text("Descripción").font(.footnote.weight(.semibold)).foregroundStyle(Tema.textoApoyo)
            Cuerpo(r.description)
            FotoRemota(url: Configuracion.urlFoto(r.initialPhotoUrl), descripcion: "Fotografía inicial del reporte")
        }
        .tarjeta()

        if r.status == Estado.pausado, let motivo = r.pauseReason, !motivo.recortado.isEmpty {
            RecuadroAviso(tipo: .pausa, titulo: "Trabajo en pausa", texto: motivo)
        }

        Group {
            if r.status == Estado.asignado {
                Button("Iniciar trabajo") { ejecutar("Trabajo iniciado.") { try await Repositorio.shared.iniciar(id) } }
                    .buttonStyle(.municipal(.primario))
            }
            if r.status == Estado.enProceso {
                Button("Pausar trabajo") { pedirPausa = true }.buttonStyle(.municipal(.atencion))
            }
            if r.status == Estado.pausado {
                Button("Reanudar trabajo") { confirmarReanudar = true }.buttonStyle(.municipal(.primario))
            }
        }
        .disabled(cargando)

        if r.status == Estado.asignado || r.status == Estado.enProceso { cierre }

        if r.status == Estado.cerrado {
            if let url = Configuracion.urlFoto(r.finalPhotoUrl) {
                VStack(alignment: .leading, spacing: 10) {
                    Seccion("Fotografía final")
                    FotoRemota(url: url, descripcion: "Fotografía final del trabajo")
                }
                .tarjeta()
            }
        }
        if let texto = r.closureComment, !texto.recortado.isEmpty {
            RecuadroAviso(tipo: .cierre, titulo: "Trabajo realizado", texto: texto)
        }
    }

    private var cierre: some View {
        VStack(alignment: .leading, spacing: 12) {
            Seccion("Cerrar ticket")
            Apoyo("Adjunte una fotografía de la reparación terminada y describa el trabajo.")
            if fotoFinal != nil {
                MarcoFoto(imagen: fotoFinal, descripcion: "Fotografía final del trabajo") { EmptyView() }
            }
            BotonCamara(
                titulo: fotoFinal == nil ? "Tomar fotografía final" : "Cambiar fotografía final",
                mensajePermiso: "Se necesita permiso de cámara para cerrar el ticket.",
                alObtener: { imagen, datos in
                    fotoFinal = imagen
                    datosFoto = datos
                }
            )
            CampoMultilinea(titulo: "Comentario de cierre", texto: $comentario)
            Apoyo("Agregue una fotografía final y un comentario de al menos 10 caracteres.")
            Button("Cerrar ticket") { cerrar() }
                .buttonStyle(.municipal(.primario))
                .disabled(datosFoto == nil || comentario.recortado.count < 10)
        }
        .tarjeta()
        .disabled(cargando)
    }

    private func cargar() async {
        cargando = true
        defer { cargando = false }
        do { reporte = try await Repositorio.shared.obtenerTecnico(id) } catch { Avisos.shared.mostrar(error) }
    }

    private func cerrar() {
        let texto = comentario.recortado
        guard let datosFoto, texto.count >= 10 else { return }
        ejecutar("Ticket cerrado correctamente.") {
            try await Repositorio.shared.cerrar(id, comentario: texto, foto: datosFoto)
        }
    }

    private func ejecutar(_ mensaje: String, _ accion: @escaping () async throws -> ReportResponse) {
        cargando = true
        Task {
            defer { cargando = false }
            do {
                let nuevo = try await accion()
                reporte = nuevo
                if nuevo.status == Estado.cerrado {
                    fotoFinal = nil
                    datosFoto = nil
                    comentario = ""
                }
                Avisos.shared.mostrar(mensaje)
            } catch {
                Avisos.shared.mostrar(error)
            }
        }
    }
}
