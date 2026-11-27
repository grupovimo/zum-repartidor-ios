import SwiftUI

/// El mapa de Mar del Plata dibujado de noche (app.js, `mapa()`): cuadrícula girada −36°, avenidas cada cinco
/// calles, plazas, la diagonal, el mar al este con la costa en curva, nombres de calles y la ruta.
/// Todo se dibuja en el lienzo del diseño (390 de ancho) y se escala al ancho del teléfono.
struct MapaNoche: View {
    var plano: Plano
    /// Cuánto de la ruta ya se hizo (0…1): eso se ve punteado y el resto en tomate.
    var progreso: Double = 0
    var angulo: Double = -36
    var paso: Double = 54

    var body: some View {
        Canvas(rendersAsynchronously: false) { ctx, size in
            let s = size.width / 390
            ctx.scaleBy(x: s, y: s)
            let w = 390.0, h = size.height / s
            ctx.fill(Path(CGRect(x: 0, y: 0, width: w, height: h)), with: .color(.mapaTierra))
            dibujarCuadricula(&ctx, w: w, h: h)
            dibujarMar(&ctx, w: w, h: h)
            dibujarCalles(&ctx)
            dibujarRuta(&ctx)
        }
        .accessibilityHidden(true)
    }

    private func dibujarCuadricula(_ ctx: inout GraphicsContext, w: Double, h: Double) {
        var g = ctx
        g.translateBy(x: w / 2, y: h / 2)
        g.rotate(by: .degrees(angulo))
        g.translateBy(x: -w / 2, y: -h / 2)
        let r = max(w, h) * 1.6
        let x0 = w / 2 - r, y0 = h / 2 - r
        let n = Int((2 * r / paso).rounded(.up))
        var plazas = Path()
        for i in 0..<n {
            for j in 0..<n where (i * 7 + j * 13) % 23 == 0 {
                let rect = CGRect(x: x0 + Double(i) * paso + 5, y: y0 + Double(j) * paso + 5, width: paso - 10, height: paso - 10)
                plazas.addRoundedRect(in: rect, cornerSize: CGSize(width: 4, height: 4))
            }
        }
        g.fill(plazas, with: .color(.mapaPlaza))
        var calles = Path(), avenidas = Path()
        for k in 0..<n {
            let av = k % 5 == 2
            let a = av ? 9.0 : 5.0
            let pos = Double(k) * paso - a / 2
            let vertical = CGRect(x: x0 + pos, y: y0, width: a, height: 2 * r)
            let horizontal = CGRect(x: x0, y: y0 + pos, width: 2 * r, height: a)
            if av { avenidas.addRect(vertical); avenidas.addRect(horizontal) } else { calles.addRect(vertical); calles.addRect(horizontal) }
        }
        g.fill(calles, with: .color(.mapaCalle))
        g.fill(avenidas, with: .color(.mapaAvenida))
        // La diagonal (como Pedro Luro).
        var d = g
        d.translateBy(x: w / 2, y: h / 2)
        d.rotate(by: .degrees(28))
        d.translateBy(x: -w / 2, y: -h / 2)
        d.fill(Path(CGRect(x: x0, y: h / 2 + 40, width: 2 * r, height: 9)), with: .color(.mapaAvenida))
    }

    private func dibujarMar(_ ctx: inout GraphicsContext, w: Double, h: Double) {
        let cx = w * plano.costa
        var borde = Path()
        borde.move(to: CGPoint(x: cx + 40, y: -10))
        borde.addCurve(to: CGPoint(x: cx - 10, y: h * 0.6), control1: CGPoint(x: cx - 30, y: h * 0.22), control2: CGPoint(x: cx + 50, y: h * 0.42))
        // «S»: el primer control es el reflejo del último.
        borde.addCurve(to: CGPoint(x: cx - 30, y: h + 10), control1: CGPoint(x: cx - 70, y: h * 0.78), control2: CGPoint(x: cx + 30, y: h * 0.85))
        var mar = borde
        mar.addLine(to: CGPoint(x: w + 10, y: h + 10))
        mar.addLine(to: CGPoint(x: w + 10, y: -10))
        mar.closeSubpath()
        ctx.fill(mar, with: .color(.mapaMar))
        ctx.stroke(borde, with: .color(.mapaAvenida), lineWidth: 10)
    }

    private func dibujarCalles(_ ctx: inout GraphicsContext) {
        for c in plano.calles {
            var g = ctx
            g.translateBy(x: c.en.x, y: c.en.y)
            g.rotate(by: .degrees(c.angulo))
            let t = Text(c.nombre).font(.custom(Peso.w700.texto, fixedSize: 11)).tracking(0.22).foregroundStyle(Color.mapaTexto)
            g.draw(t, at: .zero, anchor: .bottomLeading)
        }
    }

    private func dibujarRuta(_ ctx: inout GraphicsContext) {
        guard plano.ruta.count > 1 else { return }
        let linea = MapaNoche.linea(plano.ruta)
        let p = min(max(progreso, 0), 1)
        let falta = p > 0 ? linea.trimmedPath(from: p, to: 1) : linea
        ctx.stroke(falta, with: .color(.black.opacity(0.5)), style: StrokeStyle(lineWidth: 11, lineCap: .round, lineJoin: .round))
        ctx.stroke(falta, with: .color(.tomateNoche), style: StrokeStyle(lineWidth: 6, lineCap: .round, lineJoin: .round))
        if p > 0.001 {
            let hecho = linea.trimmedPath(from: 0, to: p)
            ctx.stroke(hecho, with: .color(Color(hex: 0x7A5440)), style: StrokeStyle(lineWidth: 6, lineCap: .round, lineJoin: .round, dash: [1, 10]))
        }
    }

    static func linea(_ puntos: [Punto]) -> Path {
        var l = Path()
        guard let primero = puntos.first else { return l }
        l.move(to: CGPoint(x: primero.x, y: primero.y))
        for q in puntos.dropFirst() { l.addLine(to: CGPoint(x: q.x, y: q.y)) }
        return l
    }
}

extension Plano {
    /// El punto de la ruta a esa altura del recorrido (0…1), medido por largo.
    func punto(en progreso: Double) -> Punto {
        guard ruta.count > 1 else { return ruta.first ?? Punto(195, 400) }
        var tramos: [Double] = []
        for i in 1..<ruta.count {
            let a = ruta[i - 1], b = ruta[i]
            tramos.append(((b.x - a.x) * (b.x - a.x) + (b.y - a.y) * (b.y - a.y)).squareRoot())
        }
        let total = tramos.reduce(0, +)
        var resta = min(max(progreso, 0), 1) * total
        for (i, largo) in tramos.enumerated() {
            if resta <= largo || i == tramos.count - 1 {
                let f = largo > 0 ? min(resta / largo, 1) : 0
                let a = ruta[i], b = ruta[i + 1]
                return Punto(a.x + (b.x - a.x) * f, a.y + (b.y - a.y) * f)
            }
            resta -= largo
        }
        return ruta.last ?? Punto(0, 0)
    }
}

/// Ubica vistas sobre el mapa en coordenadas del diseño.
struct SobreElMapa<Contenido: View>: View {
    @ViewBuilder var contenido: (_ ubicar: Ubicador) -> Contenido

    var body: some View {
        GeometryReader { geo in
            contenido(Ubicador(escala: geo.size.width / 390))
        }
    }
}

/// Pasa un punto del lienzo del diseño (390 de ancho) a puntos de la pantalla.
struct Ubicador {
    let escala: CGFloat
    func callAsFunction(_ p: Punto) -> CGPoint { CGPoint(x: p.x * escala, y: p.y * escala) }
}

// MARK: - Pines

/// .pin.local: el logo del local en una baldosa crema. Se apoya sobre el punto.
struct PinLocal: View {
    let local: Local
    var body: some View {
        LogoLocal(local: local, lado: 34, aro: false)
            .frame(width: 44, height: 44)
            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.papel))
            .shadow(color: .black.opacity(0.4), radius: 12, y: 8)
            .offset(y: -22)
    }
}

/// .pin.casa de noche: gota crema con la casita chocolate, con la punta en el punto.
struct PinCasa: View {
    var body: some View {
        ZStack {
            UnevenRoundedRectangle(topLeadingRadius: 22, bottomLeadingRadius: 6, bottomTrailingRadius: 22, topTrailingRadius: 22, style: .continuous)
                .fill(Color.texto)
                .frame(width: 44, height: 44)
                .rotationEffect(.degrees(-45))
                .shadow(color: .black.opacity(0.4), radius: 12, y: 8)
            IconoVista(.casa, tamano: 22).foregroundStyle(Color.fondo)
        }
        .offset(y: -28)
        .accessibilityHidden(true)
    }
}

/// .pin.moto: el repartidor en camino, con el halo que late.
struct PinMoto: View {
    @State private var latir = false
    var body: some View {
        ZStack {
            Circle().fill(Color.tomate.opacity(0.12)).frame(width: 80, height: 80).scaleEffect(latir ? 1.15 : 0.85).opacity(latir ? 0.4 : 1)
            Circle().fill(Color.tomate.opacity(0.22)).frame(width: 64, height: 64)
            Circle().fill(Color.tomate).frame(width: 52, height: 52)
                .shadow(color: .black.opacity(0.4), radius: 10, y: 6)
            IconoVista(.moto, tamano: 28, grosor: 2).foregroundStyle(.white)
        }
        .onAppear { withAnimation(.easeInOut(duration: 1.2).repeatForever(autoreverses: true)) { latir = true } }
        .accessibilityHidden(true)
    }
}

/// .pin.yo: el punto azul.
struct PinYo: View {
    var body: some View {
        Circle().fill(Color.yo).frame(width: 22, height: 22)
            .overlay(Circle().stroke(Color.white, lineWidth: 4))
            .background(Circle().fill(Color.yo.opacity(0.16)).frame(width: 58, height: 58))
            .accessibilityHidden(true)
    }
}

/// Las zonas calientes: manchas tomate que respiran y su cartel.
struct CapaZonas: View {
    let zonas: [Zona]
    var alTocar: (Zona) -> Void = { _ in }
    @State private var respirar = false

    var body: some View {
        SobreElMapa { ubicar in
            ZStack(alignment: .topLeading) {
                ForEach(zonas) { z in mancha(z, ubicar) }
                ForEach(zonas) { z in cartel(z, ubicar) }
            }
        }
        .onAppear { withAnimation(.easeInOut(duration: 2.4).repeatForever(autoreverses: true)) { respirar = true } }
    }

    private func mancha(_ z: Zona, _ ubicar: Ubicador) -> some View {
        let c = ubicar(z.centro)
        let d = ubicar(Punto(z.diametro, 0)).x
        let degradado = RadialGradient(stops: [
            .init(color: Color.tomateNoche.opacity(0.55), location: 0),
            .init(color: Color.tomateNoche.opacity(0.18), location: 0.6),
            .init(color: Color.tomateNoche.opacity(0), location: 1),
        ], center: .center, startRadius: 0, endRadius: d / 2)
        return Circle().fill(degradado)
            .frame(width: d, height: d)
            .scaleEffect(respirar ? 1.06 : 0.94)
            .position(c)
            .allowsHitTesting(false)
    }

    private func cartel(_ z: Zona, _ ubicar: Ubicador) -> some View {
        let e = ubicar(z.etiqueta)
        return Button { alTocar(z) } label: {
            (Text(z.nombre + " · ").foregroundStyle(Color.texto) + Text(z.leyenda).foregroundStyle(Color.tomateNoche))
                .font(.sans(12.5, .w800, .caption))
                .lineLimit(1)
                .fixedSize()
                .padding(.horizontal, 9).padding(.vertical, 6)
                .background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(Color.sup))
                .shadow(color: .black.opacity(0.4), radius: 8, y: 6)
        }
        .buttonStyle(Apretable())
        .alignmentGuide(.leading) { _ in -e.x }
        .alignmentGuide(.top) { _ in -e.y }
        .accessibilityLabel(z.nombre + ", " + z.leyenda)
    }
}
