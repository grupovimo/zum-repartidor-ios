import SwiftUI

/// r03 (ir al local) y r05 (ir al cliente): la ruta dibujada que se va recorriendo, el cartel verde del giro
/// paso a paso y la hoja con el destino.
struct NavegacionPantalla: View {
    @Environment(Estado.self) private var estado
    let pedido: Pedido
    let alCliente: Bool
    @State private var ultimaIndicacion: Indicacion?

    private var tramo: Tramo { alCliente ? pedido.alCliente : pedido.alLocal }
    /// Lo que tarda la maqueta en recorrer el tramo (segundos).
    private var duracion: Double { alCliente ? 26 : 20 }

    var body: some View {
        let p = estado.progreso
        ZStack(alignment: .top) {
            MapaNoche(plano: tramo.plano, progreso: p).ignoresSafeArea()
            SobreElMapa { ubicar in
                ZStack(alignment: .topLeading) {
                    if let fin = tramo.plano.ruta.last {
                        if alCliente { PinCasa().position(ubicar(fin)) } else { PinLocal(local: pedido.local).position(ubicar(fin)) }
                    }
                    if alCliente { PinMoto().position(ubicar(tramo.plano.punto(en: p))) } else { PinYo().position(ubicar(tramo.plano.punto(en: p))) }
                }
            }
            .ignoresSafeArea()
            VStack(alignment: .leading, spacing: 0) {
                CartelDeGiro(tramo: tramo, progreso: p)
                if alCliente, p < 1, let sig = tramo.siguiente(en: p) {
                    CartelSiguiente(indicacion: sig).padding(.leading, 12)
                }
                if !estado.enLinea { BandaSinConexion().padding(.horizontal, 12).padding(.top, 10) }
                Spacer(minLength: 0)
                Group {
                    if alCliente { HojaCliente(pedido: pedido, progreso: p) } else { HojaLocal(pedido: pedido, progreso: p) }
                }
            }
        }
        .task(id: alCliente) { await recorrer() }
        .onChange(of: tramo.indicacion(en: p)) { _, nueva in
            guard let nueva, nueva != ultimaIndicacion else { return }
            ultimaIndicacion = nueva
            if nueva.giro == .llegada { Haptico.exito() } else { Haptico.firme() }
            UIAccessibility.post(notification: .announcement, argument: nueva.texto)
        }
    }

    /// Mueve la moto por la ruta (en la app real, el GPS).
    private func recorrer() async {
        ultimaIndicacion = tramo.indicacion(en: estado.progreso)
        while estado.progreso < 1 {
            try? await Task.sleep(for: .milliseconds(100))
            if Task.isCancelled { return }
            estado.progreso = min(1, estado.progreso + 0.1 / duracion)
        }
    }
}

/// .giro: el cartel verde con la flecha, los metros que faltan para doblar y la calle.
struct CartelDeGiro: View {
    let tramo: Tramo
    let progreso: Double

    var body: some View {
        let llego = progreso >= 1
        let i = tramo.indicacion(en: progreso)
        HStack(spacing: 14) {
            IconoVista(llego ? .pin : icono(i?.giro ?? .recto), tamano: 40, grosor: 2.2)
                .contentTransition(.opacity)
            VStack(alignment: .leading, spacing: 2) {
                Text(llego ? "Llegaste" : Formato.km(metros(i)))
                    .font(.nunito(26, .w900))
                    .contentTransition(.numericText(countsDown: true))
                Text(llego ? (i?.texto ?? "") : (i?.texto ?? ""))
                    .font(.sans(15, .w700)).foregroundStyle(Color.giroTexto)
                    .lineLimit(2).fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 16).padding(.vertical, 14)
        .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(Color.giro))
        .shadow(color: .black.opacity(0.4), radius: 15, y: 12)
        .padding(.horizontal, 12)
        .animation(.easeInOut(duration: 0.25), value: i?.texto)
        .accessibilityElement(children: .combine)
    }

    /// Los metros que faltan para la próxima maniobra.
    private func metros(_ i: Indicacion?) -> Int {
        guard let i else { return 0 }
        let fin = tramo.siguiente(en: progreso)?.desde ?? 1
        let f = (progreso - i.desde) / max(fin - i.desde, 0.01)
        let m = Double(i.metros) * (1 - min(max(f, 0), 1))
        return max(10, Int((m / 10).rounded()) * 10)
    }

    private func icono(_ g: Indicacion.Giro) -> Icono {
        switch g {
        case .derecha: return .girar
        case .izquierda: return .girarIzquierda
        case .recto: return .flecha
        case .llegada: return .pin
        }
    }
}

/// .sig: «Después, a la derecha en Alberti», pegado abajo del cartel.
struct CartelSiguiente: View {
    let indicacion: Indicacion
    var body: some View {
        HStack(spacing: 6) {
            IconoVista(indicacion.giro == .izquierda ? .girarIzquierda : indicacion.giro == .recto ? .flecha : .girar, tamano: 16, grosor: 2.2)
            Text("Después, " + indicacion.texto.prefix(1).lowercased() + indicacion.texto.dropFirst())
                .font(.sans(13.5, .w700))
        }
        .foregroundStyle(Color.giroTexto)
        .padding(.horizontal, 14).padding(.vertical, 8)
        .background(UnevenRoundedRectangle(bottomLeadingRadius: 14, bottomTrailingRadius: 14, style: .continuous).fill(Color.giroSiguiente))
        .transition(.opacity)
    }
}

/// .eta: «4 min / llegás».
struct Llegada: View {
    let minutos: Int
    let abajo: String
    var body: some View {
        VStack(alignment: .trailing, spacing: 2) {
            Text(minutos <= 0 ? "Ya" : String(minutos) + Formato.nbsp + "min").font(.nunito(24, .w900)).foregroundStyle(Color.texto)
                .contentTransition(.numericText(countsDown: true))
            Text(abajo).font(.sans(12, .w700, .caption)).foregroundStyle(Color.sec)
        }
        .accessibilityElement(children: .combine)
    }
}

/// r03: la hoja del local. Compacta: el local, cuánto falta y «Llegué al local»; abierta suma lo que dice el local.
struct HojaLocal: View {
    @Environment(Estado.self) private var estado
    let pedido: Pedido
    let progreso: Double
    @State private var abierta = true

    static func estadoDelLocal(listo: Int, faltan: Int) -> String {
        guard listo > 0 else { return "El local ya tiene tu pedido listo." }
        let cola: String = listo <= faltan ? "Llegás justo." : "Vas a esperar un poco."
        return "El local dice que está listo en " + String(listo) + Formato.nbsp + "min. " + cola
    }

    var body: some View {
        let faltan = Int((Double(pedido.alLocal.minutos) * (1 - progreso)).rounded(.up))
        let listo = max(0, pedido.listoEnMinutos - 1 - Int(progreso * Double(pedido.alLocal.minutos)))
        HojaArrastrable(abierta: $abierta) {
            cabecera(faltan: faltan)
        } resto: {
            aviso(listo: listo, faltan: faltan)
        } pie: {
            HStack(spacing: 10) {
                BotonRedondo(.tel, lado: 56, etiqueta: "Llamar al local") { estado.abrir(.llamada(aLocal: true)) }
                BotonMostaza("Llegué al local", cargando: estado.ocupado) { Task { await estado.llegueAlLocal(pedido) } }
            }
            .padding(.top, 14)
        }
    }

    private func cabecera(faltan: Int) -> some View {
        HStack(spacing: 12) {
            LogoLocal(local: pedido.local, lado: 44)
            VStack(alignment: .leading, spacing: 2) {
                Text(pedido.local.nombre).font(.nunito(19, .w900)).foregroundStyle(Color.texto)
                Text(pedido.local.direccion + " · pedido " + pedido.id).font(.sans(13.5, .w600)).foregroundStyle(Color.sec)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
            Llegada(minutos: faltan, abajo: progreso >= 1 ? "llegaste" : "llegás")
        }
    }

    private func aviso(listo: Int, faltan: Int) -> some View {
        HStack(spacing: 10) {
            IconoVista(.reloj, tamano: 20).foregroundStyle(Color.mostaza)
            Text(HojaLocal.estadoDelLocal(listo: listo, faltan: faltan))
                .font(.sans(14, .w700)).foregroundStyle(Color.texto).fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 14).padding(.vertical, 12)
        .casilla()
        .padding(.top, 14)
    }
}

/// r05: la hoja del cliente. Compacta: quién, cuándo y los botones; abierta suma la nota del cliente.
struct HojaCliente: View {
    @Environment(Estado.self) private var estado
    let pedido: Pedido
    let progreso: Double
    @State private var abierta = true

    var body: some View {
        let faltan = Int((Double(pedido.alCliente.minutos) * (1 - progreso)).rounded(.up))
        let hora = Fecha.hora(estado.reloj().addingTimeInterval(Double(max(faltan, 0)) * 60))
        HojaArrastrable(abierta: $abierta) {
            cabecera(faltan: faltan, hora: hora)
        } resto: {
            if let nota = pedido.cliente.nota { notaVista(nota) }
        } pie: {
            botones
        }
    }

    private func cabecera(faltan: Int, hora: String) -> some View {
        HStack(spacing: 12) {
            Avatar(nombre: pedido.cliente.nombre, lado: 44)
            VStack(alignment: .leading, spacing: 2) {
                Text(pedido.cliente.nombre).font(.nunito(19, .w900)).foregroundStyle(Color.texto)
                Text(pedido.cliente.direccionCompleta).font(.sans(13.5, .w600)).foregroundStyle(Color.sec)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
            Llegada(minutos: faltan, abajo: hora)
        }
    }

    private func notaVista(_ nota: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            IconoVista(.charla, tamano: 20).foregroundStyle(Color.mostaza)
            Text("«" + nota + "»").font(.sans(14.5, .w700)).foregroundStyle(Color.notaTexto).lineSpacing(1.5)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 14).padding(.vertical, 12)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color.mostaza.opacity(0.14)))
        .padding(.top, 14)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Nota de " + pedido.cliente.nombre + ": " + nota)
    }

    private var botones: some View {
        let nuevos = estado.mensajes.filter { !$0.mio && $0.id != "nota" }.count
        return HStack(spacing: 10) {
            BotonRedondo(.charla, lado: 56, etiqueta: "Escribirle a " + pedido.cliente.nombre, insignia: nuevos > 0) { estado.abrir(.chat) }
            BotonRedondo(.tel, lado: 56, etiqueta: "Llamar a " + pedido.cliente.nombre) { estado.abrir(.llamada(aLocal: false)) }
            BotonMostaza("Llegué", cargando: estado.ocupado) { Task { await estado.llegueAlCliente(pedido) } }
        }
        .padding(.top, 14)
    }
}
