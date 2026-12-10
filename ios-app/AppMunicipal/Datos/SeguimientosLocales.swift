import Foundation

struct SeguimientoLocal: Codable, Identifiable, Hashable {
    let codigo: String
    var estado: String
    var fecha: Date
    var tipo: String?
    var id: String { codigo }
}

/// Códigos de seguimiento enviados desde este iPhone. El código es el único vínculo de
/// la persona con su reporte, así que se escribe de forma atómica y nunca se descarta
/// un archivo que no se pudo leer: se conserva aparte.
@MainActor
final class SeguimientosLocales: ObservableObject {
    static let shared = SeguimientosLocales()

    /// Del más reciente al más antiguo.
    @Published private(set) var todos: [SeguimientoLocal] = []
    private let archivo: URL

    init(archivo: URL? = nil) {
        self.archivo = archivo ?? Self.archivoPredeterminado()
        cargar()
    }

    func obtener(_ codigo: String) -> SeguimientoLocal? { todos.first { $0.codigo == codigo } }

    /// Si no se envía `tipo` se conserva el guardado, para que refrescar el estado no lo borre.
    func guardar(codigo: String, estado: String, tipo: String? = nil) {
        let nuevo = SeguimientoLocal(
            codigo: codigo, estado: estado, fecha: Date(),
            tipo: tipo ?? obtener(codigo)?.tipo
        )
        todos.removeAll { $0.codigo == codigo }
        todos.insert(nuevo, at: 0)
        escribir()
    }

    /// Actualiza el estado sin alterar el orden de la lista.
    func actualizarEstado(codigo: String, estado: String) {
        guard let indice = todos.firstIndex(where: { $0.codigo == codigo }) else { return }
        todos[indice].estado = estado
        todos[indice].fecha = Date()
        escribir()
    }

    func eliminar(_ codigo: String) {
        todos.removeAll { $0.codigo == codigo }
        escribir()
    }

    private func cargar() {
        guard let datos = try? Data(contentsOf: archivo) else { return }
        if let lista = try? JSONDecoder().decode([SeguimientoLocal].self, from: datos) {
            todos = lista
        } else {
            let respaldo = archivo.appendingPathExtension("danado")
            try? FileManager.default.removeItem(at: respaldo)
            try? FileManager.default.moveItem(at: archivo, to: respaldo)
        }
    }

    private func escribir() {
        guard let datos = try? JSONEncoder().encode(todos) else { return }
        try? FileManager.default.createDirectory(
            at: archivo.deletingLastPathComponent(), withIntermediateDirectories: true
        )
        try? datos.write(to: archivo, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        // Igual que allowBackup=false en Android: los códigos no salen del teléfono.
        var valores = URLResourceValues()
        valores.isExcludedFromBackup = true
        var url = archivo
        try? url.setResourceValues(valores)
    }

    private static func archivoPredeterminado() -> URL {
        let carpeta = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return carpeta.appendingPathComponent("AppMunicipal/seguimientos.json")
    }
}
