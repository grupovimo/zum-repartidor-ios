import SwiftUI

/// r02: pedido nuevo. Ganancia grande (envío + propina entera), de dónde a dónde y la cuenta regresiva.
struct PedidoNuevo: View {
    @Environment(Estado.self) private var estado
    let pedido: Pedido
    @State private var restante: Int
    @State private var entro = false

    init(pedido: Pedido) {
        self.pedido = pedido
        _restante = State(initialValue: pedido.segundosParaAceptar)
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            MapaNoche(plano: pedido.oferta).ignoresSafeArea()
            SobreElMapa { ubicar in
                ZStack(alignment: .topLeading) {
                    if let a = pedido.oferta.ruta.first { PinLocal(local: pedido.local).position(ubicar(a)) }
                    if let b = pedido.oferta.ruta.last { PinCasa().position(ubicar(b)) }
                }
            }
            .ignoresSafeArea()
            Color.black.opacity(0.25).ignoresSafeArea().allowsHitTesting(false)
            Hoja(abajo: 20) { contenido }
                .offset(y: entro ? 0 : 420)
        }
        .onAppear {
            withAnimation(.spring(response: 0.55, dampingFraction: 0.82)) { entro = true }
            UIAccessibility.post(notification: .announcement,
                                 argument: "Pedido nuevo. Ganás " + Formato.plata(pedido.ganancia) + ". Retirás en " + pedido.local.nombre)
        }
        .task { await cuentaRegresiva() }
    }

    private var contenido: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Etiqueta(texto: "Pedido nuevo", icono: .rayo, tamano: 13)
                Spacer()
                Anillo(restante: restante, total: pedido.segundosParaAceptar)
            }
            Ganancia(pedido: pedido).padding(.top, 10)
            Recorrido(pedido: pedido).padding(.top, 16)
            DatosDelViaje(pedido: pedido).padding(.top, 12)
            // .acc: 1fr 1.6fr
            GeometryReader { geo in
                let uno = (geo.size.width - 10) / 2.6
                HStack(spacing: 10) {
                    BotonSecundario("Rechazar") { Task { await estado.rechazar(pedido) } }
                        .frame(width: uno)
                    BotonMostaza("Aceptar", cargando: estado.ocupado) { Task { await estado.aceptar(pedido) } }
                }
            }
            .frame(height: 56)
            .padding(.top, 16)
            Text("Rechazar no te baja el puntaje.")
                .font(.sans(12.5, .w600, .footnote)).foregroundStyle(Color.sec)
                .frame(maxWidth: .infinity).padding(.top, 10)
        }
    }

    private func cuentaRegresiva() async {
        while restante > 0 {
            try? await Task.sleep(for: .seconds(1))
            if Task.isCancelled { return }
            guard estado.fase == .ofrecido(pedido) else { return }
            if estado.ocupado { continue } // aceptando: el tiempo se congela
            withAnimation(.linear(duration: 1)) { restante = max(0, restante - 1) }
            if restante <= 5 && restante > 0 { UIImpactFeedbackGenerator(style: .rigid).impactOccurred(intensity: 1) }
        }
        if !Task.isCancelled && estado.fase == .ofrecido(pedido) { await estado.rechazar(pedido, vencido: true) }
    }
}

/// El reloj de la cuenta regresiva (anillo mostaza sobre la línea).
struct Anillo: View {
    let restante: Int
    let total: Int
    var body: some View {
        let urgente = restante <= 5
        ZStack {
            Circle().stroke(Color.linea, lineWidth: 5)
            Circle()
                .trim(from: 0, to: CGFloat(restante) / CGFloat(max(total, 1)))
                .stroke(urgente ? Color.tomateNoche : Color.mostaza, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                .rotationEffect(.degrees(-90))
            Text(String(restante)).font(.nunito(19, .w900)).foregroundStyle(urgente ? Color.tomateNoche : Color.texto)
                .contentTransition(.numericText(countsDown: true))
        }
        .frame(width: 50, height: 50)
        .padding(3)
        .scaleEffect(urgente ? 1.08 : 1)
        .animation(.spring(response: 0.3, dampingFraction: 0.5), value: restante)
        .accessibilityElement()
        .accessibilityLabel("Quedan " + String(restante) + " segundos para aceptar")
    }
}

/// «Ganás $ 3.400 · $ 2.400 de envío + $ 1.000 de propina, entera tuya».
struct Ganancia: View {
    let pedido: Pedido
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Ganás").rotulo()
            Text(Formato.plata(pedido.ganancia))
                .font(.nunito(52, .w900)).tracking(-1)
                .foregroundStyle(Color.mostaza)
                .lineLimit(1).minimumScaleFactor(0.7)
                .padding(.top, 4)
            detalle
                .font(.sans(14, .w700)).foregroundStyle(Color.sec)
                .padding(.top, 6)
                .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
    }

    private var detalle: Text {
        let envio = Text(Formato.plata(pedido.envio)).foregroundStyle(Color.texto) + Text(" de envío")
        if pedido.propina == 0 { return envio + Text(" · sin propina") }
        return envio + Text(" + ") + Text(Formato.plata(pedido.propina)).foregroundStyle(Color.texto) + Text(" de propina, entera tuya")
    }
}

/// .ruta: retirás en… / entregás en… con la línea punteada.
struct Recorrido: View {
    let pedido: Pedido

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            parada(titulo: "Retirás en " + pedido.local.nombre,
                   detalle: pedido.local.direccion + " · a " + Formato.km(pedido.metrosAlLocal) + " · listo en " + String(pedido.listoEnMinutos) + Formato.nbsp + "min",
                   color: .texto)
            parada(titulo: "Entregás en " + pedido.cliente.barrio,
                   detalle: calleAproximada + " · " + Formato.km(pedido.alCliente.metros) + " más",
                   color: .tomateNoche)
        }
        .background(alignment: .topLeading) {
            LineaVertical()
                .stroke(Color.linea, style: StrokeStyle(lineWidth: 2.5, dash: [5, 4]))
                .frame(width: 3)
                .padding(.top, 34).padding(.bottom, 50)
                .offset(x: 8.5)
        }
    }

    /// Antes de aceptar, la dirección va redondeada: «Alberti al 2400».
    private var calleAproximada: String {
        let partes = pedido.cliente.direccion.split(separator: " ")
        guard let ultimo = partes.last, let n = Int(ultimo) else { return pedido.cliente.direccion }
        return partes.dropLast().joined(separator: " ") + " al " + String(n / 100 * 100)
    }

    private func parada(titulo: String, detalle: String, color: Color) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Circle().fill(color).frame(width: 20, height: 20)
                .overlay(Circle().stroke(Color.sup, lineWidth: 4).padding(-4))
                .padding(.top, 2)
            VStack(alignment: .leading, spacing: 2) {
                Text(titulo).font(.nunito(17, .w900)).foregroundStyle(Color.texto)
                Text(detalle).font(.sans(13.5, .w600)).foregroundStyle(Color.sec).fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.vertical, 8)
        .accessibilityElement(children: .combine)
    }
}

/// .datos: tiempo total, recorrido y cómo se pagó.
struct DatosDelViaje: View {
    let pedido: Pedido
    var body: some View {
        HStack(spacing: 8) {
            dato(String(pedido.minutosTotales) + Formato.nbsp + "min", "En total")
            dato(Formato.km(pedido.metrosTotales), "Recorrido")
            dato("Pagado", "Con " + pedido.medioDePago)
        }
    }

    private func dato(_ valor: String, _ rotulo: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(valor).font(.nunito(16, .w900)).foregroundStyle(Color.texto).lineLimit(1).minimumScaleFactor(0.8)
            Text(rotulo).font(.sans(12, .w700, .caption)).foregroundStyle(Color.sec).lineLimit(1).minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 11).padding(.vertical, 9)
        .casilla(radio: 14)
        .accessibilityElement(children: .combine)
    }
}

/// Una línea vertical al medio de su marco (para las líneas punteadas).
struct LineaVertical: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.midX, y: r.minY))
        p.addLine(to: CGPoint(x: r.midX, y: r.maxY))
        return p
    }
}
