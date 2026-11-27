import Foundation

/// Un punto del dibujo del mapa, en el lienzo del diseño (390 × 844).
struct Punto: Hashable, Sendable {
    var x: Double
    var y: Double
    init(_ x: Double, _ y: Double) { self.x = x; self.y = y }
}

/// Un nombre de calle escrito sobre el mapa.
struct Calle: Hashable, Sendable {
    let nombre: String
    let en: Punto
    let angulo: Double
}

/// Cómo se dibuja el mapa de una pantalla: dónde está la costa, qué calles se nombran y la ruta.
struct Plano: Hashable, Sendable {
    var costa: Double = 0.86
    var calles: [Calle] = []
    var ruta: [Punto] = []
}

/// Un local que vende por zum (logo tipográfico, como en app.js `LOC`).
struct Local: Identifiable, Hashable, Sendable {
    let id: String
    let nombre: String
    let iniciales: String
    let fondo: UInt32
    let tinta: UInt32
    let direccion: String
    let telefono: String
}

struct Producto: Identifiable, Hashable, Sendable {
    let id: String
    let cantidad: Int
    let nombre: String
    var detalle: String? = nil
}

/// Quien recibe el pedido. Sólo el nombre de pila: el teléfono va enmascarado por zum.
struct Cliente: Hashable, Sendable {
    let nombre: String
    let direccion: String
    let piso: String?
    let barrio: String
    let nota: String?
    /// Los 4 números que ve en su app y le dicta al repartidor.
    let codigo: String

    var direccionCompleta: String { piso.map { direccion + ", " + $0 } ?? direccion }
}

/// Una indicación de la navegación: «200 m · Doblá a la derecha en Alem».
struct Indicacion: Hashable, Sendable {
    enum Giro: String, Sendable { case derecha, izquierda, recto, llegada }
    let metros: Int
    let texto: String
    let giro: Giro
    /// Desde qué parte del recorrido (0…1) vale esta indicación.
    let desde: Double
}

/// Un tramo del viaje (al local o al cliente): ruta dibujada, calles e indicaciones paso a paso.
struct Tramo: Hashable, Sendable {
    let plano: Plano
    let indicaciones: [Indicacion]
    let metros: Int
    let minutos: Int

    func indicacion(en progreso: Double) -> Indicacion? {
        indicaciones.last { $0.desde <= progreso } ?? indicaciones.first
    }
    func siguiente(en progreso: Double) -> Indicacion? {
        indicaciones.first { $0.desde > progreso }
    }
}

/// Un pedido que zum le ofrece al repartidor.
struct Pedido: Identifiable, Hashable, Sendable {
    let id: String
    let local: Local
    let cliente: Cliente
    let productos: [Producto]
    /// Lo que paga zum por el envío.
    let envio: Centavos
    /// La propina, entera para el repartidor.
    let propina: Centavos
    let metrosAlLocal: Int
    let listoEnMinutos: Int
    let medioDePago: String
    let oferta: Plano
    let alLocal: Tramo
    let alCliente: Tramo
    /// Segundos para aceptar o rechazar.
    var segundosParaAceptar = 30

    var ganancia: Centavos { envio + propina }
    var metrosTotales: Int { alLocal.metros + alCliente.metros }
    var minutosTotales: Int { alLocal.minutos + alCliente.minutos + 3 }
    var unidades: Int { productos.reduce(0) { $0 + $1.cantidad } }
}

/// Un viaje ya entregado (el historial de ganancias).
struct Viaje: Identifiable, Hashable, Sendable {
    let id: String
    let fecha: Date
    let local: String
    let barrio: String
    let envio: Centavos
    let propina: Centavos
    let metros: Int
    let minutos: Int

    var total: Centavos { envio + propina }
}

/// Una zona caliente del mapa: donde hay más pedidos ahora.
struct Zona: Identifiable, Hashable, Sendable {
    enum Nivel: String, Sendable { case pico, muchos }
    let id: String
    let nombre: String
    let nivel: Nivel
    /// Centro y diámetro de la mancha, en el lienzo del diseño.
    let centro: Punto
    let diametro: Double
    let etiqueta: Punto
    let metros: Int

    var leyenda: String { nivel == .pico ? "pico" : "muchos pedidos" }
}

/// Un papel del repartidor (DNI, licencia, seguro, registro municipal).
struct Papel: Identifiable, Hashable, Sendable {
    enum Estado: String, Sendable { case validado, enTramite, vencido }
    enum Tipo: String, Sendable { case dni, licencia, seguro, registro }
    let id: String
    let tipo: Tipo
    let titulo: String
    let detalle: String
    var estado: Estado
    /// Lo que pasa con este papel, del más viejo al más nuevo.
    let historia: [String]
    let vence: Date?
}

struct Moto: Hashable, Sendable {
    var modelo: String
    var color: String
    var patente: String

    var titulo: String { modelo + " " + color }
}

struct Repartidor: Hashable, Sendable {
    let nombre: String
    let puntaje: Double
    let viajesTotales: Int
    let desde: String
    let foto: String?
    /// El local para el que hace de cadete (además de la red zum).
    let cadeteDe: String?
}

/// El turno de la red: de 20 a 24 con seguro desde que se conecta.
struct Turno: Hashable, Sendable {
    let desde: Int
    let hasta: Int
    var texto: String { "de " + String(desde) + " a " + String(hasta) }
}

struct Notificacion: Identifiable, Hashable, Sendable {
    enum Tipo: String, Sendable { case zona, cobro, papel, aviso }
    let id: String
    let tipo: Tipo
    let titulo: String
    let detalle: String
    let fecha: Date
    var leida: Bool
}

struct Mensaje: Identifiable, Hashable, Sendable {
    let id: String
    let mio: Bool
    let texto: String
    let fecha: Date
}

/// Todo lo que se dibuja.
struct Panel: Hashable, Sendable {
    var repartidor: Repartidor
    var turno: Turno
    var papeles: [Papel]
    var moto: Moto
    var viajes: [Viaje]
    var zonas: [Zona]
    var notificaciones: [Notificacion]
}

/// Lo que sale mal (y se le dice a la persona en palabras simples).
enum ErrorZum: Error, Equatable, Sendable {
    case sinConexion
    case codigoIncorrecto(intentos: Int)
    case pedidoVencido
    case papelesPendientes

    var texto: String {
        switch self {
        case .sinConexion: return "Sin conexión. Probá de nuevo en un ratito."
        case .codigoIncorrecto: return "Ese código no coincide. Pedíselo de nuevo."
        case .pedidoVencido: return "Se terminó el tiempo y se lo pasamos a otra persona."
        case .papelesPendientes: return "Te falta un papel para conectarte."
        }
    }
}
