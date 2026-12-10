import SwiftUI

struct AdminDetalleView: View {
    let id: Int64

    private enum Hoja: Identifiable {
        case rechazar
        case asignar([TechnicianResponse], reasignar: Bool)
        var id: String {
            switch self {
            case .rechazar: return "rechazar"
            case .asignar: return "asignar"
            }
        }
    }

    @State private var reporte: ReportResponse?
    @State private var cargando = false
    @State private var hoja: Hoja?
    @State private var confirmarAprobacion = false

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
        .pantalla("Detalle del ticket", subtitulo: reporte?.code)
        .task { if reporte == nil { await cargar() } }
        .deslizarParaActualizar { await cargar() }
        .alert("Aprobar reporte", isPresented: $confirmarAprobacion) {
            Button("Aprobar reporte") { ejecutar { try await Repositorio.shared.aprobar(id) } }
            Button("Cancelar", role: .cancel) {}
        } message: {
            Text("El reporte pasará a estado Aprobado y quedará listo para asignarse a un técnico.")
        }
        .sheet(item: $hoja) { hoja in
            switch hoja {
            case .rechazar:
                HojaMotivo(
                    titulo: "Rechazar reporte",
                    mensaje: "Indique por qué el reporte no será atendido.",
                    campo: "Motivo del rechazo", accion: "Rechazar reporte"
                ) { motivo in ejecutar { try await Repositorio.shared.rechazar(id, motivo: motivo) } }
            case .asignar(let tecnicos, let reasignar):
                HojaAsignar(tecnicos: tecnicos, reasignar: reasignar, prioridadActual: reporte?.priority ?? "MEDIA") {
                    tecnico, prioridad, observacion in
                    ejecutar {
                        if reasignar {
                            return try await Repositorio.shared.reasignar(id, tecnico: tecnico, prioridad: prioridad, observacion: observacion)
                        }
                        return try await Repositorio.shared.asignar(id, tecnico: tecnico, prioridad: prioridad, observacion: observacion)
                    }
                }
            }
        }
    }

    @ViewBuilder private func contenido(_ r: ReportResponse) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(verbatim: r.code).font(.title2.weight(.bold)).foregroundStyle(Tema.verde).textSelection(.enabled)
            Text(verbatim: r.type).font(.headline).foregroundStyle(Tema.texto)
            HStack { EtiquetaEstado(estado: r.status); EtiquetaPrioridad(prioridad: r.priority) }
            Divider()
            dato("Ubicación", r.address)
            Apoyo(Formato.coordenadas(r.latitude, r.longitude))
            dato("Descripción", r.description)
            dato("Técnico asignado", r.assignedTechnicianName ?? "Sin asignar")
            Apoyo(observacion(r))
        }
        .tarjeta()

        VStack(alignment: .leading, spacing: 10) {
            Seccion("Fotografía inicial")
            FotoRemota(url: Configuracion.urlFoto(r.initialPhotoUrl), descripcion: "Fotografía inicial del reporte")
            if let final = Configuracion.urlFoto(r.finalPhotoUrl) {
                Seccion("Fotografía final")
                FotoRemota(url: final, descripcion: "Fotografía final del trabajo")
            }
        }
        .tarjeta()

        acciones(r)

        VStack(alignment: .leading, spacing: 12) {
            Seccion("Historial del ticket")
            let historial = r.history ?? []
            if historial.isEmpty { Apoyo("Sin historial.") }
            ForEach(Array(historial.enumerated()), id: \.offset) { _, item in
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: "\(Formato.estado(item.newStatus)) · \(item.actor ?? "")")
                        .font(.subheadline.weight(.semibold)).foregroundStyle(Tema.texto)
                    if let fecha = Formato.fechaISO(item.createdAt) { Apoyo(fecha) }
                    if let comentario = item.comment, !comentario.recortado.isEmpty { Cuerpo(comentario) }
                }
            }
        }
        .tarjeta()
    }

    @ViewBuilder private func acciones(_ r: ReportResponse) -> some View {
        let creado = r.status == Estado.creado
        let aprobado = r.status == Estado.aprobado
        let enCurso = Estado.enCurso.contains(r.status)
        if creado || aprobado || enCurso {
            VStack(alignment: .leading, spacing: 12) {
                Seccion("Acciones del ticket")
                Apoyo("Solo se muestran las acciones disponibles para el estado actual.")
                if creado {
                    Button("Aprobar reporte") { confirmarAprobacion = true }.buttonStyle(.municipal(.primario))
                }
                if aprobado && r.assignedTechnicianId == nil {
                    Button("Asignar técnico") { prepararAsignacion(reasignar: false) }.buttonStyle(.municipal(.secundario))
                }
                if enCurso && r.assignedTechnicianId != nil {
                    Button("Reasignar a otro técnico") { prepararAsignacion(reasignar: true) }.buttonStyle(.municipal(.secundario))
                }
                if creado || aprobado {
                    Button("Rechazar reporte") { hoja = .rechazar }.buttonStyle(.municipal(.atencion))
                }
            }
            .tarjeta()
            .disabled(cargando)
        }
    }

    private func dato(_ titulo: String, _ valor: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(verbatim: titulo).font(.footnote.weight(.semibold)).foregroundStyle(Tema.textoApoyo)
            Cuerpo(valor).textSelection(.enabled)
        }
    }

    private func observacion(_ r: ReportResponse) -> String {
        func texto(_ v: String?) -> String? { v.flatMap { $0.recortado.isEmpty ? nil : $0 } }
        if r.status == Estado.pausado, let m = texto(r.pauseReason) { return "Motivo de pausa: \(m)" }
        if let m = texto(r.rejectionReason) { return "Motivo de rechazo: \(m)" }
        if let m = texto(r.closureComment) { return "Cierre: \(m)" }
        return "Sin observaciones adicionales."
    }

    private func cargar() async {
        cargando = true
        defer { cargando = false }
        do { reporte = try await Repositorio.shared.obtenerAdmin(id) } catch { Avisos.shared.mostrar(error) }
    }

    private func prepararAsignacion(reasignar: Bool) {
        cargando = true
        Task {
            defer { cargando = false }
            do {
                let todos = try await Repositorio.shared.tecnicos(soloActivos: true)
                let disponibles = reasignar ? todos.filter { $0.id != reporte?.assignedTechnicianId } : todos
                if disponibles.isEmpty {
                    Avisos.shared.mostrar(reasignar
                        ? "No hay otro técnico activo disponible para reasignar." : "No hay técnicos activos disponibles.")
                } else {
                    hoja = .asignar(disponibles, reasignar: reasignar)
                }
            } catch {
                Avisos.shared.mostrar(error)
            }
        }
    }

    private func ejecutar(_ accion: @escaping () async throws -> ReportResponse) {
        cargando = true
        Task {
            defer { cargando = false }
            do {
                reporte = try await accion()
                Avisos.shared.mostrar("Acción realizada correctamente.")
            } catch {
                Avisos.shared.mostrar(error)
            }
        }
    }
}

private struct HojaAsignar: View {
    let tecnicos: [TechnicianResponse]
    let reasignar: Bool
    let alConfirmar: (Int64, String, String?) -> Void

    @Environment(\.dismiss) private var cerrar
    @State private var tecnico: Int64?
    @State private var prioridad: String
    @State private var observacion = ""
    @State private var error: String?

    init(
        tecnicos: [TechnicianResponse], reasignar: Bool, prioridadActual: String,
        alConfirmar: @escaping (Int64, String, String?) -> Void
    ) {
        self.tecnicos = tecnicos
        self.reasignar = reasignar
        self.alConfirmar = alConfirmar
        _prioridad = State(initialValue: prioridadActual)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Cuerpo(reasignar
                        ? "Seleccione un técnico diferente. El ticket volverá al estado Asignado."
                        : "Seleccione el técnico responsable y la prioridad.")
                    Seccion("Técnico")
                    ForEach(tecnicos) { t in
                        Button { tecnico = t.id; error = nil } label: {
                            HStack {
                                VStack(alignment: .leading) { Cuerpo(t.name); Apoyo(t.email) }
                                Spacer()
                                Image(systemName: tecnico == t.id ? "largecircle.fill.circle" : "circle")
                                    .foregroundStyle(tecnico == t.id ? Tema.verde : Tema.textoApoyo)
                            }
                            .tarjeta(borde: tecnico == t.id ? Tema.verde : Tema.borde)
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(tecnico == t.id ? .isSelected : [])
                    }
                    Seccion("Prioridad")
                    Picker("Prioridad", selection: $prioridad) {
                        ForEach(Prioridad.todas, id: \.self) { Text(verbatim: Formato.prioridad($0)).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    CampoMultilinea(
                        titulo: reasignar ? "Motivo u observación de la reasignación" : "Observación para el técnico (opcional)",
                        texto: $observacion
                    )
                    MensajeError(texto: error)
                    Button(reasignar ? "Reasignar técnico" : "Asignar técnico") { confirmar() }
                        .buttonStyle(.municipal(.primario))
                }
                .padding(16)
            }
            .scrollDismissesKeyboard(.interactively)
            .pantalla(reasignar ? "Reasignar técnico" : "Asignar técnico")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { BotonCerrar { cerrar() } }
            }
        }
    }

    private func confirmar() {
        guard let tecnico else {
            error = "Seleccione técnico y prioridad."
            return
        }
        cerrar()
        alConfirmar(tecnico, prioridad, observacion.recortado)
    }
}
