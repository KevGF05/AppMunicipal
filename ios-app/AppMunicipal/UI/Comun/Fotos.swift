import AVFoundation
import ImageIO
import SwiftUI
import UIKit

/// Descarga y reduce las fotografías de los reportes, con caché en memoria.
actor CargadorFotos {
    static let shared = CargadorFotos()
    private let cache = NSCache<NSURL, UIImage>()

    func cargar(_ url: URL) async -> UIImage? {
        if let imagen = cache.object(forKey: url as NSURL) { return imagen }
        var request = URLRequest(url: url)
        request.timeoutInterval = 60
        // Sin cabecera de sesión: las fotos se sirven públicas o con URL firmada.
        guard let (datos, respuesta) = try? await URLSession.shared.data(for: request),
              (respuesta as? HTTPURLResponse)?.statusCode == 200,
              let imagen = Self.reducir(datos, maximo: 1080) else { return nil }
        cache.setObject(imagen, forKey: url as NSURL)
        return imagen
    }

    private static func reducir(_ datos: Data, maximo: CGFloat) -> UIImage? {
        let opciones: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: maximo
        ]
        guard let fuente = CGImageSourceCreateWithData(datos as CFData, nil),
              let cg = CGImageSourceCreateThumbnailAtIndex(fuente, 0, opciones as CFDictionary) else { return nil }
        return UIImage(cgImage: cg)
    }
}

struct FotoRemota: View {
    let url: URL?
    let descripcion: String
    @State private var imagen: UIImage?
    @State private var fallo = false

    var body: some View {
        MarcoFoto(imagen: imagen, descripcion: descripcion) {
            if fallo {
                Label("Fotografía no disponible", systemImage: "photo").font(.footnote)
            } else {
                ProgressView()
            }
        }
        .task(id: url) {
            fallo = false
            guard let url else { fallo = true; return }
            let resultado = await CargadorFotos.shared.cargar(url)
            guard !Task.isCancelled else { return }
            imagen = resultado
            fallo = resultado == nil
        }
    }
}

struct MarcoFoto<Vacio: View>: View {
    let imagen: UIImage?
    let descripcion: String
    @ViewBuilder let vacio: Vacio

    var body: some View {
        RoundedRectangle(cornerRadius: 12)
            .fill(Tema.superficieAlterna)
            .frame(maxWidth: .infinity)
            .frame(height: 220)
            .overlay {
                if let imagen {
                    Image(uiImage: imagen).resizable().scaledToFill()
                } else {
                    vacio.foregroundStyle(Tema.textoApoyo)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Tema.borde, lineWidth: 1))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(descripcion)
            .accessibilityAddTraits(.isImage)
    }
}

enum ProcesadorFoto {
    /// Vuelve a dibujar la fotografía: corrige la orientación, limita el tamaño (el
    /// servidor acepta 10 MB) y elimina todos los metadatos, incluida la ubicación GPS.
    static func jpeg(_ imagen: UIImage, ladoMaximo: CGFloat = 2048) -> Data? {
        let mayor = max(imagen.size.width, imagen.size.height)
        guard mayor > 0 else { return nil }
        let escala = min(1, ladoMaximo / mayor)
        let destino = CGSize(
            width: (imagen.size.width * escala).rounded(), height: (imagen.size.height * escala).rounded()
        )
        let formato = UIGraphicsImageRendererFormat()
        formato.scale = 1
        formato.opaque = true
        return UIGraphicsImageRenderer(size: destino, format: formato)
            .image { _ in imagen.draw(in: CGRect(origin: .zero, size: destino)) }
            .jpegData(compressionQuality: 0.85)
    }
}

/// Cámara del sistema. En el simulador no existe cámara y se abre la fototeca para
/// poder probar; en un iPhone real solo se permite tomar la foto, igual que en Android.
struct SelectorCamara: UIViewControllerRepresentable {
    let alTerminar: (UIImage?) -> Void

    static var fuente: UIImagePickerController.SourceType? {
        if UIImagePickerController.isSourceTypeAvailable(.camera) { return .camera }
        #if targetEnvironment(simulator)
        return .photoLibrary
        #else
        return nil
        #endif
    }

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let selector = UIImagePickerController()
        selector.sourceType = Self.fuente ?? .photoLibrary
        selector.delegate = context.coordinator
        return selector
    }

    func updateUIViewController(_ controlador: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinador { Coordinador(alTerminar: alTerminar) }

    final class Coordinador: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let alTerminar: (UIImage?) -> Void
        init(alTerminar: @escaping (UIImage?) -> Void) { self.alTerminar = alTerminar }

        func imagePickerController(
            _ picker: UIImagePickerController,
            didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]
        ) {
            alTerminar(info[.originalImage] as? UIImage)
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) { alTerminar(nil) }
    }
}

/// Botón que pide permiso, abre la cámara y entrega la foto ya procesada.
struct BotonCamara: View {
    let titulo: String
    let mensajePermiso: String
    let alObtener: (UIImage, Data) -> Void
    var alCancelar: () -> Void = {}

    @State private var mostrarCamara = false
    @State private var permisoDenegado = false

    var body: some View {
        Button { solicitar() } label: { Label(titulo, systemImage: "camera.fill") }
            .buttonStyle(.municipal(.secundario))
            .fullScreenCover(isPresented: $mostrarCamara) {
                SelectorCamara { imagen in
                    mostrarCamara = false
                    if let imagen, let datos = ProcesadorFoto.jpeg(imagen), let final = UIImage(data: datos) {
                        alObtener(final, datos)
                    } else {
                        alCancelar()
                    }
                }
                .ignoresSafeArea()
            }
            .alert("Cámara deshabilitada", isPresented: $permisoDenegado) {
                Button("Abrir configuración") {
                    if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
                }
                Button("Cancelar", role: .cancel) {}
            } message: {
                Text(verbatim: mensajePermiso)
            }
    }

    private func solicitar() {
        guard let fuente = SelectorCamara.fuente else {
            Avisos.shared.mostrar("Este dispositivo no tiene una cámara disponible.")
            return
        }
        guard fuente == .camera else { mostrarCamara = true; return }

        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            mostrarCamara = true
        case .notDetermined:
            Task { @MainActor in
                if await AVCaptureDevice.requestAccess(for: .video) { mostrarCamara = true } else { permisoDenegado = true }
            }
        default:
            permisoDenegado = true
        }
    }
}
