import Foundation

/// Datos de muestra en memoria (los de las pantallas r01…r08, en Mar del Plata). Simula la demora de la red,
/// el código que no coincide, la falta de pedidos y el modo sin conexión.
actor DatosDeMuestra: Datos {
    private var p: Panel
    private var siguiente = 0
    private var intentos: [String: Int] = [:]
    private var activo: Pedido?
    /// Lo prende «Probar estados» del perfil: todo lo que va al servidor falla.
    var sinConexion = false
    /// Lo prende «Probar estados»: no entra ningún pedido.
    var sinPedidos = false
    /// Demora simulada de la red (los tests la ponen en 0).
    let demora: Double

    init(demora: Double = 0.7, hoy: Date = .now) {
        p = Self.panel(hoy: hoy)
        self.demora = demora
    }

    func ponerSinConexion(_ v: Bool) { sinConexion = v }
    func ponerSinPedidos(_ v: Bool) { sinPedidos = v }

    // MARK: - Datos

    func panel() async throws -> Panel {
        try await red(0.4)
        return p
    }

    func conectar() async throws {
        try await red(0.6)
        if p.papeles.contains(where: { $0.estado == .vencido && $0.tipo != .registro }) { throw ErrorZum.papelesPendientes }
    }

    func desconectar() async throws {
        try await red(0.4)
    }

    func buscarPedido() async throws -> Pedido? {
        try await red(4)
        if sinPedidos { return nil }
        let lista = Self.pedidos
        let pedido = lista[siguiente % lista.count]
        siguiente += 1
        return pedido
    }

    func aceptar(_ pedido: String) async throws {
        try await red(0.5)
        activo = Self.pedidos.first { $0.id == pedido }
        intentos[pedido] = 0
    }

    func rechazar(_ pedido: String) async throws {
        try await red(0.3)
    }

    func llegueAlLocal(_ pedido: String) async throws { try await red(0.4) }
    func retirado(_ pedido: String) async throws { try await red(0.5) }
    func llegueAlCliente(_ pedido: String) async throws { try await red(0.4) }

    func entregar(_ pedido: String, codigo: String) async throws -> Viaje {
        try await red(0.8)
        guard let ped = activo ?? Self.pedidos.first(where: { $0.id == pedido }) else { throw ErrorZum.pedidoVencido }
        guard codigo == ped.cliente.codigo else {
            let n = (intentos[pedido] ?? 0) + 1
            intentos[pedido] = n
            throw ErrorZum.codigoIncorrecto(intentos: n)
        }
        let v = Viaje(id: "v-" + ped.id + "-" + String(p.viajes.count), fecha: .now, local: ped.local.nombre, barrio: ped.cliente.barrio,
                      envio: ped.envio, propina: ped.propina, metros: ped.metrosTotales, minutos: ped.minutosTotales)
        p.viajes.insert(v, at: 0)
        activo = nil
        return v
    }

    func enviarMensaje(_ texto: String, pedido: String) async throws -> Mensaje? {
        try await red(1.6)
        let t = texto.lowercased()
        let respuesta: String
        if t.contains("abajo") || t.contains("puerta") || t.contains("llegué") { respuesta = "¡Bajo ya!" }
        else if t.contains("timbre") { respuesta = "Sí, perdón, no anda. Ahí bajo." }
        else if t.contains("min") { respuesta = "Dale, gracias. Te espero." }
        else { respuesta = "Dale, gracias 🙌" }
        return Mensaje(id: UUID().uuidString, mio: false, texto: respuesta, fecha: .now)
    }

    func guardarMoto(_ moto: Moto) async throws {
        try await red(0.6)
        p.moto = moto
    }

    func leerNotificaciones() async throws {
        try await red(0.2)
        for i in p.notificaciones.indices { p.notificaciones[i].leida = true }
    }

    private func red(_ factor: Double) async throws {
        if demora > 0 { try? await Task.sleep(for: .seconds(demora * factor)) }
        if sinConexion { throw ErrorZum.sinConexion }
    }

    // MARK: - La historia del diseño

    static let varese = Local(id: "varese", nombre: "Horno Varese", iniciales: "HV", fondo: 0x2E5B3A, tinta: 0xFFF3E3,
                              direccion: "Güemes 2876", telefono: "223 495-1120")
    static let lobo = Local(id: "lobo", nombre: "Lobo Burger", iniciales: "LB", fondo: 0x111111, tinta: 0xF2B705,
                            direccion: "Olavarría 2620", telefono: "223 451-7788")
    static let perla = Local(id: "perla", nombre: "Empanadas La Perla", iniciales: "LP", fondo: 0xE7D2B4, tinta: 0x5A2E14,
                             direccion: "Catamarca 1150", telefono: "223 492-0345")

    /// Los pedidos que van entrando, en orden: el primero es el del diseño (r02…r06).
    static let pedidos: [Pedido] = [
        Pedido(
            id: "4821", local: varese,
            cliente: Cliente(nombre: "Ana", direccion: "Alberti 2450", piso: "3.º B", barrio: "Chauvín",
                             nota: "El timbre no anda, llamá. Bajo yo.", codigo: "4857"),
            productos: [Producto(id: "p1", cantidad: 1, nombre: "Muzza grande"),
                        Producto(id: "p2", cantidad: 1, nombre: "Fugazzeta rellena", detalle: "Con dos porciones de fainá")],
            envio: 240_000, propina: 100_000, metrosAlLocal: 1_100, listoEnMinutos: 6, medioDePago: "zas",
            oferta: Plano(costa: 0.86, ruta: [Punto(70, 150), Punto(130, 110), Punto(190, 160), Punto(250, 120), Punto(300, 170)]),
            alLocal: Tramo(
                plano: Plano(costa: 0.95, calles: [Calle(nombre: "Alem", en: Punto(150, 560), angulo: -36),
                                                   Calle(nombre: "Güemes", en: Punto(60, 330), angulo: -36)],
                             ruta: [Punto(195, 640), Punto(195, 560), Punto(150, 520), Punto(210, 470), Punto(170, 420), Punto(230, 360), Punto(200, 330)]),
                indicaciones: [
                    Indicacion(metros: 200, texto: "Doblá a la derecha en Alem", giro: .derecha, desde: 0),
                    Indicacion(metros: 300, texto: "A la izquierda en Rodríguez Peña", giro: .izquierda, desde: 0.3),
                    Indicacion(metros: 250, texto: "A la derecha en Güemes", giro: .derecha, desde: 0.58),
                    Indicacion(metros: 60, texto: "Horno Varese está a tu izquierda", giro: .llegada, desde: 0.88),
                ],
                metros: 1_100, minutos: 4),
            alCliente: Tramo(
                plano: Plano(costa: 0.9, calles: [Calle(nombre: "Alberti", en: Punto(200, 300), angulo: -36),
                                                  Calle(nombre: "Rawson", en: Punto(40, 380), angulo: 54)],
                             ruta: [Punto(150, 540), Punto(150, 480), Punto(220, 440), Punto(180, 390), Punto(250, 340), Punto(300, 310)]),
                indicaciones: [
                    Indicacion(metros: 350, texto: "Seguí derecho por Rawson", giro: .recto, desde: 0),
                    Indicacion(metros: 400, texto: "A la derecha en Alberti", giro: .derecha, desde: 0.4),
                    Indicacion(metros: 120, texto: "Alberti 2450 está a tu izquierda", giro: .llegada, desde: 0.85),
                ],
                metros: 2_300, minutos: 7)),
        Pedido(
            id: "4836", local: lobo,
            cliente: Cliente(nombre: "Mora", direccion: "Belgrano 3350", piso: "1.º A", barrio: "Plaza Mitre",
                             nota: "Dejalo en portería, por favor.", codigo: "2193"),
            productos: [Producto(id: "p1", cantidad: 2, nombre: "Doble cheddar", detalle: "Una sin pepinos"),
                        Producto(id: "p2", cantidad: 1, nombre: "Papas grandes"),
                        Producto(id: "p3", cantidad: 1, nombre: "Gaseosa 1,5 l")],
            envio: 280_000, propina: 60_000, metrosAlLocal: 800, listoEnMinutos: 9, medioDePago: "zas",
            oferta: Plano(costa: 0.86, ruta: [Punto(90, 130), Punto(150, 175), Punto(210, 130), Punto(260, 175), Punto(290, 140)]),
            alLocal: Tramo(
                plano: Plano(costa: 0.93, calles: [Calle(nombre: "Olavarría", en: Punto(60, 470), angulo: -36),
                                                   Calle(nombre: "Av. Colón", en: Punto(220, 560), angulo: 54)],
                             ruta: [Punto(190, 640), Punto(190, 570), Punto(250, 520), Punto(200, 470), Punto(240, 420), Punto(180, 360)]),
                indicaciones: [
                    Indicacion(metros: 150, texto: "Doblá a la derecha en Av. Colón", giro: .derecha, desde: 0),
                    Indicacion(metros: 400, texto: "A la izquierda en Olavarría", giro: .izquierda, desde: 0.4),
                    Indicacion(metros: 80, texto: "Lobo Burger está a tu derecha", giro: .llegada, desde: 0.85),
                ],
                metros: 800, minutos: 3),
            alCliente: Tramo(
                plano: Plano(costa: 0.88, calles: [Calle(nombre: "Belgrano", en: Punto(190, 320), angulo: -36),
                                                   Calle(nombre: "La Rioja", en: Punto(60, 420), angulo: 54)],
                             ruta: [Punto(140, 540), Punto(200, 500), Punto(160, 450), Punto(230, 400), Punto(200, 350), Punto(270, 300)]),
                indicaciones: [
                    Indicacion(metros: 300, texto: "Seguí por La Rioja", giro: .recto, desde: 0),
                    Indicacion(metros: 350, texto: "A la derecha en Belgrano", giro: .derecha, desde: 0.45),
                    Indicacion(metros: 90, texto: "Belgrano 3350 está a tu derecha", giro: .llegada, desde: 0.86),
                ],
                metros: 1_900, minutos: 6)),
        Pedido(
            id: "4840", local: perla,
            cliente: Cliente(nombre: "Bruno", direccion: "Funes 2210", piso: nil, barrio: "La Perla",
                             nota: nil, codigo: "7302"),
            productos: [Producto(id: "p1", cantidad: 1, nombre: "Docena de empanadas", detalle: "6 de carne y 6 de jamón y queso"),
                        Producto(id: "p2", cantidad: 1, nombre: "Fainá")],
            envio: 220_000, propina: 0, metrosAlLocal: 1_400, listoEnMinutos: 4, medioDePago: "zas",
            oferta: Plano(costa: 0.86, ruta: [Punto(80, 170), Punto(140, 125), Punto(200, 170), Punto(240, 125), Punto(310, 150)]),
            alLocal: Tramo(
                plano: Plano(costa: 0.95, calles: [Calle(nombre: "Catamarca", en: Punto(80, 520), angulo: -36),
                                                   Calle(nombre: "Brown", en: Punto(230, 420), angulo: 54)],
                             ruta: [Punto(200, 640), Punto(200, 570), Punto(140, 520), Punto(190, 460), Punto(150, 400), Punto(210, 340)]),
                indicaciones: [
                    Indicacion(metros: 250, texto: "Doblá a la izquierda en Catamarca", giro: .izquierda, desde: 0),
                    Indicacion(metros: 500, texto: "A la derecha en Brown", giro: .derecha, desde: 0.35),
                    Indicacion(metros: 70, texto: "Empanadas La Perla está a tu izquierda", giro: .llegada, desde: 0.86),
                ],
                metros: 1_400, minutos: 5),
            alCliente: Tramo(
                plano: Plano(costa: 0.82, calles: [Calle(nombre: "Funes", en: Punto(170, 300), angulo: -36),
                                                   Calle(nombre: "Av. Libertad", en: Punto(30, 450), angulo: 54)],
                             ruta: [Punto(160, 540), Punto(160, 490), Punto(220, 450), Punto(190, 400), Punto(260, 350), Punto(240, 300)]),
                indicaciones: [
                    Indicacion(metros: 450, texto: "Seguí por Av. Libertad", giro: .recto, desde: 0),
                    Indicacion(metros: 300, texto: "A la izquierda en Funes", giro: .izquierda, desde: 0.5),
                    Indicacion(metros: 100, texto: "Funes 2210 está a tu derecha", giro: .llegada, desde: 0.87),
                ],
                metros: 1_600, minutos: 6)),
    ]

    static let zonas: [Zona] = [
        Zona(id: "guemes", nombre: "Güemes", nivel: .muchos, centro: Punto(140, 320), diametro: 200, etiqueta: Punto(60, 300), metros: 1_200),
        Zona(id: "centro", nombre: "Centro", nivel: .pico, centro: Punto(245, 195), diametro: 150, etiqueta: Punto(190, 180), metros: 2_100),
    ]

    /// El plano del mapa del turno (r01).
    static let planoTurno = Plano(costa: 0.86, calles: [Calle(nombre: "Güemes", en: Punto(60, 290), angulo: -36),
                                                        Calle(nombre: "Av. Colón", en: Punto(30, 520), angulo: 54)])

    static func panel(hoy: Date = .now) -> Panel {
        let papeles = [
            Papel(id: "dni", tipo: .dni, titulo: "DNI", detalle: "Validado con RENAPER", estado: .validado,
                  historia: ["Sacaste las fotos del frente y del dorso", "Lo validamos con RENAPER"], vence: nil),
            Papel(id: "licencia", tipo: .licencia, titulo: "Licencia de conducir", detalle: "Vence en agosto de 2028", estado: .validado,
                  historia: ["Subiste la licencia (categoría A.2.1)", "La revisó el equipo de zum"],
                  vence: Fecha.calendario.date(from: DateComponents(year: 2028, month: 8, day: 14))),
            Papel(id: "seguro", tipo: .seguro, titulo: "Seguro de la moto", detalle: "Al día hasta el 31/12", estado: .validado,
                  historia: ["Subiste la póliza de responsabilidad civil", "La revisó el equipo de zum"],
                  vence: Fecha.calendario.date(from: DateComponents(year: 2026, month: 12, day: 31))),
            Papel(id: "registro", tipo: .registro, titulo: "Registro municipal", detalle: "En trámite, te avisamos", estado: .enTramite,
                  historia: ["Mandamos tu alta al registro de repartidores de General Pueyrredon",
                             "La Municipalidad lo está revisando (suele tardar 10 días hábiles)"], vence: nil),
        ]
        let notis = [
            Notificacion(id: "n1", tipo: .zona, titulo: "Pico en el Centro", detalle: "Hasta las 22 los envíos del Centro pagan $\u{00A0}400 más.",
                         fecha: hoy.addingTimeInterval(-12 * 60), leida: false),
            Notificacion(id: "n2", tipo: .aviso, titulo: "Lluvia desde las 23", detalle: "Si salís, llevá el piloto. Con lluvia, cada envío suma $\u{00A0}500.",
                         fecha: hoy.addingTimeInterval(-95 * 60), leida: false),
            Notificacion(id: "n3", tipo: .cobro, titulo: "Te pagamos la semana", detalle: "Entraron $\u{00A0}172.300 en tu zas, sin comisión.",
                         fecha: Fecha.hoy(9, 2, dias: 0, hoy: Fecha.lunes(de: hoy)), leida: true),
            Notificacion(id: "n4", tipo: .papel, titulo: "Registro municipal en trámite", detalle: "Mientras tanto podés repartir con normalidad.",
                         fecha: hoy.addingTimeInterval(-3 * 86_400), leida: true),
        ]
        return Panel(
            repartidor: Repartidor(nombre: "Matías", puntaje: 4.9, viajesTotales: 1_240, desde: "abril", foto: "repartidor", cadeteDe: "Horno Varese"),
            turno: Turno(desde: 20, hasta: 24),
            papeles: papeles,
            moto: Moto(modelo: "Honda Wave 110", color: "roja", patente: "AB 123 CD"),
            viajes: historial(hoy: hoy),
            zonas: zonas,
            notificaciones: notis)
    }

    /// Cinco semanas de viajes (sin contar hoy: el turno arranca en cero). Siempre los mismos: semilla fija.
    static func historial(hoy: Date = .now) -> [Viaje] {
        var semilla: UInt64 = 20_261_127
        func azar(_ n: Int) -> Int {
            semilla = semilla &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
            return Int((semilla >> 33) % UInt64(n))
        }
        let locales = ["Horno Varese", "Lobo Burger", "Empanadas La Perla", "Molo Pizza", "Kaiten Mar", "Pastas Doña Rosa",
                       "Bodegón Don Faro", "Helados Bahía", "La Medialuna del Puerto", "Almacén Los Troncos"]
        let barrios = ["Chauvín", "Güemes", "Centro", "La Perla", "Plaza Mitre", "Los Troncos", "San José", "Playa Grande", "Stella Maris"]
        let envios = [200_000, 220_000, 240_000, 260_000, 280_000, 300_000, 320_000]
        let propinas = [0, 0, 50_000, 60_000, 80_000, 100_000, 120_000, 150_000]
        // Viajes por día de la semana (domingo … sábado): los viernes y sábados son los fuertes.
        let porDia = [12, 7, 9, 6, 14, 20, 22]
        var lista: [Viaje] = []
        for d in 1...35 {
            guard let dia = Fecha.calendario.date(byAdding: .day, value: -d, to: hoy) else { continue }
            let w = Fecha.calendario.component(.weekday, from: dia)
            let semana = Fecha.calendario.component(.weekOfYear, from: dia)
            if w == 4 && semana % 2 == 0 { continue } // un miércoles por medio, franco
            let n = max(0, porDia[w - 1] + azar(5) - 2)
            for i in 0..<n {
                let almuerzo = i < n / 3
                let h = almuerzo ? 12 + azar(3) : 20 + azar(4)
                let fecha = Fecha.hoy(h, azar(60), hoy: dia)
                let metros = 1_400 + azar(30) * 100
                lista.append(Viaje(id: "h" + String(d) + "-" + String(i), fecha: fecha, local: locales[azar(locales.count)],
                                   barrio: barrios[azar(barrios.count)], envio: envios[azar(envios.count)],
                                   propina: propinas[azar(propinas.count)], metros: metros, minutos: 9 + metros / 300))
            }
        }
        return lista.sorted { $0.fecha > $1.fecha }
    }
}
