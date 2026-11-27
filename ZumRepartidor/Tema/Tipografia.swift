import SwiftUI
import UIKit

/// Nunito para títulos, montos y botones grandes (700 a 1000); Nunito Sans para leer (400 a 800).
/// Las dos salen de las variables de marca/fuentes, instanciadas en pesos fijos (ZumNunito-W900, …).
enum Peso: Int {
    case w400 = 400, w600 = 600, w700 = 700, w800 = 800, w900 = 900, w1000 = 1000

    var titulo: String { "ZumNunito-W" + String(max(rawValue, 700)) }
    var texto: String { "ZumNunitoSans-W" + String(min(rawValue, 800)) }
    var sistema: UIFont.Weight {
        switch self {
        case .w400: return .regular
        case .w600: return .semibold
        case .w700: return .bold
        case .w800: return .heavy
        case .w900, .w1000: return .black
        }
    }
}

extension Font {
    /// Nunito (títulos y montos), de tamaño fijo: no rompe la grilla del diseño.
    static func nunito(_ tamano: CGFloat, _ peso: Peso = .w900) -> Font {
        .custom(peso.titulo, fixedSize: tamano)
    }
    /// Nunito que acompaña el Dynamic Type (con tope en la raíz).
    static func nunitoRelativo(_ tamano: CGFloat, _ peso: Peso = .w900, _ estilo: Font.TextStyle = .headline) -> Font {
        .custom(peso.titulo, size: tamano, relativeTo: estilo)
    }
    /// Nunito Sans para leer; acompaña el Dynamic Type.
    static func sans(_ tamano: CGFloat, _ peso: Peso = .w400, _ estilo: Font.TextStyle = .body) -> Font {
        .custom(peso.texto, size: tamano, relativeTo: estilo)
    }
}

extension UIFont {
    static func nunitoUI(_ tamano: CGFloat, _ peso: Peso = .w900) -> UIFont {
        UIFont(name: peso.titulo, size: tamano) ?? .systemFont(ofSize: tamano, weight: peso.sistema)
    }
}

extension View {
    /// Rótulo en mayúsculas (.rotulo: 12, 800, tracking 0,08 em, gris).
    func rotulo(_ color: Color = .sec) -> some View {
        self.font(.sans(12, .w800, .caption)).tracking(0.96).textCase(.uppercase).foregroundStyle(color)
    }
    /// Texto corrido (.p: 15, gris).
    func parrafo(_ tamano: CGFloat = 15, color: Color = .sec) -> some View {
        self.font(.sans(tamano)).foregroundStyle(color).lineSpacing(tamano * 0.08).fixedSize(horizontal: false, vertical: true)
    }
}

/// Título en Nunito 900 con renglones balanceados (sin viudas): si ocupa dos renglones o más,
/// busca el ancho más angosto que mantiene la misma cantidad. Tracking −0,02 em.
struct Titulo: View {
    let texto: String
    var tamano: CGFloat = 28
    var color: Color = .texto
    var centrado = false

    init(_ texto: String, tamano: CGFloat = 28, color: Color = .texto, centrado: Bool = false) {
        self.texto = texto; self.tamano = tamano; self.color = color; self.centrado = centrado
    }

    var body: some View {
        EtiquetaTitulo(texto: texto, fuente: .nunitoUI(tamano, .w900), color: UIColor(color),
                       interlineado: 1.05, tracking: -0.02 * tamano, centrado: centrado)
            .frame(maxWidth: .infinity, alignment: centrado ? .center : .leading)
            .accessibilityElement()
            .accessibilityLabel(texto.replacingOccurrences(of: "\u{00A0}", with: " "))
            .accessibilityAddTraits(.isHeader)
    }
}

/// UILabel con interlineado fijo y renglones balanceados.
struct EtiquetaTitulo: UIViewRepresentable {
    let texto: String
    let fuente: UIFont
    let color: UIColor
    var interlineado: CGFloat = 1.1
    var tracking: CGFloat = 0
    var centrado = false

    func makeUIView(context: Context) -> UILabel {
        let l = UILabel()
        l.numberOfLines = 0
        l.lineBreakMode = .byWordWrapping
        l.lineBreakStrategy = .pushOut
        l.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        l.setContentHuggingPriority(.defaultLow, for: .horizontal)
        l.isAccessibilityElement = false
        return l
    }

    func updateUIView(_ l: UILabel, context: Context) { l.attributedText = atribuido }

    var atribuido: NSAttributedString {
        let alto = fuente.pointSize * interlineado
        let p = NSMutableParagraphStyle()
        p.minimumLineHeight = alto
        p.maximumLineHeight = alto
        p.alignment = centrado ? .center : .natural
        p.lineBreakStrategy = .pushOut
        let natural = fuente.ascender - fuente.descender
        let desplazar = (alto - natural) / 2
        return NSAttributedString(string: texto, attributes: [
            .font: fuente, .foregroundColor: color, .paragraphStyle: p, .kern: tracking, .baselineOffset: desplazar / 2,
        ])
    }

    func sizeThatFits(_ propuesta: ProposedViewSize, uiView: UILabel, context: Context) -> CGSize? {
        let ancho = propuesta.width ?? 10_000
        let a = atribuido
        func medir(_ w: CGFloat) -> CGSize {
            a.boundingRect(with: CGSize(width: w, height: .greatestFiniteMagnitude), options: [.usesLineFragmentOrigin], context: nil).integral.size
        }
        let completo = medir(ancho)
        let alto = fuente.pointSize * interlineado
        let renglones = Int((completo.height / alto).rounded())
        guard renglones >= 2, propuesta.width != nil else {
            return CGSize(width: propuesta.width ?? completo.width, height: completo.height)
        }
        var bajo: CGFloat = ancho / CGFloat(renglones), alto2 = ancho
        for _ in 0..<12 {
            let medio = (bajo + alto2) / 2
            if Int((medir(medio).height / alto).rounded()) > renglones { bajo = medio } else { alto2 = medio }
        }
        let w = min(ancho, ceil(alto2) + 1)
        uiView.preferredMaxLayoutWidth = w
        return CGSize(width: w, height: medir(w).height)
    }
}
