import Combine
import SwiftUI
import UIKit

struct VistaRaiz: View {
    @ObservedObject private var navegacion = Navegacion.shared
    @Environment(\.scenePhase) private var fase
    private let reloj = Timer.publish(every: 15, on: .main, in: .common).autoconnect()

    var body: some View {
        NavigationStack(path: $navegacion.ruta) {
            InicioView()
                .navigationDestination(for: Ruta.self) { VistaRuta(ruta: $0) }
        }
        .tint(.white)
        .environmentObject(navegacion)
        .background(DetectorToques { navegacion.registrarInteraccion() })
        .overlay(alignment: .bottom) { BarraAviso() }
        .onReceive(reloj) { _ in navegacion.comprobarExpiracion() }
        .onReceive(NotificationCenter.default.publisher(for: .sesionExpirada).receive(on: RunLoop.main)) { _ in
            navegacion.comprobarExpiracion()
        }
        .onChange(of: fase) { nueva in
            switch nueva {
            case .active:
                navegacion.registrarInteraccion()
                Notificaciones.shared.iniciarMonitor()
            case .background:
                Notificaciones.shared.detenerMonitor()
                Notificaciones.shared.programarSegundoPlano()
            default:
                break
            }
        }
    }
}

struct VistaRuta: View {
    let ruta: Ruta

    @ViewBuilder var body: some View {
        switch ruta {
        case .registro(let modoTecnico): RegistroView(modoTecnico: modoTecnico)
        case .confirmacion(let codigo, let estado): ConfirmacionView(codigo: codigo, estado: estado)
        case .seguimiento(let codigo): SeguimientoView(codigoInicial: codigo)
        case .misReportes: MisReportesView()
        case .login(let expirada): LoginView(sesionExpirada: expirada)
        case .cambiarPassword: CambiarPasswordView()
        case .adminDashboard: AdminDashboardView()
        case .adminTickets: AdminTicketsView()
        case .adminDetalle(let id): AdminDetalleView(id: id)
        case .adminTecnicos: AdminTecnicosView()
        case .adminTipos: AdminTiposView()
        case .tecnicoDashboard: TecnicoDashboardView()
        case .tecnicoTickets: TecnicoListaView(tipo: .activos)
        case .tecnicoHistorial: TecnicoListaView(tipo: .historial)
        case .tecnicoDetalle(let id): TecnicoDetalleView(id: id)
        }
    }
}

private struct BarraAviso: View {
    @ObservedObject private var avisos = Avisos.shared

    var body: some View {
        Group {
            if let mensaje = avisos.mensaje {
                Text(verbatim: mensaje)
                    .font(.subheadline)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(16)
                    .background(RoundedRectangle(cornerRadius: 12).fill(Color(white: 0.17)))
                    .padding(16)
                    .onTapGesture { avisos.ocultar() }
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.easeOut(duration: 0.2), value: avisos.mensaje)
    }
}

/// Observa los toques de toda la ventana sin interferir con ellos, para medir los 30
/// minutos de inactividad (dispatchTouchEvent en Android).
private struct DetectorToques: UIViewRepresentable {
    let alTocar: () -> Void

    func makeUIView(context: Context) -> VistaDetector { VistaDetector(alTocar: alTocar) }
    func updateUIView(_ vista: VistaDetector, context: Context) {}

    final class VistaDetector: UIView, UIGestureRecognizerDelegate {
        private let reconocedor: Reconocedor

        init(alTocar: @escaping () -> Void) {
            reconocedor = Reconocedor(alTocar: alTocar)
            super.init(frame: .zero)
            isUserInteractionEnabled = false
            reconocedor.delegate = self
        }

        required init?(coder: NSCoder) { fatalError("No se usa con storyboards") }

        override func didMoveToWindow() {
            super.didMoveToWindow()
            reconocedor.view?.removeGestureRecognizer(reconocedor)
            window?.addGestureRecognizer(reconocedor)
        }

        func gestureRecognizer(
            _ gestureRecognizer: UIGestureRecognizer,
            shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer
        ) -> Bool { true }
    }

    final class Reconocedor: UIGestureRecognizer {
        private let alTocar: () -> Void

        init(alTocar: @escaping () -> Void) {
            self.alTocar = alTocar
            super.init(target: nil, action: nil)
            cancelsTouchesInView = false
            delaysTouchesBegan = false
            delaysTouchesEnded = false
        }

        override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
            alTocar()
            state = .failed
        }
    }
}
