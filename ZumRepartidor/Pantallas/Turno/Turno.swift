import SwiftUI

/// La pestaña Turno: según la fase muestra el mapa para conectarse (r01), el pedido nuevo (r02), la navegación
/// (r03 y r05), el retiro (r04), el código (r06) o el cierre del viaje.
struct TurnoPantalla: View {
    @Environment(Estado.self) private var estado

    var body: some View {
        ZStack {
            switch estado.fase {
            case .desconectado, .buscando, .tranquilo:
                MapaDelTurno().transition(.opacity)
            case .ofrecido(let p):
                PedidoNuevo(pedido: p).id("ofrecido" + p.id).transition(.opacity)
            case .alLocal(let p):
                NavegacionPantalla(pedido: p, alCliente: false).id("local" + p.id).transition(.opacity)
            case .retirando(let p):
                RetirarPantalla(pedido: p).transition(.move(edge: .trailing))
            case .alCliente(let p):
                NavegacionPantalla(pedido: p, alCliente: true).id("cliente" + p.id).transition(.opacity)
            case .entregando(let p):
                EntregarPantalla(pedido: p).transition(.move(edge: .trailing))
            case .entregado(let p, let v):
                CierrePantalla(pedido: p, viaje: v).transition(.opacity.combined(with: .scale(scale: 1.04)))
            }
        }
        .animation(.spring(response: 0.5, dampingFraction: 0.9), value: estado.fase.clave)
    }
}

/// r01: el mapa con las zonas calientes, el saludo y la hoja del turno (desconectado, buscando o tranquilo).
struct MapaDelTurno: View {
    @Environment(Estado.self) private var estado

    var body: some View {
        ZStack(alignment: .top) {
            MapaNoche(plano: DatosDeMuestra.planoTurno)
                .ignoresSafeArea()
            CapaZonas(zonas: estado.panel.zonas) { z in
                Haptico.tocar()
                estado.avisar(z.nombre + ": " + z.leyenda + ", a " + Formato.km(z.metros) + ".", .info)
            }
            .ignoresSafeArea()
            if estado.fase == .buscando {
                Radar().allowsHitTesting(false).ignoresSafeArea()
            }
            VStack(spacing: 10) {
                Saludo()
                if !estado.enLinea { BandaSinConexion().padding(.horizontal, 16).transition(.move(edge: .top).combined(with: .opacity)) }
                Spacer(minLength: 0)
                HojaDelTurno()
            }
            .animation(.spring(response: 0.4, dampingFraction: 0.85), value: estado.enLinea)
        }
    }
}

/// Avatar, «Hola, Matías», el estado y la campana.
struct Saludo: View {
    @Environment(Estado.self) private var estado
    @State private var latir = false

    var body: some View {
        HStack(spacing: 12) {
            Avatar(nombre: estado.repartidor.nombre, foto: estado.repartidor.foto, lado: 46, fondo: Color(hex: 0xFCDCD3), tinta: Color(hex: 0xA82512))
                .overlay(Circle().stroke(Color.sup2, lineWidth: 3))
            VStack(alignment: .leading, spacing: 2) {
                Text("Hola, " + estado.repartidor.nombre).font(.nunito(18, .w900)).foregroundStyle(Color.texto)
                HStack(spacing: 6) {
                    Circle().fill(estado.fase.conectado ? Color.verde : Color.apagado).frame(width: 8, height: 8)
                        .overlay {
                            if estado.fase.conectado {
                                Circle().stroke(Color.verde, lineWidth: 2).scaleEffect(latir ? 2.4 : 1).opacity(latir ? 0 : 0.8)
                            }
                        }
                    TimelineView(.periodic(from: .now, by: 30)) { ctx in
                        Text(estadoTexto(ctx.date)).font(.sans(13, .w800, .caption)).foregroundStyle(Color.sec)
                    }
                }
            }
            Spacer(minLength: 0)
            BotonRedondo(.campana, lado: 42, etiqueta: "Avisos", insignia: estado.sinLeer > 0) { estado.abrir(.notificaciones) }
                .shadow(color: .black.opacity(0.35), radius: 10, y: 4)
        }
        .padding(.horizontal, 16)
        .padding(.top, 4)
        .onAppear { withAnimation(.easeOut(duration: 1.4).repeatForever(autoreverses: false)) { latir = true } }
    }

    private func estadoTexto(_ ahora: Date) -> String {
        guard estado.fase.conectado else { return "Desconectado" }
        let min = max(0, Int(ahora.timeIntervalSince(estado.conectadoDesde ?? ahora) / 60))
        return "Conectado · " + Formato.duracion(minutos: min)
    }
}

/// Ondas que salen desde el centro del mapa mientras busca pedidos.
struct Radar: View {
    @State private var abrir = false
    var body: some View {
        GeometryReader { geo in
            ZStack {
                ForEach(0..<3) { i in
                    Circle()
                        .stroke(Color.mostaza.opacity(0.5), lineWidth: 2)
                        .frame(width: 60, height: 60)
                        .scaleEffect(abrir ? 6 : 0.4)
                        .opacity(abrir ? 0 : 0.9)
                        .animation(.easeOut(duration: 2.7).repeatForever(autoreverses: false).delay(Double(i) * 0.9), value: abrir)
                }
                PinYo()
            }
            .position(x: geo.size.width * 0.5, y: geo.size.height * 0.42)
        }
        .onAppear { abrir = true }
    }
}

/// La hoja de abajo del turno.
struct HojaDelTurno: View {
    @Environment(Estado.self) private var estado

    var body: some View {
        Hoja(abajo: 20) {
            VStack(alignment: .leading, spacing: 0) {
                CifrasDeHoy()
                // Sin transición de salida: el contenido viejo no tiene que ocupar lugar mientras se va.
                switch estado.fase {
                case .buscando: Buscando()
                case .tranquilo: Tranquilo()
                default: Desconectado()
                }
            }
        }
    }
}

/// .hoy: lo ganado hoy, los viajes y el puntaje.
struct CifrasDeHoy: View {
    @Environment(Estado.self) private var estado
    var body: some View {
        HStack(spacing: 8) {
            cifra(Formato.plata(estado.gananciaDeHoy), "Hoy")
            cifra(String(estado.viajesDeHoy.count), "Viajes")
            cifra(Formato.decimal(estado.repartidor.puntaje), "Puntaje")
        }
    }

    private func cifra(_ valor: String, _ rotulo: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(valor).font(.nunito(19, .w900)).foregroundStyle(Color.texto).contentTransition(.numericText())
                .lineLimit(1).minimumScaleFactor(0.7)
            Text(rotulo).font(.sans(12, .w700, .caption)).foregroundStyle(Color.sec).lineLimit(1).minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 12).padding(.vertical, 10)
        .casilla()
        .accessibilityElement(children: .combine)
    }
}

/// r01: el turno de la red y «Deslizá para conectarte».
struct Desconectado: View {
    @Environment(Estado.self) private var estado
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 10) {
                IconoVista(.escudo, tamano: 20).foregroundStyle(Color.verde)
                Text("Turno de la red, " + estado.panel.turno.texto + ". Tu seguro arranca cuando te conectás.")
                    .font(.sans(13.5, .w700)).foregroundStyle(Color.sec).lineSpacing(1.5)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.top, 12)
            Deslizador(texto: "Deslizá para conectarte", activo: estado.enLinea, cargando: estado.ocupado) {
                Task { await estado.conectar() }
            }
            .padding(.top, 16)
        }
    }
}

/// Conectado, esperando un pedido.
struct Buscando: View {
    @Environment(Estado.self) private var estado
    @State private var puntos = 0

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 12) {
                ZStack {
                    Circle().fill(Color.mostaza.opacity(0.16)).frame(width: 42, height: 42)
                    IconoVista(.navegar, tamano: 20).foregroundStyle(Color.mostaza)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(estado.enLinea ? "Buscando pedidos cerca" + String(repeating: ".", count: puntos) : "Esperando señal…")
                        .font(.nunito(17, .w900)).foregroundStyle(Color.texto)
                    Text("Tu seguro está prendido hasta las " + String(estado.panel.turno.hasta) + ".")
                        .font(.sans(13.5, .w600)).foregroundStyle(Color.sec)
                }
                Spacer(minLength: 0)
            }
            .padding(.top, 14)
            .accessibilityElement(children: .combine)
            BotonSecundario("Desconectarme") { estado.abrir(.desconectar) }
                .padding(.top, 16)
        }
        .task {
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(450))
                puntos = (puntos + 1) % 4
            }
        }
    }
}

/// Conectado y no entra nada: el estado vacío con la zona caliente más cerca.
struct Tranquilo: View {
    @Environment(Estado.self) private var estado
    var body: some View {
        let z = estado.zonaCaliente
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top, spacing: 12) {
                IconoCaja(icono: .reloj, fondo: Color.mostaza.opacity(0.16), tinta: .mostaza)
                VStack(alignment: .leading, spacing: 3) {
                    Text("Está tranquilo por acá").font(.nunito(17, .w900)).foregroundStyle(Color.texto)
                    Text(z.map { "No entró nada cerca tuyo. En " + $0.nombre + " hay " + $0.leyenda + ", a " + Formato.km($0.metros) + "." }
                         ?? "No entró nada cerca tuyo. Te avisamos apenas haya un pedido.")
                        .font(.sans(13.5, .w600)).foregroundStyle(Color.sec).fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(.top, 14)
            VStack(spacing: 10) {
                if let z { BotonMostaza("Ir a " + z.nombre) { estado.irAZonaCaliente() } }
                BotonSecundario("Desconectarme") { estado.abrir(.desconectar) }
            }
            .padding(.top, 16)
        }
    }
}
