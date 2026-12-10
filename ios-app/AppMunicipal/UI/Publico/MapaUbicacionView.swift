import CoreLocation
import MapKit
import SwiftUI

struct UbicacionElegida: Equatable {
    var direccion: String
    var latitud: Double
    var longitud: Double
}

@MainActor
final class MapaModelo: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published var punto: CLLocationCoordinate2D?
    @Published var direccion = ""
    @Published var buscando = false

    private let ubicacion = CLLocationManager()
    private let geocodificador = CLGeocoder()
    private var busqueda: Task<Void, Never>?

    func iniciar(_ inicial: UbicacionElegida?) {
        ubicacion.delegate = self
        if ubicacion.authorizationStatus == .notDetermined { ubicacion.requestWhenInUseAuthorization() }
        guard let inicial, punto == nil else { return }
        punto = CLLocationCoordinate2D(latitude: inicial.latitud, longitude: inicial.longitud)
        direccion = inicial.direccion
    }

    func seleccionar(_ coordenada: CLLocationCoordinate2D) {
        punto = coordenada
        direccion = ""
        buscando = true
        busqueda?.cancel()
        geocodificador.cancelGeocode()
        busqueda = Task {
            // Espera breve: Apple limita la cantidad de búsquedas por minuto.
            try? await Task.sleep(nanoseconds: 350_000_000)
            guard !Task.isCancelled else { return }
            let lugar = try? await geocodificador.reverseGeocodeLocation(
                CLLocation(latitude: coordenada.latitude, longitude: coordenada.longitude),
                preferredLocale: Locale(identifier: "es_HN")
            ).first
            guard !Task.isCancelled else { return }
            direccion = Self.texto(lugar) ?? Formato.direccionPorCoordenadas(coordenada.latitude, coordenada.longitude)
            buscando = false
        }
    }

    var resultado: UbicacionElegida? {
        guard let punto else { return nil }
        let texto = direccion.recortado.isEmpty
            ? Formato.direccionPorCoordenadas(punto.latitude, punto.longitude) : direccion
        return UbicacionElegida(
            direccion: String(texto.prefix(300)), latitud: punto.latitude, longitud: punto.longitude
        )
    }

    static func texto(_ lugar: CLPlacemark?) -> String? {
        guard let lugar else { return nil }
        let calle = [lugar.thoroughfare, lugar.subThoroughfare].compactMap { $0 }.joined(separator: " ")
        let partes = [calle.isEmpty ? lugar.name : calle, lugar.subLocality, lugar.locality,
                      lugar.administrativeArea, lugar.country]
        var vistas = Set<String>()
        let unicas = partes.compactMap { $0?.recortado }.filter { !$0.isEmpty && vistas.insert($0).inserted }
        return unicas.isEmpty ? nil : unicas.joined(separator: ", ")
    }

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let estado = manager.authorizationStatus
        guard estado == .denied || estado == .restricted else { return }
        Task { @MainActor in
            Avisos.shared.mostrar("Sin permiso de ubicación puede seleccionar el punto manualmente en el mapa.")
        }
    }
}

struct MapaUbicacionView: View {
    let inicial: UbicacionElegida?
    let alConfirmar: (UbicacionElegida) -> Void

    @Environment(\.dismiss) private var cerrar
    @StateObject private var modelo = MapaModelo()

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Apoyo("Toque el punto exacto del mapa. Después puede mantener presionado y arrastrar el pin para ajustarlo.")
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(12)
                    .background(Tema.superficie)
                MapaConPin(punto: modelo.punto, centroInicial: inicial) { modelo.seleccionar($0) }
                panel
            }
            .pantalla("Seleccionar ubicación")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { BotonCerrar { cerrar() } }
            }
        }
        // Evita cerrar la hoja sin querer al mover el mapa.
        .interactiveDismissDisabled()
        .onAppear { modelo.iniciar(inicial) }
    }

    private var panel: some View {
        VStack(alignment: .leading, spacing: 8) {
            Cuerpo(modelo.punto == nil ? "Aún no ha colocado el pin."
                : modelo.buscando ? "Buscando la dirección…" : modelo.direccion)
            if let p = modelo.punto { Apoyo(Formato.coordenadas(p.latitude, p.longitude)) }
            Button("Usar esta ubicación") {
                if let resultado = modelo.resultado { alConfirmar(resultado) }
                cerrar()
            }
            .buttonStyle(.municipal(.primario))
            .disabled(modelo.punto == nil)
        }
        .padding(16)
        .background(Tema.superficie.ignoresSafeArea(edges: .bottom))
    }
}

/// MKMapView con pin arrastrable. Usa Apple Maps: no requiere clave de Google.
private struct MapaConPin: UIViewRepresentable {
    let punto: CLLocationCoordinate2D?
    let centroInicial: UbicacionElegida?
    let alSeleccionar: (CLLocationCoordinate2D) -> Void

    /// El Progreso, Yoro.
    private static let centro = CLLocationCoordinate2D(latitude: 15.4009, longitude: -87.8000)

    func makeUIView(context: Context) -> MKMapView {
        let mapa = MKMapView()
        mapa.delegate = context.coordinator
        mapa.showsUserLocation = true
        mapa.showsCompass = true

        let region: MKCoordinateRegion
        if let c = centroInicial {
            region = MKCoordinateRegion(
                center: CLLocationCoordinate2D(latitude: c.latitud, longitude: c.longitud),
                latitudinalMeters: 400, longitudinalMeters: 400
            )
        } else {
            region = MKCoordinateRegion(center: Self.centro, latitudinalMeters: 7000, longitudinalMeters: 7000)
        }
        mapa.setRegion(region, animated: false)

        let toque = UITapGestureRecognizer(target: context.coordinator, action: #selector(Coordinador.tocar(_:)))
        toque.delegate = context.coordinator
        mapa.addGestureRecognizer(toque)

        let boton = MKUserTrackingButton(mapView: mapa)
        boton.backgroundColor = .secondarySystemBackground
        boton.layer.cornerRadius = 8
        boton.translatesAutoresizingMaskIntoConstraints = false
        mapa.addSubview(boton)
        NSLayoutConstraint.activate([
            boton.trailingAnchor.constraint(equalTo: mapa.safeAreaLayoutGuide.trailingAnchor, constant: -16),
            boton.bottomAnchor.constraint(equalTo: mapa.safeAreaLayoutGuide.bottomAnchor, constant: -64),
            boton.widthAnchor.constraint(equalToConstant: 44),
            boton.heightAnchor.constraint(equalToConstant: 44)
        ])
        return mapa
    }

    func updateUIView(_ mapa: MKMapView, context: Context) {
        context.coordinator.alSeleccionar = alSeleccionar
        context.coordinator.colocar(punto, en: mapa)
    }

    func makeCoordinator() -> Coordinador { Coordinador(alSeleccionar: alSeleccionar) }

    final class Coordinador: NSObject, MKMapViewDelegate, UIGestureRecognizerDelegate {
        var alSeleccionar: (CLLocationCoordinate2D) -> Void
        private let pin = MKPointAnnotation()
        private var agregado = false
        private var arrastrando = false

        init(alSeleccionar: @escaping (CLLocationCoordinate2D) -> Void) {
            self.alSeleccionar = alSeleccionar
            pin.title = "Ubicación del reporte"
        }

        func colocar(_ punto: CLLocationCoordinate2D?, en mapa: MKMapView) {
            guard let punto, !arrastrando else { return }
            if pin.coordinate.latitude != punto.latitude || pin.coordinate.longitude != punto.longitude {
                pin.coordinate = punto
            }
            if !agregado {
                mapa.addAnnotation(pin)
                agregado = true
            }
        }

        @objc func tocar(_ gesto: UITapGestureRecognizer) {
            guard let mapa = gesto.view as? MKMapView else { return }
            alSeleccionar(mapa.convert(gesto.location(in: mapa), toCoordinateFrom: mapa))
        }

        /// Ignora toques sobre el propio pin o los botones del mapa.
        func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
            var vista = touch.view
            while let actual = vista, !(actual is MKMapView) {
                if actual is MKAnnotationView || actual is UIControl || actual is MKUserTrackingButton { return false }
                vista = actual.superview
            }
            return true
        }

        func mapView(_ mapView: MKMapView, viewFor annotation: MKAnnotation) -> MKAnnotationView? {
            guard annotation === pin else { return nil }
            let vista = mapView.dequeueReusableAnnotationView(withIdentifier: "pin")
                ?? MKMarkerAnnotationView(annotation: annotation, reuseIdentifier: "pin")
            vista.annotation = annotation
            vista.isDraggable = true
            return vista
        }

        func mapView(
            _ mapView: MKMapView, annotationView view: MKAnnotationView,
            didChange newState: MKAnnotationView.DragState, fromOldState oldState: MKAnnotationView.DragState
        ) {
            switch newState {
            case .starting, .dragging:
                arrastrando = true
            case .ending:
                arrastrando = false
                view.setDragState(.none, animated: true)
                alSeleccionar(pin.coordinate)
            case .canceling:
                arrastrando = false
                view.setDragState(.none, animated: true)
            default:
                break
            }
        }
    }
}
