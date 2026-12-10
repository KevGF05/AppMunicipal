import Foundation

/// Valores que cambian entre entornos. Se definen en Config/App.xcconfig y llegan
/// aquí a través de Info.plist.
enum Configuracion {
    static let apiBaseURL: URL = {
        let valor = (Bundle.main.object(forInfoDictionaryKey: "API_BASE_URL") as? String) ?? ""
        return URL(string: valor.trimmingCharacters(in: .whitespaces))
            .flatMap { $0.host == nil ? nil : $0 }
            ?? URL(string: "https://appmunicipal-api.onrender.com/")!
    }()

    static let politicaPrivacidad = URL(
        string: "https://kevgf05.github.io/AppMunicipal/android-app/docs/politica-de-privacidad.html"
    )!

    /// Las fotografías llegan como ruta relativa (/uploads/...) o como URL firmada.
    static func urlFoto(_ valor: String?) -> URL? {
        guard let valor, !valor.trimmingCharacters(in: .whitespaces).isEmpty else { return nil }
        if valor.hasPrefix("http") { return URL(string: valor) }
        let base = apiBaseURL.absoluteString
        let baseLimpia = base.hasSuffix("/") ? String(base.dropLast()) : base
        let ruta = valor.hasPrefix("/") ? String(valor.dropFirst()) : valor
        return URL(string: baseLimpia + "/" + ruta)
    }
}
