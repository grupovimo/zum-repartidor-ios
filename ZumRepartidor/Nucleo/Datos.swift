import Foundation

/// Lo que la app del repartidor le pide al servidor de zum. Hoy lo cumple `DatosDeMuestra` (en memoria); para
/// conectar el backend alcanza con otra implementación (`DatosApi`) y pasarla al crear `Estado(datos:)`.
/// Regla: nada de `async let` (cierra la app en Release); las llamadas van una detrás de otra.
protocol Datos: AnyObject, Sendable {
    /// Repartidor, turno, papeles, moto, viajes, zonas calientes y avisos.
    func panel() async throws -> Panel

    /// Empieza el turno (prende el seguro). Falla si falta un papel obligatorio.
    func conectar() async throws
    func desconectar() async throws

    /// Espera el próximo pedido cerca. `nil`: no entró nada (está tranquilo).
    func buscarPedido() async throws -> Pedido?
    func aceptar(_ pedido: String) async throws
    func rechazar(_ pedido: String) async throws

    func llegueAlLocal(_ pedido: String) async throws
    func retirado(_ pedido: String) async throws
    func llegueAlCliente(_ pedido: String) async throws
    /// Cierra la entrega con el código de 4 números que dicta el cliente. Si no coincide: `.codigoIncorrecto`.
    func entregar(_ pedido: String, codigo: String) async throws -> Viaje

    /// Chat con el cliente (por zum, sin compartir teléfonos). Devuelve la respuesta, si llega.
    func enviarMensaje(_ texto: String, pedido: String) async throws -> Mensaje?

    func guardarMoto(_ moto: Moto) async throws
    func leerNotificaciones() async throws
}
