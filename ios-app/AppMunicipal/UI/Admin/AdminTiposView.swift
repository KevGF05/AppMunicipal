import SwiftUI

struct AdminTiposView: View {
    private enum Formulario: Identifiable {
        case nuevo, editar(ReportTypeResponse)
        var id: Int64 { if case .editar(let t) = self { return t.id } else { return -1 } }
        var tipo: ReportTypeResponse? { if case .editar(let t) = self { return t } else { return nil } }
    }

    @State private var todos: [ReportTypeResponse]?
    @State private var verInactivos = false
    @State private var formulario: Formulario?
    @State private var porCambiar: ReportTypeResponse?

    private var activos: Int { (todos ?? []).filter(\.active).count }
    private var inactivos: Int { (todos ?? []).count - activos }
    private var visibles: [ReportTypeResponse] { (todos ?? []).filter { $0.active != verInactivos } }

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 12) {
                Apoyo("Administre las categorías disponibles para los reportes ciudadanos y de patrullaje.")
                Seccion(verInactivos ? "Reportes desactivados" : "Reportes disponibles")
                if todos == nil {
                    ProgressView().frame(maxWidth: .infinity).padding(.top, 48)
                } else {
                    Apoyo(verInactivos ? "\(inactivos) " + Formato.plural(inactivos, "tipo desactivado", "tipos desactivados")
                        : "\(activos) " + Formato.plural(activos, "tipo activo", "tipos activos"))
                    Button(verInactivos ? "Ver activos (\(activos))" : "Ver desactivados (\(inactivos))") { verInactivos.toggle() }
                        .buttonStyle(.municipal(.contorno))
                    if visibles.isEmpty {
                        EstadoVacio(
                            titulo: "Sin tipos de reporte",
                            detalle: verInactivos ? "No hay tipos de reporte desactivados."
                                : "Todavía no hay tipos activos. Agregue el primero."
                        )
                    }
                    ForEach(Array(visibles.enumerated()), id: \.element.id) { indice, tipo in tarjeta(indice + 1, tipo) }
                }
            }
            .frame(maxWidth: 640)
            .padding(16)
            .frame(maxWidth: .infinity)
        }
        .pantalla("Tipos de reporte")
        .safeAreaInset(edge: .bottom) {
            Button { formulario = .nuevo } label: { Label("Agregar tipo de reporte", systemImage: "plus") }
                .buttonStyle(.municipal(.primario))
                .padding(16)
                .background(Tema.fondo.opacity(0.95))
        }
        .cargarAlAparecer { await cargar() }
        .deslizarParaActualizar { await cargar() }
        .sheet(item: $formulario) { f in
            HojaTipo(tipo: f.tipo) { nombre in guardar(f.tipo, nombre) }
        }
        .alert(porCambiar?.active == true ? "Desactivar tipo" : "Activar tipo", isPresented: Binding(
            get: { porCambiar != nil }, set: { if !$0 { porCambiar = nil } }
        ), presenting: porCambiar) { t in
            Button(t.active ? "Desactivar" : "Activar") { cambiarEstado(t) }
            Button("Cancelar", role: .cancel) {}
        } message: { t in
            Text(verbatim: t.active
                ? "\(t.name) dejará de aparecer para nuevos reportes. Los tickets existentes no se eliminarán."
                : "\(t.name) volverá a aparecer en el formulario de reportes.")
        }
    }

    private func tarjeta(_ numero: Int, _ tipo: ReportTypeResponse) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                Text(verbatim: "\(numero)").font(.subheadline.weight(.bold)).foregroundStyle(Tema.verde)
                    .frame(width: 34, height: 34).background(Circle().fill(Tema.verdeSuave))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 4) {
                    Text(verbatim: tipo.name).font(.headline).foregroundStyle(Tema.texto)
                    EtiquetaColor(texto: tipo.active ? "Disponible para reportes" : "Inactivo", estilo: Tema.activo(tipo.active))
                }
            }
            HStack(spacing: 10) {
                Button("Editar") { formulario = .editar(tipo) }.buttonStyle(.municipal(.secundario))
                Button(tipo.active ? "Desactivar" : "Activar") { porCambiar = tipo }.buttonStyle(.municipal(.atencion))
            }
        }
        .tarjeta()
    }

    private func cargar() async {
        do {
            todos = try await Repositorio.shared.tiposReporteAdmin()
        } catch where !error.esCancelacion {
            todos = todos ?? []
            Avisos.shared.mostrar(error)
        } catch {}
    }

    private func guardar(_ actual: ReportTypeResponse?, _ nombre: String) {
        ejecutar {
            if let actual {
                _ = try await Repositorio.shared.editarTipoReporte(actual.id, nombre: nombre)
                return "Tipo de reporte actualizado."
            }
            _ = try await Repositorio.shared.crearTipoReporte(nombre)
            verInactivos = false
            return "Tipo de reporte agregado y disponible para nuevos reportes."
        }
    }

    private func cambiarEstado(_ t: ReportTypeResponse) {
        ejecutar {
            _ = try await Repositorio.shared.cambiarEstadoTipoReporte(t.id, activo: !t.active)
            return t.active ? "Tipo desactivado." : "Tipo activado."
        }
    }

    private func ejecutar(_ accion: @escaping @MainActor () async throws -> String) {
        Task {
            do {
                Avisos.shared.mostrar(try await accion())
                await cargar()
            } catch {
                Avisos.shared.mostrar(error)
            }
        }
    }
}

private struct HojaTipo: View {
    let tipo: ReportTypeResponse?
    let alGuardar: (String) -> Void
    @Environment(\.dismiss) private var cerrar
    @State private var nombre: String
    @State private var error: String?

    init(tipo: ReportTypeResponse?, alGuardar: @escaping (String) -> Void) {
        self.tipo = tipo
        self.alGuardar = alGuardar
        _nombre = State(initialValue: tipo?.name ?? "")
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Cuerpo(tipo == nil
                        ? "Ingrese un nombre claro para la categoría. Se mostrará en el formulario de nuevos reportes."
                        : "El cambio se aplicará a reportes futuros. Los tickets históricos conservan el nombre original.")
                    CampoTexto(titulo: "Nombre del tipo de reporte", texto: $nombre, error: error)
                    Button(tipo == nil ? "Agregar" : "Guardar") { guardar() }.buttonStyle(.municipal(.primario))
                }
                .padding(16)
            }
            .pantalla(tipo == nil ? "Agregar tipo de reporte" : "Editar tipo de reporte")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { BotonCerrar { cerrar() } }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private func guardar() {
        let n = nombre.espaciosNormalizados
        if n.count < 3 {
            error = "Ingrese un nombre de al menos 3 caracteres."
        } else if n.count > 80 {
            error = "Use un máximo de 80 caracteres."
        } else {
            cerrar()
            alGuardar(n)
        }
    }
}
