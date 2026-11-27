import SwiftUI
import Observation
import UIKit

/// En qué parte del turno está el repartidor. Cada caso es una pantalla del diseño.
enum Fase: Equatable {
    /// r01: el mapa con las zonas calientes y «Deslizá para conectarte».
    case desconectado
    /// Conectado, esperando un pedido.
    case buscando
    /// Conectado y no entra nada (estado vacío).
    case tranquilo
    /// r02: pedido nuevo con la cuenta regresiva.
    case ofrecido(Pedido)
    /// r03: navegación al local.
    case alLocal(Pedido)
    /// r04: código al mostrador y lista de productos.
    case retirando(Pedido)
    /// r05: navegación al cliente, chat y llamada.
    case alCliente(Pedido)
    /// r06: el código de 4 números.
    case entregando(Pedido)
    /// El cierre del viaje con lo ganado.
    case entregado(Pedido, Viaje)

    var pedido: Pedido? {
        switch self {
        case .ofrecido(let p), .alLocal(let p), .retirando(let p), .alCliente(let p), .entregando(let p), .entregado(let p, _): return p
        default: return nil
        }
    }
    /// Sin viaje en curso: se ven las pestañas.
    var libre: Bool { self == .desconectado || self == .buscando || self == .tranquilo }
    var conectado: Bool { self != .desconectado }

    var clave: String {
        switch self {
        case .desconectado: return "desconectado"
        case .buscando: return "buscando"
        case .tranquilo: return "tranquilo"
        case .ofrecido: return "ofrecido"
        case .alLocal: return "alLocal"
        case .retirando: return "retirando"
        case .alCliente: return "alCliente"
        case .entregando: return "entregando"
        case .entregado: return "entregado"
        }
    }
}

enum Pestana: String, CaseIterable, Identifiable {
    case turno, ganancias, perfil
    var id: String { rawValue }
    var titulo: String { self == .turno ? "Turno" : self == .ganancias ? "Ganancias" : "Perfil" }
    var icono: Icono { self == .turno ? .moto : self == .ganancias ? .dinero : .usuario }
}

/// Lo que se abre arriba de todo: hojas y cubiertas.
enum Modal: Identifiable, Hashable {
    case notificaciones, papel(String), moto, probar, chat, llamada(aLocal: Bool), sinCodigo, ayudaRetiro, desconectar
    var id: String {
        switch self {
        case .notificaciones: return "notificaciones"
        case .papel(let p): return "papel-" + p
        case .moto: return "moto"
        case .probar: return "probar"
        case .chat: return "chat"
        case .llamada(let l): return l ? "llamada-local" : "llamada"
        case .sinCodigo: return "sin-codigo"
        case .ayudaRetiro: return "ayuda-retiro"
        case .desconectar: return "desconectar"
        }
    }
    /// Las que van a pantalla completa (la llamada).
    var cubre: Bool { if case .llamada = self { return true } else { return false } }
}

struct Aviso: Equatable, Identifiable {
    enum Tipo { case ok, error, info }
    let id = UUID()
    let texto: String
    var tipo: Tipo = .ok
}

/// Período de las ganancias (r07).
enum Periodo: String, CaseIterable, Identifiable {
    case hoy, semana, mes
    var id: String { rawValue }
    var titulo: String { self == .hoy ? "Hoy" : self == .semana ? "Semana" : "Mes" }
}

/// Una barra del gráfico de ganancias.
struct Barra: Identifiable, Hashable {
    let id: String
    let etiqueta: String
    let total: Centavos
    let viajes: Int
    let detalle: String
    let actual: Bool
    let futura: Bool
}

struct Resumen: Hashable {
    let total: Centavos
    let envios: Centavos
    let propinas: Centavos
    let viajes: Int
    let metros: Int
    let minutos: Int
    let subtitulo: String
    let barras: [Barra]
}

/// Lo único que leen las pantallas. Le pide todo a `datos` (una llamada detrás de otra, nada de `async let`).
@Observable @MainActor
final class Estado {
    private(set) var datos: Datos
    var panel: Panel

    // Turno y viaje
    var fase: Fase = .desconectado
    var conectadoDesde: Date?
    var enLinea = true
    var ocupado = false
    var mensajes: [Mensaje] = []
    var escribiendo = false
    /// Avance de la navegación del tramo en curso (0…1). Lo mueve la pantalla del mapa.
    var progreso: Double = 0

    // Pruebas
    var pruebaSinConexion = false
    var pruebaSinPedidos = false

    // Navegación
    var pestana: Pestana = .turno
    var hoja: Modal?
    var cubierta: Modal?
    var aviso: Aviso?

    @ObservationIgnored private var busqueda: Task<Void, Never>?
    @ObservationIgnored private var avisoTarea: Task<Void, Never>?
    /// «Ahora» para las cuentas (los tests lo fijan).
    @ObservationIgnored var reloj: () -> Date = { .now }

    init(datos: Datos? = nil, panel: Panel? = nil) {
        self.datos = datos ?? DatosDeMuestra()
        self.panel = panel ?? DatosDeMuestra.panel()
    }

    // MARK: - Lecturas

    var repartidor: Repartidor { panel.repartidor }
    var sinLeer: Int { panel.notificaciones.filter { !$0.leida }.count }
    func papel(_ id: String) -> Papel? { panel.papeles.first { $0.id == id } }

    var viajesDeHoy: [Viaje] { panel.viajes.filter { Fecha.calendario.isDate($0.fecha, inSameDayAs: reloj()) } }
    var gananciaDeHoy: Centavos { viajesDeHoy.reduce(0) { $0 + $1.total } }

    /// La zona con más pedidos, para el estado vacío.
    var zonaCaliente: Zona? { panel.zonas.first { $0.nivel == .muchos } ?? panel.zonas.first }

    func resumen(_ periodo: Periodo) -> Resumen {
        let hoy = reloj()
        let cal = Fecha.calendario
        switch periodo {
        case .hoy:
            let lista = viajesDeHoy
            let horas = [12, 13, 14, 15, 20, 21, 22, 23]
            let ahora = cal.component(.hour, from: hoy)
            let barras = horas.map { h -> Barra in
                let v = lista.filter { cal.component(.hour, from: $0.fecha) == h }
                return Barra(id: "h" + String(h), etiqueta: String(h), total: v.reduce(0) { $0 + $1.total }, viajes: v.count,
                             detalle: "De " + String(h) + " a " + String(h + 1), actual: h == ahora, futura: h > ahora)
            }
            return armar(lista, subtitulo: Fecha.diaNumero(hoy).capitalizandoPrimera, barras: barras)
        case .semana:
            let lunes = Fecha.lunes(de: hoy)
            let dias = (0..<7).compactMap { cal.date(byAdding: .day, value: $0, to: lunes) }
            let fin = cal.date(byAdding: .day, value: 7, to: lunes) ?? hoy
            let lista = panel.viajes.filter { $0.fecha >= lunes && $0.fecha < fin }
            let barras = dias.map { d -> Barra in
                let v = lista.filter { cal.isDate($0.fecha, inSameDayAs: d) }
                return Barra(id: "d" + String(cal.component(.day, from: d)), etiqueta: Fecha.letra(d), total: v.reduce(0) { $0 + $1.total },
                             viajes: v.count, detalle: Fecha.diaNumero(d).capitalizandoPrimera,
                             actual: cal.isDate(d, inSameDayAs: hoy), futura: d > hoy && !cal.isDate(d, inSameDayAs: hoy))
            }
            let ultimo = dias.last ?? hoy
            let sub = "Del " + Fecha.diaNumero(lunes) + " al " + Fecha.diaNumero(ultimo)
            return armar(lista, subtitulo: sub, barras: barras)
        case .mes:
            let inicio = cal.dateInterval(of: .month, for: hoy)?.start ?? hoy
            let finMes = cal.dateInterval(of: .month, for: hoy)?.end ?? hoy
            let lista = panel.viajes.filter { $0.fecha >= inicio && $0.fecha < finMes }
            let diasDelMes = cal.range(of: .day, in: .month, for: hoy)?.count ?? 30
            let hoyNum = cal.component(.day, from: hoy)
            var barras: [Barra] = []
            var desde = 1
            while desde <= diasDelMes {
                let hasta = min(desde + 6, diasDelMes)
                let v = lista.filter { (desde...hasta).contains(cal.component(.day, from: $0.fecha)) }
                let et = String(desde) + "–" + String(hasta)
                barras.append(Barra(id: "s" + String(desde), etiqueta: et, total: v.reduce(0) { $0 + $1.total }, viajes: v.count,
                                    detalle: "Del " + String(desde) + " al " + String(hasta),
                                    actual: (desde...hasta).contains(hoyNum), futura: desde > hoyNum))
                desde = hasta + 1
            }
            return armar(lista, subtitulo: Fecha.mes(hoy).capitalizandoPrimera, barras: barras)
        }
    }

    private func armar(_ lista: [Viaje], subtitulo: String, barras: [Barra]) -> Resumen {
        let envios = lista.reduce(0) { $0 + $1.envio }
        let propinas = lista.reduce(0) { $0 + $1.propina }
        let minutos = lista.reduce(0) { $0 + $1.minutos }
        let metros = lista.reduce(0) { $0 + $1.metros }
        let n = lista.count
        let horas = Int((Double(minutos) / 60).rounded())
        let sub = subtitulo + " · " + String(n) + (n == 1 ? " viaje" : " viajes") + " · " + String(horas) + Formato.nbsp + "h"
        return Resumen(total: envios + propinas, envios: envios, propinas: propinas, viajes: n, metros: metros, minutos: minutos,
                       subtitulo: sub, barras: barras)
    }

    // MARK: - Carga

    func cargar() async {
        do {
            panel = try await datos.panel()
            enLinea = true
        } catch {
            enLinea = false
        }
    }

    // MARK: - Turno

    func conectar() async {
        guard !ocupado else { return }
        ocupado = true
        defer { ocupado = false }
        do {
            try await datos.conectar()
            enLinea = true
            conectadoDesde = reloj()
            Haptico.conectado()
            withAnimation(.spring(response: 0.5, dampingFraction: 0.85)) { fase = .buscando }
            buscar()
        } catch let e as ErrorZum {
            enLinea = e != .sinConexion
            Haptico.error()
            avisar(e.texto, .error)
        } catch {
            Haptico.error()
        }
    }

    func desconectar() async {
        busqueda?.cancel()
        busqueda = nil
        do { try await datos.desconectar() } catch { enLinea = false }
        Haptico.firme()
        withAnimation(.spring(response: 0.5, dampingFraction: 0.9)) {
            fase = .desconectado
            conectadoDesde = nil
        }
    }

    /// Espera el próximo pedido. Si no hay señal, reintenta solo.
    func buscar(demora: Double = 0) {
        busqueda?.cancel()
        busqueda = Task { @MainActor [weak self] in
            if demora > 0 { try? await Task.sleep(for: .seconds(demora)) }
            while let s = self, !Task.isCancelled, s.fase == .buscando {
                do {
                    let p = try await s.datos.buscarPedido()
                    if Task.isCancelled || s.fase != .buscando { return }
                    s.enLinea = true
                    if let p {
                        s.progreso = 0
                        withAnimation(.spring(response: 0.55, dampingFraction: 0.82)) { s.fase = .ofrecido(p) }
                        Haptico.pedidoNuevo()
                    } else {
                        Haptico.aviso()
                        withAnimation(.easeInOut(duration: 0.35)) { s.fase = .tranquilo }
                    }
                    return
                } catch {
                    s.enLinea = false
                    try? await Task.sleep(for: .seconds(4))
                }
            }
        }
    }

    /// Desde el estado vacío: ir para la zona caliente y volver a buscar.
    func irAZonaCaliente() {
        Haptico.firme()
        withAnimation(.easeInOut(duration: 0.3)) { fase = .buscando }
        if let z = zonaCaliente { avisar("Vas para " + z.nombre + ". Te avisamos apenas entre algo.", .info) }
        buscar(demora: 0.6)
    }

    // MARK: - Viaje

    /// Acepta el pedido ofrecido. Si mientras tanto venció o se rechazó, no hace nada.
    func aceptar(_ p: Pedido) async {
        guard !ocupado, fase == .ofrecido(p) else { return }
        ocupado = true
        defer { ocupado = false }
        do {
            try await datos.aceptar(p.id)
            guard fase == .ofrecido(p) else { return }
            Haptico.fuerte()
            mensajes = p.cliente.nota.map { [Mensaje(id: "nota", mio: false, texto: $0, fecha: reloj().addingTimeInterval(-240))] } ?? []
            progreso = 0
            withAnimation(.spring(response: 0.55, dampingFraction: 0.86)) { fase = .alLocal(p) }
        } catch {
            fallo(error)
        }
    }

    /// Rechaza (o deja vencer) el pedido ofrecido. Sólo vale mientras está ofrecido y no se está aceptando.
    func rechazar(_ p: Pedido, vencido: Bool = false) async {
        guard !ocupado, fase == .ofrecido(p) else { return }
        if vencido { Haptico.aviso() } else { Haptico.firme() }
        avisar(vencido ? ErrorZum.pedidoVencido.texto : "Listo. Seguimos buscando cerca tuyo.", .info)
        withAnimation(.spring(response: 0.5, dampingFraction: 0.9)) { fase = .buscando }
        buscar(demora: 1.5)
        // El aviso al servidor va después: la pantalla ya cambió y no se puede aceptar en el medio.
        do { try await datos.rechazar(p.id) } catch { enLinea = false }
    }

    func llegueAlLocal(_ p: Pedido) async {
        await paso(desde: .alLocal(p), accion: { try await self.datos.llegueAlLocal(p.id) }, siguiente: .retirando(p))
    }

    func retirado(_ p: Pedido) async {
        await paso(desde: .retirando(p), accion: { try await self.datos.retirado(p.id) }, siguiente: .alCliente(p))
    }

    func llegueAlCliente(_ p: Pedido) async {
        await paso(desde: .alCliente(p), accion: { try await self.datos.llegueAlCliente(p.id) }, siguiente: .entregando(p))
    }

    /// Avanza un paso del viaje sólo desde la fase esperada (dos toques seguidos no saltan dos pasos).
    private func paso(desde: Fase, accion: () async throws -> Void, siguiente: Fase) async {
        guard !ocupado, fase == desde else { return }
        ocupado = true
        defer { ocupado = false }
        do {
            try await accion()
            guard fase == desde else { return }
            progreso = 0
            Haptico.fuerte()
            withAnimation(.spring(response: 0.5, dampingFraction: 0.88)) { fase = siguiente }
        } catch {
            fallo(error)
        }
    }

    /// Cierra la entrega. Devuelve el error para que la pantalla del código lo muestre.
    func entregar(_ p: Pedido, codigo: String) async -> ErrorZum? {
        guard !ocupado, fase == .entregando(p) else { return nil }
        guard codigo.count == 4, codigo.allSatisfy(\.isNumber) else { Haptico.error(); return .codigoIncorrecto(intentos: 0) }
        ocupado = true
        defer { ocupado = false }
        do {
            let v = try await datos.entregar(p.id, codigo: codigo)
            guard fase == .entregando(p) else { return nil }
            if !panel.viajes.contains(where: { $0.id == v.id }) { panel.viajes.insert(v, at: 0) }
            Haptico.entregado()
            withAnimation(.spring(response: 0.6, dampingFraction: 0.85)) { fase = .entregado(p, v) }
            return nil
        } catch let e as ErrorZum {
            if e == .sinConexion { enLinea = false; avisar(e.texto, .error) }
            Haptico.error()
            return e
        } catch {
            Haptico.error()
            return .sinConexion
        }
    }

    func seguirConectado() {
        guard case .entregado = fase else { return }
        Haptico.firme()
        withAnimation(.spring(response: 0.5, dampingFraction: 0.9)) { fase = .buscando }
        buscar(demora: 0.5)
    }

    // MARK: - Chat

    func enviar(_ texto: String) async {
        let t = texto.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty, let p = fase.pedido else { return }
        Haptico.tocar()
        withAnimation(.easeOut(duration: 0.2)) { mensajes.append(Mensaje(id: UUID().uuidString, mio: true, texto: t, fecha: reloj())) }
        escribiendo = true
        defer { escribiendo = false }
        do {
            if let r = try await datos.enviarMensaje(t, pedido: p.id) {
                Haptico.seleccion()
                withAnimation(.easeOut(duration: 0.2)) { mensajes.append(r) }
            }
        } catch {
            fallo(error)
        }
    }

    // MARK: - Perfil

    func guardarMoto(_ m: Moto) async -> Bool {
        ocupado = true
        defer { ocupado = false }
        do {
            try await datos.guardarMoto(m)
            panel.moto = m
            Haptico.exito()
            avisar("Listo, guardamos tu moto.")
            return true
        } catch {
            fallo(error)
            return false
        }
    }

    func leerNotificaciones() async {
        try? await datos.leerNotificaciones()
        for i in panel.notificaciones.indices { panel.notificaciones[i].leida = true }
    }

    func probarSinConexion(_ v: Bool) async {
        pruebaSinConexion = v
        if let d = datos as? DatosDeMuestra { await d.ponerSinConexion(v) }
        enLinea = !v
        if !v && fase == .buscando { buscar() }
    }

    func probarSinPedidos(_ v: Bool) async {
        pruebaSinPedidos = v
        if let d = datos as? DatosDeMuestra { await d.ponerSinPedidos(v) }
    }

    // MARK: - Navegación y avisos

    /// Abre una hoja o la llamada. Si ya hay una arriba, la cierra primero.
    func abrir(_ m: Modal) {
        Haptico.tocar()
        if hoja != nil || cubierta != nil {
            hoja = nil
            cubierta = nil
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(450))
                self.mostrar(m)
            }
        } else {
            mostrar(m)
        }
    }

    private func mostrar(_ m: Modal) {
        if m.cubre { cubierta = m } else { hoja = m }
    }

    func cerrar() {
        hoja = nil
        cubierta = nil
    }

    func avisar(_ texto: String, _ tipo: Aviso.Tipo = .ok) {
        avisoTarea?.cancel()
        withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) { aviso = Aviso(texto: texto, tipo: tipo) }
        avisoTarea = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(3.2))
            if Task.isCancelled { return }
            withAnimation(.easeInOut(duration: 0.3)) { self?.aviso = nil }
        }
    }

    private func fallo(_ error: Error) {
        let e = error as? ErrorZum ?? .sinConexion
        if e == .sinConexion { enLinea = false }
        Haptico.error()
        avisar(e.texto, .error)
    }
}

/// Hápticos: suaves para tocar, fuertes en lo importante (conectarse, pedido nuevo, aceptar, entregar).
enum Haptico {
    static func tocar() { UIImpactFeedbackGenerator(style: .soft).impactOccurred(intensity: 0.7) }
    static func firme() { UIImpactFeedbackGenerator(style: .medium).impactOccurred() }
    static func fuerte() { UIImpactFeedbackGenerator(style: .heavy).impactOccurred(intensity: 1) }
    static func exito() { UINotificationFeedbackGenerator().notificationOccurred(.success) }
    static func error() { UINotificationFeedbackGenerator().notificationOccurred(.error) }
    static func aviso() { UINotificationFeedbackGenerator().notificationOccurred(.warning) }
    static func seleccion() { UISelectionFeedbackGenerator().selectionChanged() }

    /// Al conectarse: un golpe seco y el «listo».
    static func conectado() {
        UIImpactFeedbackGenerator(style: .rigid).impactOccurred(intensity: 1)
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(140))
            exito()
        }
    }

    /// Pedido nuevo: tres golpes fuertes, como un timbre.
    static func pedidoNuevo() {
        Task { @MainActor in
            for _ in 0..<3 {
                UIImpactFeedbackGenerator(style: .heavy).impactOccurred(intensity: 1)
                try? await Task.sleep(for: .milliseconds(130))
            }
            try? await Task.sleep(for: .milliseconds(260))
            for _ in 0..<3 {
                UIImpactFeedbackGenerator(style: .heavy).impactOccurred(intensity: 1)
                try? await Task.sleep(for: .milliseconds(130))
            }
        }
    }

    /// Entregado: golpe fuerte y el «listo» largo.
    static func entregado() {
        UIImpactFeedbackGenerator(style: .heavy).impactOccurred(intensity: 1)
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(120))
            exito()
        }
    }
}
