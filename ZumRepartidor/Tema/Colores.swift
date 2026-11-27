import SwiftUI
import UIKit

extension UIColor {
    convenience init(hex: UInt32, alpha: CGFloat = 1) {
        self.init(red: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
                  blue: CGFloat(hex & 0xFF) / 255, alpha: alpha)
    }
}

/// Tokens del modo noche del repartidor (pantallas/app.css, `--n-*`) y de la marca (marca/tokens.css).
/// La app del repartidor vive de noche: fondo chocolate, mapas oscuros y botones mostaza. No tiene modo claro.
extension Color {
    init(hex: UInt32, alpha: Double = 1) { self.init(UIColor(hex: hex, alpha: alpha)) }

    // Superficies (noche)
    /// --n-fondo: el fondo de las pantallas.
    static let fondo = Color(hex: 0x24130A)
    /// --n-sup: hojas, cajas y la barra de pestañas.
    static let sup = Color(hex: 0x321C10)
    /// --n-sup2: casillas, íconos y botones redondos.
    static let sup2 = Color(hex: 0x3E2416)
    /// --n-linea: bordes y separadores.
    static let linea = Color(hex: 0x4A2E1E)

    // Texto (noche)
    static let texto = Color(hex: 0xFFF3E3)
    static let sec = Color(hex: 0xC9AE97)
    static let apagado = Color(hex: 0x8C7462)

    // Marca
    static let crema = Color(hex: 0xFFF3E3)
    static let papel = Color(hex: 0xFFFBF5)
    static let tomate = Color(hex: 0xE8341C)
    /// --n-tomate: el tomate que se lee sobre chocolate (pestaña activa, errores, la ruta).
    static let tomateNoche = Color(hex: 0xFF6A4D)
    static let chocolate = Color(hex: 0x3A1F12)
    static let mostaza = Color(hex: 0xF2B705)
    static let mostazaSuave = Color(hex: 0xFCEBB4)
    static let mostazaTinta = Color(hex: 0x6B4F00)
    static let verde = Color(hex: 0x7FD7A3)

    // Navegación (el cartel verde del giro)
    static let giro = Color(hex: 0x1E7A5A)
    static let giroSiguiente = Color(hex: 0x155A43)
    static let giroTexto = Color(hex: 0xDFF3EA)

    // La nota del cliente
    static let notaTexto = Color(hex: 0xFBE3A0)

    // Mapa de noche (app.js, mapa())
    static let mapaTierra = Color(hex: 0x2E1A0F)
    static let mapaCalle = Color(hex: 0x43291A)
    static let mapaAvenida = Color(hex: 0x5A3825)
    static let mapaMar = Color(hex: 0x1D2A2C)
    static let mapaPlaza = Color(hex: 0x2C3320)
    static let mapaTexto = Color(hex: 0xB59A84)

    /// La ubicación propia (el punto azul).
    static let yo = Color(hex: 0x2F7BF2)
}
