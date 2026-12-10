import Foundation

struct ErrorAPI: LocalizedError {
    let mensaje: String
    var errorDescription: String? { mensaje }
}

extension Notification.Name {
    /// Se publica cuando una petición protegida se intenta con la sesión vencida.
    static let sesionExpirada = Notification.Name("sesionExpirada")
}

extension Error {
    /// Una petición cancelada (por ejemplo al salir de la pantalla) no es un fallo que
    /// deba mostrarse a la persona usuaria.
    var esCancelacion: Bool {
        self is CancellationError || (self as? URLError)?.code == .cancelled
    }
}

/// Equivalente de Retrofit + OkHttp en la app Android, sobre URLSession.
final class ClienteAPI {
    static let shared = ClienteAPI()

    private let sesionHTTP: URLSession
    private let almacen: SesionStore

    init(almacen: SesionStore = .shared) {
        self.almacen = almacen
        let config = URLSessionConfiguration.ephemeral
        // El servidor gratuito de Render se duerme y puede tardar más de un minuto en
        // responder la primera petición, por eso el límite es más alto que en Android.
        config.timeoutIntervalForRequest = 120
        config.timeoutIntervalForResource = 240
        config.requestCachePolicy = .reloadIgnoringLocalCacheData
        sesionHTTP = URLSession(configuration: config)
    }

    // MARK: JSON

    func obtener<R: Decodable>(_ ruta: String, query: [String: String] = [:]) async throws -> R {
        try await enviar(try solicitud("GET", ruta, query: query))
    }

    func enviarJSON<R: Decodable>(_ metodo: String, _ ruta: String) async throws -> R {
        try await enviar(try solicitud(metodo, ruta))
    }

    func enviarJSON<C: Encodable, R: Decodable>(_ metodo: String, _ ruta: String, cuerpo: C) async throws -> R {
        var request = try solicitud(metodo, ruta)
        request.setValue("application/json; charset=utf-8", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(cuerpo)
        return try await enviar(request)
    }

    // MARK: Multipart

    func enviarFormulario<R: Decodable>(
        _ ruta: String,
        campos: [(String, String)],
        campoFoto: String,
        foto: Data
    ) async throws -> R {
        let limite = "AppMunicipal-\(UUID().uuidString)"
        var request = try solicitud("POST", ruta)
        request.setValue("multipart/form-data; boundary=\(limite)", forHTTPHeaderField: "Content-Type")
        request.httpBody = Self.cuerpoMultipart(limite: limite, campos: campos, campoFoto: campoFoto, foto: foto)
        return try await enviar(request)
    }

    static func cuerpoMultipart(
        limite: String,
        campos: [(String, String)],
        campoFoto: String,
        foto: Data
    ) -> Data {
        var cuerpo = Data()
        func agregar(_ texto: String) { cuerpo.append(Data(texto.utf8)) }

        for (nombre, valor) in campos {
            agregar("--\(limite)\r\n")
            agregar("Content-Disposition: form-data; name=\"\(nombre)\"\r\n")
            agregar("Content-Type: text/plain; charset=utf-8\r\n\r\n")
            agregar("\(valor)\r\n")
        }
        agregar("--\(limite)\r\n")
        agregar("Content-Disposition: form-data; name=\"\(campoFoto)\"; filename=\"\(campoFoto).jpg\"\r\n")
        agregar("Content-Type: image/jpeg\r\n\r\n")
        cuerpo.append(foto)
        agregar("\r\n--\(limite)--\r\n")
        return cuerpo
    }

    // MARK: Interno

    private func solicitud(_ metodo: String, _ ruta: String, query: [String: String] = [:]) throws -> URLRequest {
        let esPublica = ruta.hasPrefix("api/public/") || ruta.hasPrefix("api/auth/")
        if !esPublica && !almacen.sesionActiva {
            NotificationCenter.default.post(name: .sesionExpirada, object: nil)
            throw ErrorAPI(mensaje: "La sesión expiró. Inicie sesión nuevamente.")
        }

        let base = Configuracion.apiBaseURL.absoluteString
        let baseConBarra = base.hasSuffix("/") ? base : base + "/"
        guard var componentes = URLComponents(string: baseConBarra + ruta) else {
            throw ErrorAPI(mensaje: "La dirección del servidor no es válida.")
        }
        if !query.isEmpty {
            componentes.queryItems = query.map { URLQueryItem(name: $0.key, value: $0.value) }
        }
        guard let url = componentes.url else {
            throw ErrorAPI(mensaje: "La dirección del servidor no es válida.")
        }

        var request = URLRequest(url: url)
        request.httpMethod = metodo
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        if almacen.sesionActiva, let token = almacen.token {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        return request
    }

    private func enviar<R: Decodable>(_ request: URLRequest) async throws -> R {
        let datos: Data
        let respuesta: URLResponse
        do {
            (datos, respuesta) = try await sesionHTTP.data(for: request)
        } catch let error as URLError where error.code != .cancelled {
            throw ErrorAPI(mensaje: Self.mensaje(para: error))
        }

        guard let http = respuesta as? HTTPURLResponse else {
            throw ErrorAPI(mensaje: "El servidor respondió de forma inesperada.")
        }
        guard (200..<300).contains(http.statusCode) else {
            let mensaje = (try? JSONDecoder().decode(ErrorResponse.self, from: datos))?.message ?? ""
            if !mensaje.isEmpty { throw ErrorAPI(mensaje: mensaje) }
            if http.statusCode == 401 || http.statusCode == 403 {
                throw ErrorAPI(mensaje: "La sesión ya no es válida. Cierre sesión e ingrese nuevamente.")
            }
            throw ErrorAPI(mensaje: "Error HTTP \(http.statusCode).")
        }
        guard !datos.isEmpty else { throw ErrorAPI(mensaje: "El servidor respondió sin datos.") }
        do {
            return try JSONDecoder().decode(R.self, from: datos)
        } catch {
            throw ErrorAPI(mensaje: "No fue posible interpretar la respuesta del servidor.")
        }
    }

    private static func mensaje(para error: URLError) -> String {
        switch error.code {
        case .notConnectedToInternet, .networkConnectionLost, .dataNotAllowed:
            return "No hay conexión a Internet."
        case .timedOut:
            return "El servidor tardó demasiado en responder. Intente nuevamente."
        default:
            return "No fue posible conectar con el servidor."
        }
    }
}
