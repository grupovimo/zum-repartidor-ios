import SwiftUI

@main
struct ZumRepartidorApp: App {
    @State private var estado = Estado()

    var body: some Scene {
        WindowGroup {
            Raiz()
                .environment(estado)
                .preferredColorScheme(.dark)
                .dynamicTypeSize(...DynamicTypeSize.xLarge)
                .tint(Color.mostaza)
                .task {
                    await estado.cargar()
                    await Arranque.abrir(en: estado)
                }
        }
    }
}

/// Las tres pestañas (Turno, Ganancias, Perfil). Durante un viaje la barra se esconde y queda el turno.
struct Raiz: View {
    @Environment(Estado.self) private var estado

    var body: some View {
        @Bindable var e = estado
        ZStack {
            Color.fondo.ignoresSafeArea()
            TurnoPantalla()
                .medirSafeAreaInferior("turno")
                .opacity(estado.pestana == .turno ? 1 : 0)
                .allowsHitTesting(estado.pestana == .turno)
            GananciasPantalla()
                .medirSafeAreaInferior("ganancias")
                .opacity(estado.pestana == .ganancias ? 1 : 0)
                .allowsHitTesting(estado.pestana == .ganancias)
            PerfilPantalla()
                .medirSafeAreaInferior("perfil")
                .opacity(estado.pestana == .perfil ? 1 : 0)
                .allowsHitTesting(estado.pestana == .perfil)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if estado.fase.libre {
                BarraPestanas().transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .defaultScrollAnchor(Arranque.alFinal ? .bottom : nil)
        .animation(.easeInOut(duration: 0.25), value: estado.fase.libre)
        .onChange(of: estado.fase.libre) { _, libre in
            if !libre { estado.pestana = .turno }
        }
        .sheet(item: $e.hoja) { m in
            DestinoModal(modal: m)
                .environment(estado)
                .presentationDetents(m.detents)
                .presentationDragIndicator(.visible)
                .presentationCornerRadius(28)
                .presentationBackground(Color.sup)
                .preferredColorScheme(.dark)
        }
        .fullScreenCover(item: $e.cubierta) { m in
            DestinoModal(modal: m).environment(estado).preferredColorScheme(.dark)
        }
        .capas()
    }
}

extension Modal {
    var detents: Set<PresentationDetent> {
        switch self {
        case .chat, .notificaciones, .papel: return [.large]
        case .moto: return [.large]
        default: return [.medium, .large]
        }
    }
}

/// Qué se dibuja para cada modal.
struct DestinoModal: View {
    let modal: Modal
    var body: some View {
        Group {
            switch modal {
            case .notificaciones: NotificacionesHoja()
            case .papel(let id): PapelHoja(id: id)
            case .moto: MotoHoja()
            case .probar: ProbarHoja()
            case .chat: ChatHoja()
            case .llamada(let aLocal): LlamadaPantalla(aLocal: aLocal)
            case .sinCodigo: SinCodigoHoja()
            case .ayudaRetiro: AyudaRetiroHoja()
            case .desconectar: DesconectarHoja()
            }
        }
        .capas()
    }
}

/// Qué pantalla abrir al arrancar (`-pantalla pedido`, `-pantalla entregar`, …). Sólo para capturas y pruebas.
/// La lista está en pantallas.txt.
enum Arranque {
    static var pantalla: String? {
        let p = UserDefaults.standard.string(forKey: "pantalla")
        return p?.isEmpty == true ? nil : p
    }

    /// `-alFinal YES`: las listas arrancan abajo de todo (para capturar el final de cada pantalla).
    static var alFinal: Bool { ProcessInfo.processInfo.arguments.contains("-alFinal") }

    @MainActor
    static func abrir(en e: Estado) async {
        guard let p = pantalla else { return }
        let pedido = DatosDeMuestra.pedidos[0]
        switch p {
        case "ganancias": e.pestana = .ganancias
        case "perfil": e.pestana = .perfil
        case "notificaciones": e.abrir(.notificaciones)
        case "papel": e.pestana = .perfil; e.abrir(.papel("registro"))
        case "moto": e.pestana = .perfil; e.abrir(.moto)
        case "probar": e.pestana = .perfil; e.abrir(.probar)
        case "sin-conexion":
            await e.probarSinConexion(true)
        case "buscando":
            e.conectadoDesde = Date().addingTimeInterval(-12 * 60)
            await e.probarSinPedidos(true)
            e.fase = .buscando
        case "tranquilo":
            e.conectadoDesde = Date().addingTimeInterval(-25 * 60)
            e.fase = .tranquilo
        case "pedido":
            e.conectadoDesde = Date().addingTimeInterval(-6 * 60)
            e.fase = .ofrecido(pedido)
        case "ir-al-local":
            e.conectadoDesde = Date().addingTimeInterval(-9 * 60)
            e.fase = .ofrecido(pedido)
            await e.aceptar(pedido)
        case "retirar":
            e.fase = .ofrecido(pedido)
            await e.aceptar(pedido)
            e.fase = .retirando(pedido)
        case "ir-al-cliente", "chat", "llamada":
            e.fase = .ofrecido(pedido)
            await e.aceptar(pedido)
            e.fase = .alCliente(pedido)
            e.progreso = 0.12
            if p == "chat" { e.abrir(.chat) }
            if p == "llamada" { e.abrir(.llamada(aLocal: false)) }
        case "entregar", "sin-codigo":
            e.fase = .ofrecido(pedido)
            await e.aceptar(pedido)
            e.fase = .entregando(pedido)
            if p == "sin-codigo" { e.abrir(.sinCodigo) }
        case "entregado":
            e.fase = .ofrecido(pedido)
            await e.aceptar(pedido)
            e.fase = .entregando(pedido)
            _ = await e.entregar(pedido, codigo: pedido.cliente.codigo)
        case "desconectar":
            e.conectadoDesde = Date().addingTimeInterval(-48 * 60)
            e.fase = .buscando
            await e.probarSinPedidos(true)
            e.abrir(.desconectar)
        default: break
        }
    }
}

/// Cuánto safe area inferior recibe cada pestaña (lo leen los tests de humo).
@MainActor
enum RegistroSafeArea {
    static var inferior: [String: CGFloat] = [:]
}

extension View {
    func medirSafeAreaInferior(_ clave: String) -> some View {
        onGeometryChange(for: CGFloat.self) { $0.safeAreaInsets.bottom } action: { RegistroSafeArea.inferior[clave] = $0 }
    }
}
