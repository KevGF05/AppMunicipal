import SwiftUI

struct RegistroView: View {
    let modoTecnico: Bool

    @EnvironmentObject private var navegacion: Navegacion
    @State private var tipos = Self.tiposDeRespaldo
    @State private var tipo = ""
    @State private var ubicacion: UbicacionElegida?
    @State private var detalle = ""
    @State private var foto: UIImage?
    @State private var datosFoto: Data?
    @State private var consentimiento = false
    @State private var errores = ErroresReporte()
    @State private var enviando = false
    @State private var mostrarMapa = false
    @State private var codigoCreado: String?

    /// Coinciden con los tipos iniciales del backend, que valida el nombre con acentos.
    private static let tiposDeRespaldo = [
        "Señal de tránsito caída", "Señal de tránsito dañada", "Semáforo dañado", "Automóvil mal estacionado"
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Apoyo(modoTecnico
                    ? "Registre una incidencia detectada durante su recorrido. El ticket se enviará al panel administrativo para su revisión."
                    : "Seleccione la ubicación exacta y adjunte una fotografía. No solicitamos nombre, correo ni teléfono.")
                campoTipo
                campoUbicacion
                CampoMultilinea(titulo: "Detalle del reporte", texto: $detalle, error: errores.detalle)
                campoFoto
                campoConsentimiento
                if enviando { ProgressView().frame(maxWidth: .infinity) }
                Button(modoTecnico ? "Crear ticket" : "Enviar reporte anónimo") { enviar() }
                    .buttonStyle(.municipal(.primario))
                    .disabled(enviando || datosFoto == nil)
            }
            .frame(maxWidth: 640)
            .padding(16)
            .frame(maxWidth: .infinity)
        }
        .scrollDismissesKeyboard(.interactively)
        .disabled(enviando)
        .pantalla(modoTecnico ? "Crear ticket de patrullaje" : "Crear reporte anónimo")
        .navigationBarBackButtonHidden(enviando)
        .task { await cargarTipos() }
        .sheet(isPresented: $mostrarMapa) {
            MapaUbicacionView(inicial: ubicacion) {
                ubicacion = $0
                errores.ubicacion = nil
            }
        }
        .alert("Ticket creado", isPresented: Binding(
            get: { codigoCreado != nil }, set: { if !$0 { codigoCreado = nil } }
        )) {
            Button("Volver al panel") { navegacion.volver() }
        } message: {
            Text(verbatim: "El reporte \(codigoCreado ?? "") se envió al panel administrativo para revisión y asignación.")
        }
    }

    private var campoTipo: some View {
        MarcoCampo(titulo: "Tipo de reporte", error: errores.tipo) {
            Menu {
                Picker("Tipo de reporte", selection: $tipo) {
                    ForEach(tipos, id: \.self) { Text(verbatim: $0).tag($0) }
                }
            } label: {
                HStack {
                    Text(verbatim: tipo.isEmpty ? "Seleccione una opción" : tipo)
                        .foregroundStyle(tipo.isEmpty ? Tema.textoApoyo : Tema.texto)
                    Spacer()
                    Image(systemName: "chevron.up.chevron.down").foregroundStyle(Tema.textoApoyo)
                }
                .contentShape(Rectangle())
            }
            .accessibilityLabel("Tipo de reporte")
            .accessibilityValue(tipo)
        }
        .onChange(of: tipo) { _ in errores.tipo = nil }
    }

    private var campoUbicacion: some View {
        VStack(alignment: .leading, spacing: 10) {
            MarcoCampo(titulo: "Ubicación seleccionada", error: errores.ubicacion) {
                Text(verbatim: ubicacion?.direccion ?? "Pendiente")
                    .foregroundStyle(ubicacion == nil ? Tema.textoApoyo : Tema.texto)
            }
            Button { mostrarMapa = true } label: {
                Label("Seleccionar ubicación en el mapa", systemImage: "mappin.and.ellipse")
            }
            .buttonStyle(.municipal(.secundario))
            Apoyo(ubicacion.map { Formato.coordenadas($0.latitud, $0.longitud) } ?? "Coordenadas: pendientes")
        }
    }

    private var campoFoto: some View {
        VStack(alignment: .leading, spacing: 10) {
            Seccion("Evidencia fotográfica obligatoria")
            MarcoFoto(imagen: foto, descripcion: "Vista previa de la fotografía del reporte") {
                Image(systemName: "camera.fill").font(.system(size: 44))
            }
            MensajeError(texto: errores.foto)
            BotonCamara(
                titulo: foto == nil ? "Tomar fotografía" : "Cambiar fotografía",
                mensajePermiso: "Active el permiso de cámara en la configuración. Sin foto no se puede enviar el reporte.",
                alObtener: { imagen, datos in
                    foto = imagen
                    datosFoto = datos
                    errores.foto = nil
                },
                alCancelar: { if datosFoto == nil { Avisos.shared.mostrar("No se guardó la fotografía.") } }
            )
        }
    }

    private var campoConsentimiento: some View {
        VStack(alignment: .leading, spacing: 4) {
            Button { consentimiento.toggle() } label: {
                HStack(alignment: .firstTextBaseline, spacing: 12) {
                    Image(systemName: consentimiento ? "checkmark.square.fill" : "square")
                        .font(.title3)
                        .foregroundStyle(consentimiento ? Tema.verde : Tema.textoApoyo)
                    Cuerpo("Confirmo que la fotografía no muestra información personal innecesaria.")
                        .multilineTextAlignment(.leading)
                }
                .frame(minHeight: 48)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(consentimiento ? [.isButton, .isSelected] : .isButton)
            MensajeError(texto: errores.consentimiento)
        }
        .onChange(of: consentimiento) { if $0 { errores.consentimiento = nil } }
    }

    private func cargarTipos() async {
        do {
            let nombres = try await Repositorio.shared.tiposReportePublicos().filter(\.active).map(\.name)
            guard !nombres.isEmpty else { return }
            tipos = nombres
            if !tipo.isEmpty && !nombres.contains(tipo) { tipo = "" }
        } catch where !error.esCancelacion {
            Avisos.shared.mostrar("No fue posible actualizar los tipos de reporte. Se muestran las opciones predeterminadas.")
        } catch {}
    }

    private func enviar() {
        let entrada = EntradaReporte(
            tipo: tipo.recortado, ubicacion: ubicacion?.direccion.recortado ?? "",
            latitud: ubicacion?.latitud, longitud: ubicacion?.longitud,
            detalle: detalle.recortado, tieneFoto: datosFoto != nil, aceptaProteccionDatos: consentimiento
        )
        errores = ValidadorReporte.validar(entrada)
        guard errores.esValido, let lat = entrada.latitud, let lon = entrada.longitud, let datosFoto else {
            Avisos.shared.mostrar("Revise los campos marcados.")
            return
        }
        enviando = true
        Task {
            do {
                let r = try await Repositorio.shared.crearReporte(
                    tipo: entrada.tipo, descripcion: entrada.detalle, direccion: entrada.ubicacion,
                    latitud: lat, longitud: lon, foto: datosFoto
                )
                SeguimientosLocales.shared.guardar(codigo: r.code, estado: r.status, tipo: entrada.tipo)
                if modoTecnico {
                    codigoCreado = r.code
                } else {
                    navegacion.ruta = [.confirmacion(codigo: r.code, estado: r.status)]
                }
            } catch {
                Avisos.shared.mostrar(error)
            }
            enviando = false
        }
    }
}
