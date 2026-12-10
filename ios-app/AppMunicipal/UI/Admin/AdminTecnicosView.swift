import SwiftUI

struct AdminTecnicosView: View {
    private enum Formulario: Identifiable {
        case nuevo, editar(TechnicianResponse)
        var id: Int64 { if case .editar(let t) = self { return t.id } else { return -1 } }
        var tecnico: TechnicianResponse? { if case .editar(let t) = self { return t } else { return nil } }
    }

    private enum Confirmacion {
        case estado(TechnicianResponse), password(TechnicianResponse)
        var titulo: String {
            switch self {
            case .estado(let t): return t.active ? "Desactivar técnico" : "Activar técnico"
            case .password: return "Restablecer contraseña"
            }
        }
        var mensaje: String {
            switch self {
            case .estado(let t):
                return t.active ? "\(t.name) no podrá iniciar sesión ni recibir nuevas asignaciones."
                    : "\(t.name) podrá volver a iniciar sesión y recibir asignaciones."
            case .password(let t):
                return "La contraseña de \(t.name) volverá a ser Tecnico123*. Se cerrará su sesión y deberá crear una contraseña nueva al ingresar."
            }
        }
        var accion: String {
            switch self {
            case .estado(let t): return t.active ? "Desactivar" : "Activar"
            case .password: return "Restablecer"
            }
        }
    }

    @State private var todos: [TechnicianResponse]?
    @State private var activos = true
    @State private var formulario: Formulario?
    @State private var confirmacion: Confirmacion?

    private var visibles: [TechnicianResponse] { (todos ?? []).filter { $0.active == activos } }

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 12) {
                Apoyo("Cree cuentas, edite datos y controle quién puede recibir tickets.")
                ChipsFiltro(opciones: [(true, "Activos"), (false, "Inactivos")], seleccion: $activos)
                    .padding(.horizontal, -16)
                if todos == nil {
                    ProgressView().frame(maxWidth: .infinity).padding(.top, 48)
                } else if visibles.isEmpty {
                    EstadoVacio(titulo: "Sin técnicos en este filtro", detalle: "Cambie el filtro o cree una cuenta nueva.")
                } else {
                    ForEach(visibles) { tarjeta($0) }
                }
            }
            .frame(maxWidth: 640)
            .padding(16)
            .frame(maxWidth: .infinity)
        }
        .pantalla("Administrar técnicos")
        .safeAreaInset(edge: .bottom) {
            Button { formulario = .nuevo } label: { Label("Crear técnico", systemImage: "plus") }
                .buttonStyle(.municipal(.primario))
                .padding(16)
                .background(Tema.fondo.opacity(0.95))
        }
        .cargarAlAparecer { await cargar() }
        .deslizarParaActualizar { await cargar() }
        .sheet(item: $formulario) { f in
            HojaTecnico(tecnico: f.tecnico) { nombre, apellido, telefono in
                guardar(f.tecnico, nombre, apellido, telefono)
            }
        }
        .alert(confirmacion?.titulo ?? "", isPresented: Binding(
            get: { confirmacion != nil }, set: { if !$0 { confirmacion = nil } }
        ), presenting: confirmacion) { c in
            Button(c.accion) { aplicar(c) }
            Button("Cancelar", role: .cancel) {}
        } message: { c in Text(verbatim: c.mensaje) }
    }

    private func tarjeta(_ t: TechnicianResponse) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top) {
                Text(verbatim: t.name).font(.headline).foregroundStyle(Tema.texto)
                Spacer()
                EtiquetaColor(texto: t.active ? "Activo" : "Inactivo", estilo: Tema.activo(t.active))
            }
            Cuerpo(t.email)
            Apoyo(t.phoneNumber.flatMap { $0.recortado.isEmpty ? nil : $0 } ?? "Teléfono pendiente")
            if t.passwordChangeRequired {
                Text("Contraseña temporal pendiente de cambio").font(.footnote.weight(.semibold))
                    .foregroundStyle(Tema.avisoPausaTexto)
            }
            HStack(spacing: 10) {
                Button("Editar") { formulario = .editar(t) }.buttonStyle(.municipal(.secundario))
                Button(t.active ? "Desactivar" : "Activar") { confirmacion = .estado(t) }.buttonStyle(.municipal(.atencion))
            }
            Button("Restablecer contraseña temporal") { confirmacion = .password(t) }.buttonStyle(.municipal(.texto))
        }
        .tarjeta()
    }

    private func cargar() async {
        do {
            todos = try await Repositorio.shared.tecnicos(soloActivos: false)
        } catch where !error.esCancelacion {
            todos = todos ?? []
            Avisos.shared.mostrar(error)
        } catch {}
    }

    private func guardar(_ actual: TechnicianResponse?, _ nombre: String, _ apellido: String, _ telefono: String) {
        ejecutar {
            if let actual {
                let t = try await Repositorio.shared.editarTecnico(actual.id, nombre: nombre, apellido: apellido, telefono: telefono)
                return "Técnico actualizado. Correo: \(t.email)"
            }
            let t = try await Repositorio.shared.crearTecnico(nombre: nombre, apellido: apellido, telefono: telefono)
            return "Técnico creado. Correo: \(t.email). Contraseña temporal: Tecnico123*"
        }
    }

    private func aplicar(_ c: Confirmacion) {
        ejecutar {
            switch c {
            case .estado(let t):
                _ = try await Repositorio.shared.cambiarEstadoTecnico(t.id, activo: !t.active)
                return t.active ? "Técnico desactivado." : "Técnico activado."
            case .password(let t):
                _ = try await Repositorio.shared.resetPasswordTecnico(t.id)
                return "Contraseña restablecida a Tecnico123*."
            }
        }
    }

    private func ejecutar(_ accion: @escaping () async throws -> String) {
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

private struct HojaTecnico: View {
    let tecnico: TechnicianResponse?
    let alGuardar: (String, String, String) -> Void

    @Environment(\.dismiss) private var cerrar
    @State private var nombre: String
    @State private var apellido: String
    @State private var telefono: String
    @State private var errorNombre: String?
    @State private var errorApellido: String?
    @State private var errorTelefono: String?

    init(tecnico: TechnicianResponse?, alGuardar: @escaping (String, String, String) -> Void) {
        self.tecnico = tecnico
        self.alGuardar = alGuardar
        let partes = tecnico.map(ValidadorTecnico.partesNombre) ?? ("", "")
        _nombre = State(initialValue: partes.0)
        _apellido = State(initialValue: partes.1)
        _telefono = State(initialValue: tecnico?.phoneNumber ?? "")
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    CampoTexto(titulo: "Nombre", texto: $nombre, error: errorNombre, mayusculas: .words)
                    CampoTexto(titulo: "Apellido", texto: $apellido, error: errorApellido, mayusculas: .words)
                    CampoTexto(titulo: "Número de teléfono", texto: $telefono, error: errorTelefono, teclado: .phonePad)
                    Cuerpo("Correo generado: \(ValidadorTecnico.correo(nombre: nombre, apellido: apellido) ?? "pendiente")")
                    Apoyo("El correo se genera con el nombre y la primera letra del apellido usando pmunicipalidad.hn.")
                    if tecnico == nil {
                        Apoyo("Contraseña temporal para cuentas nuevas o restablecidas: Tecnico123*")
                    }
                    Button(tecnico == nil ? "Crear" : "Guardar") { guardar() }.buttonStyle(.municipal(.primario))
                }
                .padding(16)
            }
            .scrollDismissesKeyboard(.interactively)
            .pantalla(tecnico == nil ? "Crear técnico" : "Editar técnico")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { BotonCerrar { cerrar() } }
            }
        }
    }

    private func guardar() {
        let n = nombre.recortado, a = apellido.recortado, t = telefono.recortado
        errorNombre = n.count < 2 ? "Ingrese el nombre del técnico." : nil
        errorApellido = a.count < 2 ? "Ingrese el apellido del técnico." : nil
        errorTelefono = ValidadorTecnico.telefonoValido(t) ? nil : "Ingrese un teléfono válido."
        guard errorNombre == nil, errorApellido == nil, errorTelefono == nil else { return }
        cerrar()
        alGuardar(n, a, t)
    }
}
