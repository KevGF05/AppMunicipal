import SwiftUI

// MARK: - Botones

struct EstiloBoton: ButtonStyle {
    enum Tipo { case primario, secundario, contorno, atencion, texto }
    let tipo: Tipo
    @Environment(\.isEnabled) private var habilitado

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body.weight(.semibold))
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity, minHeight: 50)
            .padding(.horizontal, 12)
            .foregroundStyle(colorTexto)
            .background(RoundedRectangle(cornerRadius: 12).fill(colorFondo))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(tipo == .contorno ? Tema.verde : .clear, lineWidth: 1))
            .contentShape(Rectangle())
            .opacity(habilitado ? (configuration.isPressed ? 0.75 : 1) : 0.45)
    }

    private var colorFondo: Color {
        switch tipo {
        case .primario: return Tema.verdeBoton
        case .secundario: return Tema.verdeSuave
        case .atencion: return Tema.amarillo
        case .contorno, .texto: return .clear
        }
    }

    private var colorTexto: Color {
        switch tipo {
        case .primario: return .white
        case .atencion: return Tema.textoSobreAmarillo
        default: return Tema.verde
        }
    }
}

extension ButtonStyle where Self == EstiloBoton {
    static func municipal(_ tipo: EstiloBoton.Tipo) -> EstiloBoton { EstiloBoton(tipo: tipo) }
}

// MARK: - Contenedores

extension View {
    func tarjeta(fondo: Color = Tema.superficie, borde: Color = Tema.borde) -> some View {
        padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 16).fill(fondo))
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(borde, lineWidth: 1))
    }

    /// Barra superior verde, fondo y título en línea comunes a todas las pantallas.
    func pantalla(_ titulo: String, subtitulo: String? = nil) -> some View {
        modifier(Pantalla(titulo: titulo, subtitulo: subtitulo))
    }

    /// Carga al aparecer (también al regresar de otra pantalla) y al volver a la app.
    func cargarAlAparecer(_ accion: @escaping () async -> Void) -> some View {
        modifier(CargaAlAparecer(accion: accion))
    }

    /// Deslizar para actualizar. Se ejecuta en una tarea propia para que el redibujado
    /// de la lista no cancele la petición a medias.
    func deslizarParaActualizar(_ accion: @escaping @MainActor () async -> Void) -> some View {
        refreshable { await Task { @MainActor in await accion() }.value }
    }
}

private struct Pantalla: ViewModifier {
    let titulo: String
    let subtitulo: String?
    @Environment(\.colorScheme) private var esquema

    func body(content: Content) -> some View {
        content
            .tint(Tema.verde)
            .background(Tema.fondo.ignoresSafeArea())
            .navigationTitle(titulo)
            .navigationBarTitleDisplayMode(.inline)
            // La barra siempre usa esquema oscuro (texto blanco), así que el color se
            // elige según el esquema real de la pantalla y no el de la barra.
            .toolbarBackground(esquema == .dark ? Tema.barraOscura : Tema.barraClara, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    VStack(spacing: 0) {
                        Text(verbatim: titulo).font(.headline).foregroundStyle(.white)
                        if let subtitulo, !subtitulo.isEmpty {
                            Text(verbatim: subtitulo).font(.caption).foregroundStyle(.white.opacity(0.85))
                        }
                    }
                    .lineLimit(1)
                    .accessibilityElement(children: .combine)
                }
            }
    }
}

private struct CargaAlAparecer: ViewModifier {
    let accion: () async -> Void
    @Environment(\.scenePhase) private var fase
    @State private var estuvoEnSegundoPlano = false

    func body(content: Content) -> some View {
        content
            .task { await accion() }
            .onChange(of: fase) { nueva in
                if nueva == .background { estuvoEnSegundoPlano = true }
                if nueva == .active && estuvoEnSegundoPlano {
                    estuvoEnSegundoPlano = false
                    Task { await accion() }
                }
            }
    }
}

// MARK: - Etiquetas y textos

struct EtiquetaColor: View {
    let texto: String
    let estilo: Tema.Etiqueta

    var body: some View {
        Text(verbatim: texto)
            .font(.caption.weight(.bold))
            .foregroundStyle(estilo.texto)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(Capsule().fill(estilo.fondo))
    }
}

struct EtiquetaEstado: View {
    let estado: String?
    var body: some View { EtiquetaColor(texto: Formato.estado(estado), estilo: Tema.estado(estado)) }
}

struct EtiquetaPrioridad: View {
    let prioridad: String?
    var body: some View {
        EtiquetaColor(texto: "Prioridad: \(Formato.prioridad(prioridad))", estilo: Tema.prioridad(prioridad))
    }
}

struct Seccion: View {
    let titulo: String
    init(_ titulo: String) { self.titulo = titulo }
    var body: some View {
        Text(verbatim: titulo).font(.headline).foregroundStyle(Tema.texto).accessibilityAddTraits(.isHeader)
    }
}

struct Apoyo: View {
    let texto: String
    init(_ texto: String) { self.texto = texto }
    var body: some View {
        Text(verbatim: texto).font(.footnote).foregroundStyle(Tema.textoApoyo)
            .fixedSize(horizontal: false, vertical: true)
    }
}

struct Cuerpo: View {
    let texto: String
    init(_ texto: String) { self.texto = texto }
    var body: some View {
        Text(verbatim: texto).font(.subheadline).foregroundStyle(Tema.texto)
            .fixedSize(horizontal: false, vertical: true)
    }
}

struct MensajeError: View {
    let texto: String?
    var body: some View {
        if let texto {
            Text(verbatim: texto).font(.caption).foregroundStyle(Tema.peligro)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

/// Recuadro de color para motivo de pausa y trabajo realizado.
struct RecuadroAviso: View {
    enum Tipo { case pausa, cierre }
    let tipo: Tipo
    let titulo: String
    let texto: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(verbatim: titulo).font(.subheadline.weight(.bold))
            Text(verbatim: texto).font(.subheadline).textSelection(.enabled)
                .fixedSize(horizontal: false, vertical: true)
        }
        .foregroundStyle(tipo == .pausa ? Tema.avisoPausaTexto : Tema.avisoCierreTexto)
        .tarjeta(
            fondo: tipo == .pausa ? Tema.avisoPausaFondo : Tema.avisoCierreFondo,
            borde: tipo == .pausa ? Tema.amarillo : Tema.verde
        )
    }
}

struct EstadoVacio: View {
    let titulo: String
    let detalle: String

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: "tray").font(.system(size: 44)).foregroundStyle(Tema.textoApoyo)
                .accessibilityHidden(true)
            Text(verbatim: titulo).font(.headline).foregroundStyle(Tema.texto)
            Text(verbatim: detalle).font(.subheadline).foregroundStyle(Tema.textoApoyo)
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 48)
        .padding(.horizontal, 24)
    }
}

// MARK: - Campos

/// Marco, título y error comunes a todos los campos de formulario.
struct MarcoCampo<Contenido: View>: View {
    let titulo: String
    var error: String?
    @ViewBuilder let contenido: Contenido

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(verbatim: titulo).font(.footnote.weight(.semibold)).foregroundStyle(Tema.textoApoyo)
                .accessibilityHidden(true)
            contenido
                .foregroundStyle(Tema.texto)
                .padding(12)
                .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 10).fill(Tema.superficie))
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(error == nil ? Tema.borde : Tema.peligro, lineWidth: 1)
                )
            MensajeError(texto: error)
        }
    }
}

struct CampoTexto: View {
    let titulo: String
    @Binding var texto: String
    var error: String?
    var teclado: UIKeyboardType = .default
    var contenido: UITextContentType?
    var mayusculas: TextInputAutocapitalization = .sentences

    var body: some View {
        MarcoCampo(titulo: titulo, error: error) {
            TextField("", text: $texto)
                .keyboardType(teclado)
                .textContentType(contenido)
                .textInputAutocapitalization(mayusculas)
                .autocorrectionDisabled()
                .accessibilityLabel(titulo)
        }
    }
}

struct CampoPassword: View {
    let titulo: String
    @Binding var texto: String
    var error: String?
    var contenido: UITextContentType = .password
    @State private var visible = false

    var body: some View {
        MarcoCampo(titulo: titulo, error: error) {
            HStack {
                Group {
                    if visible { TextField("", text: $texto) } else { SecureField("", text: $texto) }
                }
                .textContentType(contenido)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .accessibilityLabel(titulo)
                Button { visible.toggle() } label: {
                    Image(systemName: visible ? "eye.slash" : "eye").foregroundStyle(Tema.textoApoyo)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(visible ? "Ocultar contraseña" : "Mostrar contraseña")
            }
        }
    }
}

struct CampoMultilinea: View {
    let titulo: String
    @Binding var texto: String
    var error: String?
    var maximo = 500

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            MarcoCampo(titulo: titulo, error: error) {
                TextField("", text: $texto, axis: .vertical)
                    .lineLimit(4...10)
                    .accessibilityLabel(titulo)
            }
            Text(verbatim: "\(texto.count)/\(maximo)")
                .font(.caption2).foregroundStyle(Tema.textoApoyo)
                .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .onChange(of: texto) { nuevo in
            if nuevo.count > maximo { texto = String(nuevo.prefix(maximo)) }
        }
    }
}

// MARK: - Filtros

struct ChipsFiltro<Valor: Hashable>: View {
    let opciones: [(valor: Valor, titulo: String)]
    @Binding var seleccion: Valor

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(opciones, id: \.valor) { opcion in
                    let activa = opcion.valor == seleccion
                    Button { seleccion = opcion.valor } label: {
                        Text(verbatim: opcion.titulo)
                            .font(.subheadline.weight(activa ? .semibold : .regular))
                            .padding(.horizontal, 14)
                            .frame(minHeight: 36)
                            .foregroundStyle(activa ? Color.white : Tema.texto)
                            .background(Capsule().fill(activa ? Tema.verdeBoton : Tema.superficie))
                            .overlay(Capsule().stroke(activa ? .clear : Tema.borde, lineWidth: 1))
                            .frame(minHeight: 44)
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(activa ? .isSelected : [])
                }
            }
            .padding(.horizontal, 16)
        }
    }
}

// MARK: - Tickets

struct FilaReporte: View {
    let reporte: ReportResponse

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(verbatim: reporte.code).font(.subheadline.weight(.bold)).foregroundStyle(Tema.verde)
                Spacer()
                EtiquetaEstado(estado: reporte.status)
            }
            Text(verbatim: reporte.type).font(.headline).foregroundStyle(Tema.texto)
            Text(verbatim: reporte.address).font(.footnote).foregroundStyle(Tema.textoApoyo).lineLimit(2)
            EtiquetaPrioridad(prioridad: reporte.priority)
        }
        .multilineTextAlignment(.leading)
        .tarjeta()
        .accessibilityElement(children: .combine)
    }
}

struct TarjetaPanel: View {
    let icono: String
    var amarillo = false
    let titulo: String
    var numero: String?
    var etiquetaNumero: String?
    let detalle: String
    let accion: () -> Void

    var body: some View {
        Button(action: accion) {
            HStack(spacing: 16) {
                Image(systemName: icono)
                    .font(.title2)
                    .foregroundStyle(amarillo ? Tema.avisoPausaTexto : Tema.verde)
                    .frame(width: 52, height: 52)
                    .background(RoundedRectangle(cornerRadius: 14).fill(amarillo ? Tema.amarilloSuave : Tema.verdeSuave))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 4) {
                    Text(verbatim: titulo).font(.headline).foregroundStyle(Tema.texto)
                    if let numero {
                        HStack(alignment: .firstTextBaseline, spacing: 6) {
                            Text(verbatim: numero).font(.title2.weight(.bold)).foregroundStyle(Tema.verde)
                            if let etiquetaNumero { Apoyo(etiquetaNumero) }
                        }
                    }
                    Apoyo(detalle)
                }
                .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
                Image(systemName: "chevron.right").foregroundStyle(Tema.textoApoyo).accessibilityHidden(true)
            }
            .tarjeta()
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }
}

/// Botón para cerrar hojas modales.
struct BotonCerrar: View {
    let accion: () -> Void
    var body: some View {
        Button(action: accion) { Image(systemName: "xmark").fontWeight(.semibold) }
            .tint(.white)
            .accessibilityLabel("Cancelar")
    }
}
