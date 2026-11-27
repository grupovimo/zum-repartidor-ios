import SwiftUI
import XCTest
@testable import ZumRepartidor

/// Humo: monta cada pantalla con DatosDeMuestra en una ventana de verdad y la dibuja.
/// Si algo se cae al abrirla (como el `async let` que cerraba Tu Local Web en Release), salta acá.
/// Corre también en Release: `xcodebuild test -configuration Release ENABLE_TESTABILITY=YES …`.
@MainActor
final class PantallasTests: XCTestCase {
    private var ventana: UIWindow?
    private let pedido = DatosDeMuestra.pedidos[0]

    override func tearDown() {
        ventana?.isHidden = true
        ventana = nil
    }

    private func estadoDeMuestra() -> Estado {
        Estado(datos: DatosDeMuestra(demora: 0), panel: DatosDeMuestra.panel())
    }

    func montar<V: View>(_ vista: V, estado: Estado? = nil, segundos: Double = 0.4, file: StaticString = #filePath, line: UInt = #line) {
        let e = estado ?? estadoDeMuestra()
        let raiz = vista.environment(e).preferredColorScheme(.dark)
        let escena = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
        let v = escena.map { UIWindow(windowScene: $0) } ?? UIWindow(frame: CGRect(x: 0, y: 0, width: 375, height: 812))
        let host = UIHostingController(rootView: raiz)
        v.rootViewController = host
        v.makeKeyAndVisible()
        ventana = v
        RunLoop.main.run(until: Date().addingTimeInterval(segundos))
        host.view.layoutIfNeeded()
        XCTAssertGreaterThan(host.view.bounds.width, 0, file: file, line: line)
        XCTAssertNotNil(ImageRenderer(content: raiz.frame(width: 375, height: 812)).uiImage, file: file, line: line)
        v.isHidden = true
    }

    private func esperar(_ condicion: @escaping () -> Bool, segundos: Double = 3, file: StaticString = #filePath, line: UInt = #line) async {
        let limite = Date().addingTimeInterval(segundos)
        while !condicion() && Date() < limite { try? await Task.sleep(for: .milliseconds(20)) }
        XCTAssertTrue(condicion(), "no llegó a tiempo", file: file, line: line)
    }

    // MARK: - Base

    func testFuentes() {
        for n in ["ZumNunito-W700", "ZumNunito-W800", "ZumNunito-W900", "ZumNunito-W1000",
                  "ZumNunitoSans-W400", "ZumNunitoSans-W600", "ZumNunitoSans-W700", "ZumNunitoSans-W800"] {
            XCTAssertNotNil(UIFont(name: n, size: 15), n)
        }
    }

    func testImagenes() {
        for n in ["simbolo", "zas", "repartidor"] { XCTAssertNotNil(UIImage(named: n), n) }
    }

    func testIconos() {
        for i in Icono.allCases { XCTAssertNotNil(IconoVista(i).body, i.rawValue) }
    }

    func testFormato() {
        XCTAssertEqual(Formato.plata(340_000), "$\u{00A0}3.400")
        XCTAssertEqual(Formato.plata(18_640_000), "$\u{00A0}186.400")
        XCTAssertEqual(Formato.plata(125_050), "$\u{00A0}1.250,50")
        XCTAssertEqual(Formato.km(1_100), "1,1\u{00A0}km")
        XCTAssertEqual(Formato.km(3_400), "3,4\u{00A0}km")
        XCTAssertEqual(Formato.km(143_000), "143\u{00A0}km")
        XCTAssertEqual(Formato.km(200), "200\u{00A0}m")
        XCTAssertEqual(Formato.iniciales("Ana"), "AN")
        XCTAssertEqual(Formato.iniciales("Horno Varese"), "HV")
        XCTAssertEqual(Formato.duracion(minutos: 14), "14\u{00A0}min")
        XCTAssertEqual(Formato.duracion(minutos: 80), "1\u{00A0}h 20\u{00A0}min")
    }

    /// La historia del diseño: $ 2.400 de envío + $ 1.000 de propina, 3,4 km y 14 min en total.
    func testElPedidoDelDiseno() {
        XCTAssertEqual(pedido.ganancia, 340_000)
        XCTAssertEqual(pedido.metrosTotales, 3_400)
        XCTAssertEqual(pedido.minutosTotales, 14)
        XCTAssertEqual(pedido.unidades, 2)
        XCTAssertEqual(pedido.alLocal.indicacion(en: 0)?.texto, "Doblá a la derecha en Alem")
        XCTAssertEqual(pedido.alCliente.siguiente(en: 0)?.texto, "A la derecha en Alberti")
        let fin = pedido.alLocal.plano.punto(en: 1)
        XCTAssertEqual(fin, pedido.alLocal.plano.ruta.last)
    }

    /// El viaje entero: conectarse, aceptar, ir al local, retirar, ir al cliente, código equivocado y el bueno.
    func testElViajeEntero() async throws {
        let e = estadoDeMuestra()
        XCTAssertEqual(e.gananciaDeHoy, 0)
        await e.conectar()
        XCTAssertEqual(e.fase, .buscando)
        await esperar({ e.fase.clave == "ofrecido" })
        let p = try XCTUnwrap(e.fase.pedido)
        XCTAssertEqual(p.id, "4821")
        await e.aceptar(p)
        XCTAssertEqual(e.fase, .alLocal(p))
        XCTAssertEqual(e.mensajes.first?.texto, p.cliente.nota)
        await e.llegueAlLocal(p)
        XCTAssertEqual(e.fase, .retirando(p))
        await e.retirado(p)
        XCTAssertEqual(e.fase, .alCliente(p))
        await e.enviar("Estoy abajo")
        XCTAssertEqual(e.mensajes.count, 3)
        await e.llegueAlCliente(p)
        XCTAssertEqual(e.fase, .entregando(p))
        let mal = await e.entregar(p, codigo: "4800")
        XCTAssertEqual(mal, .codigoIncorrecto(intentos: 1))
        XCTAssertEqual(e.fase, .entregando(p))
        let bien = await e.entregar(p, codigo: p.cliente.codigo)
        XCTAssertNil(bien)
        XCTAssertEqual(e.fase.clave, "entregado")
        XCTAssertEqual(e.gananciaDeHoy, 340_000)
        XCTAssertEqual(e.viajesDeHoy.count, 1)
        XCTAssertEqual(e.resumen(.hoy).total, 340_000)
        e.seguirConectado()
        XCTAssertEqual(e.fase, .buscando)
        await esperar({ e.fase.clave == "ofrecido" })
        XCTAssertEqual(e.fase.pedido?.id, "4836")
        await e.rechazar(try XCTUnwrap(e.fase.pedido))
        XCTAssertEqual(e.fase, .buscando)
        await e.desconectar()
        XCTAssertEqual(e.fase, .desconectado)
    }

    /// El pedido vence: vuelve a buscar, avisa y ya no se puede aceptar (ni aunque llegue un toque tarde).
    func testPedidoVencido() async {
        let e = estadoDeMuestra()
        await e.conectar()
        await esperar({ e.fase.clave == "ofrecido" })
        guard let p = e.fase.pedido else { return XCTFail("no entró el pedido") }
        await e.rechazar(p, vencido: true)
        XCTAssertEqual(e.fase, .buscando)
        XCTAssertEqual(e.aviso?.texto, ErrorZum.pedidoVencido.texto)
        await e.aceptar(p)
        XCTAssertEqual(e.fase, .buscando, "un pedido vencido no se puede aceptar")
        await e.rechazar(p, vencido: true)
        XCTAssertEqual(e.fase, .buscando)
        await e.desconectar()
    }

    /// Código equivocado tres veces, con letras o corto: nunca cierra la entrega; el bueno sí.
    func testCodigoEquivocado() async {
        let e = estadoDeMuestra()
        e.fase = .ofrecido(pedido)
        await e.aceptar(pedido)
        await e.llegueAlLocal(pedido)
        await e.retirado(pedido)
        await e.llegueAlCliente(pedido)
        XCTAssertEqual(e.fase, .entregando(pedido))
        for i in 1...3 {
            let r = await e.entregar(pedido, codigo: "000" + String(i))
            XCTAssertEqual(r, .codigoIncorrecto(intentos: i))
        }
        let corto = await e.entregar(pedido, codigo: "48")
        XCTAssertEqual(corto, .codigoIncorrecto(intentos: 0))
        let letras = await e.entregar(pedido, codigo: "48a7")
        XCTAssertEqual(letras, .codigoIncorrecto(intentos: 0))
        XCTAssertEqual(e.fase, .entregando(pedido))
        XCTAssertEqual(e.viajesDeHoy.count, 0)
        let bien = await e.entregar(pedido, codigo: pedido.cliente.codigo)
        XCTAssertNil(bien)
        XCTAssertEqual(e.viajesDeHoy.count, 1)
        // Un segundo toque en «Entregar» no suma otro viaje.
        _ = await e.entregar(pedido, codigo: pedido.cliente.codigo)
        XCTAssertEqual(e.viajesDeHoy.count, 1)
    }

    /// Los pasos sólo avanzan desde la fase que corresponde: un toque viejo no salta etapas.
    func testPasosFueraDeOrden() async {
        let e = estadoDeMuestra()
        await e.aceptar(pedido)
        XCTAssertEqual(e.fase, .desconectado, "no se acepta lo que no se ofreció")
        e.fase = .ofrecido(pedido)
        await e.aceptar(pedido)
        await e.llegueAlCliente(pedido)
        XCTAssertEqual(e.fase, .alLocal(pedido))
        await e.retirado(pedido)
        XCTAssertEqual(e.fase, .alLocal(pedido))
        let r = await e.entregar(pedido, codigo: pedido.cliente.codigo)
        XCTAssertNil(r)
        XCTAssertEqual(e.fase, .alLocal(pedido))
        e.seguirConectado()
        XCTAssertEqual(e.fase, .alLocal(pedido))
    }

    /// La barra de pestañas no tapa el final de ninguna pestaña: cada una recibe abajo el lugar de la barra.
    func testLaBarraNoTapaElFinal() {
        RegistroSafeArea.inferior = [:]
        let e = estadoDeMuestra()
        XCTAssertTrue(e.fase.libre)
        let escena = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
        let v = escena.map { UIWindow(windowScene: $0) } ?? UIWindow(frame: CGRect(x: 0, y: 0, width: 375, height: 812))
        let host = UIHostingController(rootView: Raiz().environment(e))
        v.rootViewController = host
        v.makeKeyAndVisible()
        ventana = v
        RunLoop.main.run(until: Date().addingTimeInterval(0.6))
        let base = v.safeAreaInsets.bottom
        for clave in ["turno", "ganancias", "perfil"] {
            let medido = RegistroSafeArea.inferior[clave]
            XCTAssertNotNil(medido, "no se midió \(clave)")
            XCTAssertGreaterThanOrEqual(medido ?? 0, base + 44, "la barra tapa el final de \(clave)")
        }
    }

    /// Letra grande (el tope de la app): las pantallas se dibujan igual.
    func testLetraGrande() {
        montar(Raiz().dynamicTypeSize(.xLarge))
        let e = estadoDeMuestra()
        e.fase = .ofrecido(pedido)
        montar(TurnoPantalla().dynamicTypeSize(.xLarge), estado: e)
        montar(PerfilPantalla().dynamicTypeSize(.xLarge))
        montar(GananciasPantalla().dynamicTypeSize(.xLarge))
    }

    func testSinPedidosYSinConexion() async {
        let e = estadoDeMuestra()
        await e.probarSinPedidos(true)
        await e.conectar()
        await esperar({ e.fase == .tranquilo })
        e.irAZonaCaliente()
        XCTAssertEqual(e.fase, .buscando)
        await esperar({ e.fase == .tranquilo }, segundos: 4)
        await e.desconectar()
        await e.probarSinConexion(true)
        await e.conectar()
        XCTAssertEqual(e.fase, .desconectado)
        XCTAssertFalse(e.enLinea)
        XCTAssertEqual(e.aviso?.texto, ErrorZum.sinConexion.texto)
    }

    /// Las cuentas de ganancias cierran: la semana es la suma de sus días y el desglose da el total.
    func testGananciasCierran() {
        let e = estadoDeMuestra()
        for periodo in Periodo.allCases {
            let r = e.resumen(periodo)
            XCTAssertEqual(r.envios + r.propinas, r.total, periodo.rawValue)
            XCTAssertEqual(r.barras.reduce(0) { $0 + $1.total }, r.total, periodo.rawValue)
        }
        XCTAssertEqual(e.resumen(.semana).barras.count, 7)
        XCTAssertGreaterThan(e.resumen(.mes).viajes, 0)
        XCTAssertEqual(e.resumen(.hoy).viajes, 0)
    }

    // MARK: - Pantallas

    func testRaiz() { montar(Raiz()) }
    func testTurno() { montar(TurnoPantalla()) }
    func testGanancias() { montar(GananciasPantalla()) }
    func testPerfil() { montar(PerfilPantalla()) }

    func testFasesDelViaje() async {
        let v = Viaje(id: "v", fecha: .now, local: "Horno Varese", barrio: "Chauvín", envio: 240_000, propina: 100_000, metros: 3_400, minutos: 14)
        let fases: [Fase] = [.buscando, .tranquilo, .ofrecido(pedido), .alLocal(pedido), .retirando(pedido), .alCliente(pedido),
                             .entregando(pedido), .entregado(pedido, v)]
        for f in fases {
            let e = estadoDeMuestra()
            e.fase = f
            e.progreso = 0.4
            if f.pedido != nil { e.mensajes = [Mensaje(id: "1", mio: false, texto: "Hola", fecha: .now)] }
            montar(TurnoPantalla(), estado: e)
        }
    }

    func testHojas() {
        let e = estadoDeMuestra()
        e.fase = .alCliente(pedido)
        e.mensajes = [Mensaje(id: "1", mio: false, texto: "El timbre no anda", fecha: .now), Mensaje(id: "2", mio: true, texto: "Dale", fecha: .now)]
        let modales: [Modal] = [.notificaciones, .papel("registro"), .papel("licencia"), .moto, .probar, .chat, .llamada(aLocal: false),
                                .llamada(aLocal: true), .sinCodigo, .ayudaRetiro, .desconectar]
        for m in modales { montar(DestinoModal(modal: m), estado: e) }
    }

    func testSinConexionSeVe() async {
        let e = estadoDeMuestra()
        await e.probarSinConexion(true)
        montar(TurnoPantalla(), estado: e)
    }
}
