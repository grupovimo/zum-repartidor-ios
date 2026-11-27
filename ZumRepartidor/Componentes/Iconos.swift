import SwiftUI

/// Los íconos de las pantallas (app.js, `const I`): trazo redondo de 1,9 en un viewBox de 24.
/// Se generan del diseño; los que se sumaron (girar a la izquierda, colgar, micrófono) van con la misma mano.
enum Icono: String, CaseIterable {
    case ajustes, atras, sig, x, mas, tilde, pin, casa, bolsa, recibo, usuario, corazon, estrella, reloj, moto, charla, tel, grupo, campana, ayuda, info, alerta, escudo, candado, camara, documento, editar, rayo, fuego, salir, wifi, sinwifi, mapa, navegar, flecha, girar, enviar, qr, volumen, calendario, grafico, tienda, dinero, sonido, casco, pulgar, repetir, abajo, arriba, tarjeta, billetera, caja, paquete, ubic, girarIzquierda, estrellaLlena, rayoLleno, microfono, teclado, colgar

    fileprivate enum Elemento {
        case trazo(String)
        case relleno(String)
        case circulo(CGFloat, CGFloat, CGFloat)
        case rect(CGFloat, CGFloat, CGFloat, CGFloat, CGFloat)
    }

    fileprivate var elementos: [Elemento] {
        switch self {
        case .ajustes: return [.circulo(12, 12, 3), .trazo("M19.4 15a1.7 1.7 0 00.3 1.8l.1.1a2 2 0 11-2.8 2.8l-.1-.1a1.7 1.7 0 00-1.8-.3 1.7 1.7 0 00-1 1.5V21a2 2 0 11-4 0v-.1a1.7 1.7 0 00-1.1-1.5 1.7 1.7 0 00-1.8.3l-.1.1a2 2 0 11-2.8-2.8l.1-.1a1.7 1.7 0 00.3-1.8 1.7 1.7 0 00-1.5-1H3a2 2 0 110-4h.1a1.7 1.7 0 001.5-1.1 1.7 1.7 0 00-.3-1.8l-.1-.1a2 2 0 112.8-2.8l.1.1a1.7 1.7 0 001.8.3H9a1.7 1.7 0 001-1.5V3a2 2 0 114 0v.1a1.7 1.7 0 001 1.5 1.7 1.7 0 001.8-.3l.1-.1a2 2 0 112.8 2.8l-.1.1a1.7 1.7 0 00-.3 1.8V9a1.7 1.7 0 001.5 1H21a2 2 0 110 4h-.1a1.7 1.7 0 00-1.5 1z")]
        case .atras: return [.trazo("M15 18l-6-6 6-6")]
        case .sig: return [.trazo("M9 18l6-6-6-6")]
        case .x: return [.trazo("M18 6L6 18M6 6l12 12")]
        case .mas: return [.trazo("M12 5v14M5 12h14")]
        case .tilde: return [.trazo("M5 12.5l4.5 4.5L19 7.5")]
        case .pin: return [.trazo("M12 21s-7-6.2-7-11.5a7 7 0 0114 0C19 14.8 12 21 12 21z"), .circulo(12, 9.5, 2.5)]
        case .casa: return [.trazo("M3 10.5L12 3l9 7.5V20a1 1 0 01-1 1h-5v-6h-6v6H4a1 1 0 01-1-1v-9.5z")]
        case .bolsa: return [.trazo("M5 8h14l-1 12.5a1 1 0 01-1 .5H7a1 1 0 01-1-.5L5 8z"), .trazo("M9 10V6.5a3 3 0 016 0V10")]
        case .recibo: return [.trazo("M6 3h12v18l-3-2-3 2-3-2-3 2V3z"), .trazo("M9 8h6M9 12h6M9 16h3")]
        case .usuario: return [.circulo(12, 8, 4), .trazo("M4 21a8 8 0 0116 0")]
        case .corazon: return [.trazo("M12 20s-7.5-4.6-9.2-9.3C1.7 7.5 3.8 4.5 7 4.5c2 0 3.4 1.1 5 3 1.6-1.9 3-3 5-3 3.2 0 5.3 3 4.2 6.2C19.5 15.4 12 20 12 20z")]
        case .estrella: return [.trazo("M12 3l2.7 5.6 6.1.9-4.4 4.3 1 6.1L12 17l-5.4 2.9 1-6.1L3.2 9.5l6.1-.9L12 3z")]
        case .reloj: return [.circulo(12, 12, 9), .trazo("M12 7v5l3 2")]
        case .moto: return [.circulo(5.5, 16.5, 3), .circulo(18.5, 16.5, 3), .trazo("M8.5 16.5h5l3-6h-4M14 6h3l1.5 4.5M5.5 16.5L8 11h5")]
        case .charla: return [.trazo("M21 12a8 8 0 01-11.6 7.1L4 20l1-4.6A8 8 0 1121 12z")]
        case .tel: return [.trazo("M5 4h4l2 5-2.5 1.5a11 11 0 005 5L15 13l5 2v4a2 2 0 01-2 2A16 16 0 013 6a2 2 0 012-2z")]
        case .grupo: return [.circulo(9, 8, 3.5), .trazo("M2.5 20a6.5 6.5 0 0113 0"), .circulo(17, 9, 2.8), .trazo("M16 14.2a5 5 0 016 4.8")]
        case .campana: return [.trazo("M6 8a6 6 0 0112 0c0 7 3 8 3 8H3s3-1 3-8"), .trazo("M10.3 20a1.9 1.9 0 003.4 0")]
        case .ayuda: return [.circulo(12, 12, 9), .trazo("M9.5 9a2.5 2.5 0 014.9.7c0 1.8-2.4 2.1-2.4 3.8M12 17v.01")]
        case .info: return [.circulo(12, 12, 9), .trazo("M12 11v5M12 7.5v.01")]
        case .alerta: return [.trazo("M12 3l10 18H2L12 3z"), .trazo("M12 10v4M12 17.5v.01")]
        case .escudo: return [.trazo("M12 3l8 3v6c0 4.5-3.4 8.3-8 9-4.6-.7-8-4.5-8-9V6l8-3z"), .trazo("M9 12l2 2 4-4")]
        case .candado: return [.rect(4, 11, 16, 10, 2.5), .trazo("M8 11V7a4 4 0 018 0v4")]
        case .camara: return [.trazo("M4 8h3l2-3h6l2 3h3a1 1 0 011 1v10a1 1 0 01-1 1H4a1 1 0 01-1-1V9a1 1 0 011-1z"), .circulo(12, 13, 3.5)]
        case .documento: return [.trazo("M14 3H6a2 2 0 00-2 2v14a2 2 0 002 2h12a2 2 0 002-2V9l-6-6z"), .trazo("M14 3v6h6M8 13h8M8 17h5")]
        case .editar: return [.trazo("M4 20h4L19 9l-4-4L4 16v4z"), .trazo("M13.5 6.5l4 4")]
        case .rayo: return [.trazo("M13 2L4 14h7l-1 8 9-12h-7l1-8z")]
        case .fuego: return [.trazo("M12 22c4 0 7-2.8 7-7 0-4.5-4-6.5-4-11-3 1.5-5 4.5-5 7.5-1-1-1.5-2.5-1.5-3.5C6 9.5 5 12 5 15c0 4.2 3 7 7 7z")]
        case .salir: return [.trazo("M15 4h4a1 1 0 011 1v14a1 1 0 01-1 1h-4M10 17l-5-5 5-5M5 12h11")]
        case .wifi: return [.trazo("M5 12.5a10 10 0 0114 0M8.5 16a5 5 0 017 0M12 19.5v.01")]
        case .sinwifi: return [.trazo("M3 3l18 18M8.5 16a5 5 0 017 0M5 12.5a10 10 0 015.2-2.8M14.5 9.9A10 10 0 0119 12.5M2 8.8a15 15 0 014.4-2.6M12 4.5a15 15 0 0110 4.3M12 19.5v.01")]
        case .mapa: return [.trazo("M9 4L3 6v14l6-2 6 2 6-2V4l-6 2-6-2z"), .trazo("M9 4v14M15 6v14")]
        case .navegar: return [.trazo("M3 11l18-8-8 18-2-8-8-2z")]
        case .flecha: return [.trazo("M5 12h14M13 6l6 6-6 6")]
        case .girar: return [.trazo("M7 20V11a3 3 0 013-3h9M15 4l4 4-4 4")]
        case .enviar: return [.trazo("M22 2L11 13M22 2l-7 20-4-9-9-4 20-7z")]
        case .qr: return [.rect(3, 3, 7, 7, 1.5), .rect(14, 3, 7, 7, 1.5), .rect(3, 14, 7, 7, 1.5), .trazo("M14 14h3v3h-3zM20 14v.01M14 20h.01M17 20h4v-3")]
        case .volumen: return [.trazo("M4 9h4l5-4v14l-5-4H4V9z"), .trazo("M16.5 8.5a5 5 0 010 7M19 6a8.5 8.5 0 010 12")]
        case .calendario: return [.rect(3, 5, 18, 16, 2.5), .trazo("M8 3v4M16 3v4M3 10h18")]
        case .grafico: return [.trazo("M4 20V10M10 20V4M16 20v-7M22 20H2")]
        case .tienda: return [.trazo("M3 9l1.5-5h15L21 9M3 9v11h18V9M3 9h18M9 20v-6h6v6")]
        case .dinero: return [.circulo(12, 12, 9), .trazo("M15 8.5c-.7-.9-1.8-1.5-3-1.5-1.7 0-3 1-3 2.4 0 3.2 6 1.8 6 5 0 1.4-1.3 2.6-3 2.6-1.3 0-2.5-.6-3.2-1.6M12 5v2M12 17v2")]
        case .sonido: return [.trazo("M4 9h4l5-4v14l-5-4H4V9z"), .trazo("M17 9l4 6M21 9l-4 6")]
        case .casco: return [.trazo("M3 15a9 9 0 0118 0v2H3v-2z"), .trazo("M12 6v5M3 17h18v2H3z"), .trazo("M15 11h6")]
        case .pulgar: return [.trazo("M7 11v9H4v-9h3zM7 11l4-8a2.5 2.5 0 012.5 2.5V9h5.5a2 2 0 012 2.3l-1.2 7A2 2 0 0117.8 20H7")]
        case .repetir: return [.trazo("M4 12a8 8 0 0114-5.3L20 9M20 4v5h-5M20 12a8 8 0 01-14 5.3L4 15M4 20v-5h5")]
        case .abajo: return [.trazo("M6 9l6 6 6-6")]
        case .arriba: return [.trazo("M6 15l6-6 6 6")]
        case .tarjeta: return [.rect(2, 5, 20, 14, 2.5), .trazo("M2 10h20M6 15h4")]
        case .billetera: return [.trazo("M19 7V5.5A1.5 1.5 0 0017.5 4H5a2 2 0 00-2 2v12a2 2 0 002 2h14a2 2 0 002-2v-9a2 2 0 00-2-2H5"), .circulo(16.5, 13.5, 1.3)]
        case .caja: return [.trazo("M3 8l9-5 9 5v8l-9 5-9-5V8z"), .trazo("M3 8l9 5 9-5M12 13v8")]
        case .paquete: return [.trazo("M3 8l9-5 9 5v8l-9 5-9-5V8z"), .trazo("M3 8l9 5 9-5M12 13v8M7.5 5.5l9 5")]
        case .ubic: return [.circulo(12, 12, 3), .trazo("M12 2v3M12 19v3M2 12h3M19 12h3"), .circulo(12, 12, 7)]
        case .girarIzquierda: return [.trazo("M17 20V11a3 3 0 00-3-3H5M9 4L5 8l4 4")]
        case .estrellaLlena: return [.relleno("M12 3l2.7 5.6 6.1.9-4.4 4.3 1 6.1L12 17l-5.4 2.9 1-6.1L3.2 9.5l6.1-.9L12 3z")]
        case .rayoLleno: return [.relleno("M13 2L4 14h7l-1 8 9-12h-7l1-8z")]
        case .microfono: return [.rect(9, 3, 6, 11, 3), .trazo("M5.5 11a6.5 6.5 0 0013 0M12 17.5V21")]
        case .teclado: return [.circulo(6, 6, 1), .circulo(12, 6, 1), .circulo(18, 6, 1), .circulo(6, 12, 1), .circulo(12, 12, 1), .circulo(18, 12, 1), .circulo(6, 18, 1), .circulo(12, 18, 1), .circulo(18, 18, 1)]
        case .colgar: return [.relleno("M12 9c-3.6 0-7 1.1-9.3 3.2a1.4 1.4 0 00-.1 2l1.7 1.9c.5.5 1.2.6 1.8.3l2.4-1.2c.5-.3.8-.8.8-1.3v-1.8a12 12 0 015.4 0v1.8c0 .5.3 1 .8 1.3l2.4 1.2c.6.3 1.3.2 1.8-.3l1.7-1.9a1.4 1.4 0 00-.1-2C19 10.1 15.6 9 12 9z")]
        }
    }

    /// Partes trazadas y rellenas, en coordenadas del viewBox (24×24). Se calculan una sola vez.
    fileprivate var partes: (trazo: Path, relleno: Path) {
        Icono.cerrojo.lock(); defer { Icono.cerrojo.unlock() }
        if let p = Icono.cache[self] { return p }
        var t = Path(), r = Path()
        for e in elementos {
            switch e {
            case .trazo(let d): t.addPath(SVGPath.path(d))
            case .relleno(let d): r.addPath(SVGPath.path(d))
            case .circulo(let x, let y, let rr): t.addEllipse(in: CGRect(x: x - rr, y: y - rr, width: rr * 2, height: rr * 2))
            case .rect(let x, let y, let w, let h, let rx):
                t.addRoundedRect(in: CGRect(x: x, y: y, width: w, height: h), cornerSize: CGSize(width: rx, height: rx))
            }
        }
        Icono.cache[self] = (t, r)
        return (t, r)
    }
    nonisolated(unsafe) private static var cache: [Icono: (trazo: Path, relleno: Path)] = [:]
    private static let cerrojo = NSLock()
}

/// Dibuja un ícono (21 en los botones redondos, 25 en las pestañas), con el trazo de 1,9 del diseño.
struct IconoVista: View {
    let icono: Icono
    var tamano: CGFloat = 24
    var grosor: CGFloat = 1.9

    init(_ icono: Icono, tamano: CGFloat = 24, grosor: CGFloat = 1.9) {
        self.icono = icono; self.tamano = tamano; self.grosor = grosor
    }

    var body: some View {
        let partes = icono.partes
        let g = grosor
        Canvas { ctx, size in
            let s = size.width / 24
            let tr = CGAffineTransform(scaleX: s, y: s)
            ctx.stroke(partes.trazo.applying(tr), with: .foreground, style: StrokeStyle(lineWidth: g * s, lineCap: .round, lineJoin: .round))
            ctx.fill(partes.relleno.applying(tr), with: .foreground)
        }
        .frame(width: tamano, height: tamano)
        .accessibilityHidden(true)
    }
}

/// Lector mínimo de `d` de SVG (M L H V C S Q T A Z, absolutos y relativos, con repetición implícita).
enum SVGPath {
    static func path(_ d: String) -> Path {
        var p = Path()
        var s = Escaner(Array(d.utf8))
        var actual = CGPoint.zero, inicio = CGPoint.zero
        var ultimoControl: CGPoint? = nil
        var comando: UInt8 = 0
        while true {
            s.saltarSeparadores()
            guard let c = s.mirar() else { break }
            if Escaner.esLetra(c) { comando = c; s.i += 1 } else if comando == 0 { break }
            let rel = comando >= 97
            let base = rel ? actual : .zero
            switch comando | 0x20 { // en minúscula
            case UInt8(ascii: "m"):
                guard let x = s.numero(), let y = s.numero() else { return p }
                actual = CGPoint(x: base.x + x, y: base.y + y); inicio = actual
                p.move(to: actual)
                comando = rel ? UInt8(ascii: "l") : UInt8(ascii: "L") // pares siguientes: lineto
                ultimoControl = nil
            case UInt8(ascii: "l"):
                guard let x = s.numero(), let y = s.numero() else { return p }
                actual = CGPoint(x: base.x + x, y: base.y + y); p.addLine(to: actual); ultimoControl = nil
            case UInt8(ascii: "h"):
                guard let x = s.numero() else { return p }
                actual = CGPoint(x: (rel ? actual.x : 0) + x, y: actual.y); p.addLine(to: actual); ultimoControl = nil
            case UInt8(ascii: "v"):
                guard let y = s.numero() else { return p }
                actual = CGPoint(x: actual.x, y: (rel ? actual.y : 0) + y); p.addLine(to: actual); ultimoControl = nil
            case UInt8(ascii: "c"):
                guard let x1 = s.numero(), let y1 = s.numero(), let x2 = s.numero(), let y2 = s.numero(),
                      let x = s.numero(), let y = s.numero() else { return p }
                let c1 = CGPoint(x: base.x + x1, y: base.y + y1), c2 = CGPoint(x: base.x + x2, y: base.y + y2)
                actual = CGPoint(x: base.x + x, y: base.y + y)
                p.addCurve(to: actual, control1: c1, control2: c2); ultimoControl = c2
            case UInt8(ascii: "s"):
                guard let x2 = s.numero(), let y2 = s.numero(), let x = s.numero(), let y = s.numero() else { return p }
                let c1 = ultimoControl.map { CGPoint(x: 2 * actual.x - $0.x, y: 2 * actual.y - $0.y) } ?? actual
                let c2 = CGPoint(x: base.x + x2, y: base.y + y2)
                actual = CGPoint(x: base.x + x, y: base.y + y)
                p.addCurve(to: actual, control1: c1, control2: c2); ultimoControl = c2
            case UInt8(ascii: "q"):
                guard let x1 = s.numero(), let y1 = s.numero(), let x = s.numero(), let y = s.numero() else { return p }
                let c = CGPoint(x: base.x + x1, y: base.y + y1)
                actual = CGPoint(x: base.x + x, y: base.y + y)
                p.addQuadCurve(to: actual, control: c); ultimoControl = c
            case UInt8(ascii: "t"):
                guard let x = s.numero(), let y = s.numero() else { return p }
                let c = ultimoControl.map { CGPoint(x: 2 * actual.x - $0.x, y: 2 * actual.y - $0.y) } ?? actual
                actual = CGPoint(x: base.x + x, y: base.y + y)
                p.addQuadCurve(to: actual, control: c); ultimoControl = c
            case UInt8(ascii: "a"):
                guard let rx = s.numero(), let ry = s.numero(), let rot = s.numero(),
                      let grande = s.bandera(), let barrido = s.bandera(),
                      let x = s.numero(), let y = s.numero() else { return p }
                let fin = CGPoint(x: base.x + x, y: base.y + y)
                arco(&p, desde: actual, hasta: fin, rx: rx, ry: ry, rotacion: rot, grande: grande, barrido: barrido)
                actual = fin; ultimoControl = nil
            case UInt8(ascii: "z"):
                p.closeSubpath(); actual = inicio; ultimoControl = nil
                comando = 0
                continue
            default:
                return p
            }
        }
        return p
    }

    /// Arco elíptico de SVG pasado a curvas de Bézier (parametrización por centro, W3C F.6).
    private static func arco(_ p: inout Path, desde p0: CGPoint, hasta p1: CGPoint, rx rx0: CGFloat, ry ry0: CGFloat,
                             rotacion: CGFloat, grande: Bool, barrido: Bool) {
        var rx = abs(rx0), ry = abs(ry0)
        if rx == 0 || ry == 0 || p0 == p1 { p.addLine(to: p1); return }
        let phi = rotacion * .pi / 180, cp = cos(phi), sp = sin(phi)
        let dx = (p0.x - p1.x) / 2, dy = (p0.y - p1.y) / 2
        let x1 = cp * dx + sp * dy, y1 = -sp * dx + cp * dy
        let lambda = (x1 * x1) / (rx * rx) + (y1 * y1) / (ry * ry)
        if lambda > 1 { rx *= sqrt(lambda); ry *= sqrt(lambda) }
        let num = rx * rx * ry * ry - rx * rx * y1 * y1 - ry * ry * x1 * x1
        let den = rx * rx * y1 * y1 + ry * ry * x1 * x1
        var coef = sqrt(max(0, num / den))
        if grande == barrido { coef = -coef }
        let cxp = coef * rx * y1 / ry, cyp = -coef * ry * x1 / rx
        let cx = cp * cxp - sp * cyp + (p0.x + p1.x) / 2
        let cy = sp * cxp + cp * cyp + (p0.y + p1.y) / 2
        func angulo(_ ux: CGFloat, _ uy: CGFloat, _ vx: CGFloat, _ vy: CGFloat) -> CGFloat {
            let a = atan2(ux * vy - uy * vx, ux * vx + uy * vy)
            return a
        }
        let t1 = angulo(1, 0, (x1 - cxp) / rx, (y1 - cyp) / ry)
        var dt = angulo((x1 - cxp) / rx, (y1 - cyp) / ry, (-x1 - cxp) / rx, (-y1 - cyp) / ry)
        if !barrido && dt > 0 { dt -= 2 * .pi } else if barrido && dt < 0 { dt += 2 * .pi }
        let n = max(1, Int(ceil(abs(dt) / (.pi / 2))))
        let paso = dt / CGFloat(n)
        let k = 4.0 / 3.0 * tan(paso / 4)
        func punto(_ t: CGFloat) -> CGPoint {
            CGPoint(x: cx + rx * cos(t) * cp - ry * sin(t) * sp, y: cy + rx * cos(t) * sp + ry * sin(t) * cp)
        }
        func derivada(_ t: CGFloat) -> CGPoint {
            CGPoint(x: -rx * sin(t) * cp - ry * cos(t) * sp, y: -rx * sin(t) * sp + ry * cos(t) * cp)
        }
        var t = t1
        for _ in 0..<n {
            let a = punto(t), b = punto(t + paso), da = derivada(t), db = derivada(t + paso)
            p.addCurve(to: b, control1: CGPoint(x: a.x + k * da.x, y: a.y + k * da.y),
                       control2: CGPoint(x: b.x - k * db.x, y: b.y - k * db.y))
            t += paso
        }
    }

    private struct Escaner {
        let b: [UInt8]
        var i = 0
        init(_ b: [UInt8]) { self.b = b }
        func mirar() -> UInt8? { i < b.count ? b[i] : nil }
        static func esLetra(_ c: UInt8) -> Bool { (c >= 65 && c <= 90) || (c >= 97 && c <= 122) && c != 101 }
        mutating func saltarSeparadores() {
            while i < b.count, b[i] == 32 || b[i] == 44 || b[i] == 10 || b[i] == 9 || b[i] == 13 { i += 1 }
        }
        mutating func bandera() -> Bool? {
            saltarSeparadores()
            guard i < b.count else { return nil }
            let c = b[i]
            if c == 48 || c == 49 { i += 1; return c == 49 }
            return nil
        }
        mutating func numero() -> CGFloat? {
            saltarSeparadores()
            let ini = i
            if i < b.count, b[i] == 43 || b[i] == 45 { i += 1 }
            var punto = false, digitos = false
            while i < b.count {
                let c = b[i]
                if c >= 48 && c <= 57 { digitos = true; i += 1 }
                else if c == 46 && !punto { punto = true; i += 1 }
                else if (c == 101 || c == 69) && digitos {
                    i += 1
                    if i < b.count, b[i] == 43 || b[i] == 45 { i += 1 }
                } else { break }
            }
            guard digitos, let s = String(bytes: b[ini..<i], encoding: .ascii), let v = Double(s) else { i = ini; return nil }
            return CGFloat(v)
        }
    }
}
