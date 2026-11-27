import SwiftUI

/// r08: el repartidor, para quién reparte, sus papeles y su moto.
struct PerfilPantalla: View {
    @Environment(Estado.self) private var estado
    @State private var red = false

    var body: some View {
        let r = estado.repartidor
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 14) {
                    Avatar(nombre: r.nombre, foto: r.foto, lado: 64, fondo: Color(hex: 0xFCDCD3), tinta: Color(hex: 0xA82512))
                    VStack(alignment: .leading, spacing: 3) {
                        Text(r.nombre).font(.nunito(22, .w900)).foregroundStyle(Color.texto)
                        HStack(spacing: 6) {
                            IconoVista(.estrellaLlena, tamano: 14).foregroundStyle(Color.mostaza)
                            Text(resumen(r))
                                .font(.sans(13.5, .w700)).foregroundStyle(Color.sec)
                        }
                    }
                }
                .padding(.top, 18)
                .accessibilityElement(children: .combine)
                // Con letra grande, los chips van uno abajo del otro.
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 8) { chips }
                    VStack(alignment: .leading, spacing: 8) { chips }
                }
                .padding(.top, 14)
                Text("Tus papeles").rotulo().padding(.top, 22)
                papeles.padding(.top, 14)
                Text("Tu moto").rotulo().padding(.top, 22)
                moto.padding(.top, 14)
                Text("Más").rotulo().padding(.top, 22)
                mas.padding(.top, 14)
                Text("zum repartidor 1.0 · Mar del Plata").font(.sans(12, .w600, .caption)).foregroundStyle(Color.apagado)
                    .frame(maxWidth: .infinity).padding(.top, 22)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
        }
        .scrollBounceBehavior(.basedOnSize)
        .background(Color.fondo.ignoresSafeArea())
    }

    private func resumen(_ r: Repartidor) -> String {
        let puntaje: String = Formato.decimal(r.puntaje)
        let viajes: String = Formato.miles(r.viajesTotales)
        return puntaje + " · " + viajes + " viajes desde " + r.desde
    }

    @ViewBuilder private var chips: some View {
        if let c = estado.repartidor.cadeteDe { chip(.tienda, "Cadete de " + c, on: !red) { elegir(false) } }
        chip(.grupo, "Red zum", on: red) { elegir(true) }
    }

    private func elegir(_ aRed: Bool) {
        guard aRed != red else { return }
        Haptico.seleccion()
        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) { red = aRed }
        estado.avisar(aRed ? "Ahora te entran pedidos de toda la red zum." : "Ahora repartís sólo para " + (estado.repartidor.cadeteDe ?? "tu local") + ".", .info)
    }

    private func chip(_ icono: Icono, _ texto: String, on: Bool, accion: @escaping () -> Void) -> some View {
        Button(action: accion) {
            HStack(spacing: 6) {
                IconoVista(icono, tamano: 16)
                Text(texto).font(.sans(13.5, .w700)).lineLimit(1).fixedSize()
            }
            .foregroundStyle(on ? Color.fondo : Color.texto)
            .padding(.horizontal, 14).frame(height: 34)
            .background(Capsule().fill(on ? Color.texto : Color.sup))
            .overlay(Capsule().strokeBorder(on ? Color.clear : Color.linea, lineWidth: 1.5))
        }
        .buttonStyle(Apretable())
        .accessibilityAddTraits(on ? [.isButton, .isSelected] : .isButton)
    }

    private var papeles: some View {
        VStack(spacing: 0) {
            ForEach(Array(estado.panel.papeles.enumerated()), id: \.element.id) { i, p in
                if i > 0 { Linea() }
                Button { estado.abrir(.papel(p.id)) } label: {
                    HStack(spacing: 12) {
                        IconoCaja(icono: p.estado == .validado ? .tilde : p.estado == .enTramite ? .reloj : .alerta,
                                  fondo: colorEstado(p.estado).opacity(0.16), tinta: colorEstado(p.estado))
                        VStack(alignment: .leading, spacing: 1) {
                            Text(p.titulo).font(.sans(15.5, .w800)).foregroundStyle(Color.texto)
                            Text(p.detalle).font(.sans(13.5)).foregroundStyle(Color.sec)
                        }
                        Spacer(minLength: 0)
                        IconoVista(.sig, tamano: 20).foregroundStyle(Color.sec).opacity(p.estado == .validado ? 0 : 1)
                    }
                    .frame(minHeight: 56)
                    .padding(.vertical, 2)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityElement(children: .combine)
            }
        }
        .padding(.horizontal, 16).padding(.vertical, 2)
        .caja()
    }

    private var moto: some View {
        Button { estado.abrir(.moto) } label: {
            HStack(spacing: 12) {
                IconoCaja(icono: .moto)
                VStack(alignment: .leading, spacing: 1) {
                    Text(estado.panel.moto.titulo).font(.sans(15.5, .w800)).foregroundStyle(Color.texto)
                    Text("Patente " + estado.panel.moto.patente).font(.sans(13.5)).foregroundStyle(Color.sec)
                }
                Spacer(minLength: 0)
                IconoVista(.editar, tamano: 20).foregroundStyle(Color.sec)
            }
            .frame(minHeight: 56)
            .padding(.vertical, 2)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 16).padding(.vertical, 2)
        .caja()
        .accessibilityLabel("Tu moto: " + estado.panel.moto.titulo + ", patente " + estado.panel.moto.patente + ". Editar")
    }

    private var mas: some View {
        VStack(spacing: 0) {
            FilaOpcion(icono: .campana, titulo: "Avisos", detalle: estado.sinLeer > 0 ? String(estado.sinLeer) + " sin leer" : "Zonas, cobros y papeles") {
                estado.abrir(.notificaciones)
            }
            Linea()
            FilaOpcion(icono: .ajustes, titulo: "Probar estados", detalle: "Sin conexión, sin pedidos, empezar de nuevo") { estado.abrir(.probar) }
            Linea()
            FilaOpcion(icono: .ayuda, titulo: "Ayuda", detalle: "Soporte de zum, todos los días de 11 a 1") {
                estado.avisar("Te escribimos por WhatsApp en unos minutos.", .info)
            }
        }
        .padding(.horizontal, 16).padding(.vertical, 2)
        .caja()
    }

    private func colorEstado(_ e: Papel.Estado) -> Color {
        switch e {
        case .validado: return .verde
        case .enTramite: return .mostaza
        case .vencido: return .tomateNoche
        }
    }
}

/// Un papel: en qué estado está y qué pasó con él.
struct PapelHoja: View {
    @Environment(Estado.self) private var estado
    @Environment(\.dismiss) private var cerrar
    let id: String

    static func vence(_ v: Date) -> String {
        let anio: String = String(Fecha.calendario.component(.year, from: v))
        let dia: String = Fecha.diaMes(v)
        return "Vence el " + dia + " de " + anio + ". Te avisamos un mes antes."
    }

    var body: some View {
        if let p = estado.papel(id) {
            HojaBase(titulo: p.titulo, bajada: p.estado == .enTramite ? "Mientras tanto podés repartir con normalidad. Te avisamos apenas esté." : p.detalle) {
                VStack(alignment: .leading, spacing: 18) {
                    Etiqueta(texto: p.estado == .validado ? "Validado" : p.estado == .enTramite ? "En trámite" : "Vencido",
                             icono: p.estado == .validado ? .tilde : .reloj,
                             fondo: p.estado == .validado ? Color.verde.opacity(0.16) : Color.mostaza.opacity(0.16),
                             tinta: p.estado == .validado ? .verde : .mostaza, tamano: 13)
                    VStack(alignment: .leading, spacing: 0) {
                        ForEach(Array(p.historia.enumerated()), id: \.offset) { i, h in
                            HStack(alignment: .top, spacing: 12) {
                                VStack(spacing: 0) {
                                    Circle().fill(i == p.historia.count - 1 && p.estado == .enTramite ? Color.mostaza : Color.verde)
                                        .frame(width: 12, height: 12).padding(.top, 4)
                                    if i < p.historia.count - 1 {
                                        Rectangle().fill(Color.linea).frame(width: 2).frame(minHeight: 26)
                                    }
                                }
                                Text(h).font(.sans(15, .w600)).foregroundStyle(Color.texto).fixedSize(horizontal: false, vertical: true)
                                    .padding(.bottom, 14)
                            }
                        }
                    }
                    if let v = p.vence {
                        HStack(spacing: 10) {
                            IconoVista(.calendario, tamano: 20).foregroundStyle(Color.mostaza)
                            Text(PapelHoja.vence(v))
                                .font(.sans(14, .w700)).foregroundStyle(Color.sec).fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(14).casilla()
                    }
                    BotonMostaza("Entendido") { cerrar() }
                }
            }
        }
    }
}

/// Editar la moto (modelo, color y patente, con el formato argentino).
struct MotoHoja: View {
    @Environment(Estado.self) private var estado
    @Environment(\.dismiss) private var cerrar
    @State private var modelo = ""
    @State private var color = ""
    @State private var patente = ""

    private var patenteValida: Bool {
        let p = patente.uppercased().replacingOccurrences(of: " ", with: "")
        let nueva = p.range(of: "^[A-Z]{2}[0-9]{3}[A-Z]{2}$", options: .regularExpression) != nil
        let vieja = p.range(of: "^[0-9]{3}[A-Z]{3}$", options: .regularExpression) != nil
        return nueva || vieja
    }
    private var listo: Bool { !modelo.trimmingCharacters(in: .whitespaces).isEmpty && !color.trimmingCharacters(in: .whitespaces).isEmpty && patenteValida }

    var body: some View {
        HojaBase(titulo: "Tu moto", bajada: "La ven el local y el cliente para reconocerte cuando llegás.") {
            VStack(spacing: 14) {
                campo("Marca y modelo", $modelo, "Honda Wave 110")
                campo("Color", $color, "roja")
                VStack(alignment: .leading, spacing: 6) {
                    campo("Patente", $patente, "AB 123 CD")
                    if !patente.isEmpty && !patenteValida {
                        Text("Tiene que ser como AB 123 CD (o 123 ABC las más viejas).")
                            .font(.sans(13, .w700, .footnote)).foregroundStyle(Color.tomateNoche)
                    }
                }
                BotonMostaza("Guardar", cargando: estado.ocupado, activo: listo) {
                    Task {
                        let m = Moto(modelo: modelo.trimmingCharacters(in: .whitespaces), color: color.trimmingCharacters(in: .whitespaces).lowercased(),
                                     patente: formatear(patente))
                        if await estado.guardarMoto(m) { cerrar() }
                    }
                }
                .padding(.top, 6)
            }
        }
        .onAppear {
            modelo = estado.panel.moto.modelo
            color = estado.panel.moto.color
            patente = estado.panel.moto.patente
        }
    }

    private func formatear(_ p: String) -> String {
        let s = p.uppercased().replacingOccurrences(of: " ", with: "")
        if s.count == 7 { return String(s.prefix(2)) + " " + String(s.dropFirst(2).prefix(3)) + " " + String(s.suffix(2)) }
        if s.count == 6 { return String(s.prefix(3)) + " " + String(s.suffix(3)) }
        return s
    }

    private func campo(_ titulo: String, _ valor: Binding<String>, _ ejemplo: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(titulo).font(.sans(13, .w800, .footnote)).foregroundStyle(Color.sec)
            TextField("", text: valor, prompt: Text(ejemplo).foregroundStyle(Color.apagado))
                .font(.sans(16, .w700)).foregroundStyle(Color.texto)
                .textInputAutocapitalization(titulo == "Patente" ? .characters : .sentences)
                .autocorrectionDisabled()
                .padding(.horizontal, 14).frame(height: 52)
                .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.fondo))
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Color.linea, lineWidth: 1.5))
        }
    }
}

/// Para mostrar la maqueta: forzar sin conexión, sin pedidos o volver al principio del turno.
struct ProbarHoja: View {
    @Environment(Estado.self) private var estado
    @Environment(\.dismiss) private var cerrar

    var body: some View {
        HojaBase(titulo: "Probar estados", bajada: "Para ver cómo responde la app cuando algo no sale.") {
            VStack(spacing: 12) {
                VStack(spacing: 0) {
                    interruptor("Sin conexión", "Lo que va al servidor falla y se reintenta.", estado.pruebaSinConexion) { v in
                        Task { await estado.probarSinConexion(v) }
                    }
                    Linea()
                    interruptor("Sin pedidos cerca", "Al conectarte no entra nada.", estado.pruebaSinPedidos) { v in
                        Task { await estado.probarSinPedidos(v) }
                    }
                }
                .padding(.horizontal, 16).padding(.vertical, 2)
                .caja()
                BotonSecundario("Empezar el turno de nuevo", icono: .repetir) {
                    cerrar()
                    Task {
                        await estado.desconectar()
                        estado.pestana = .turno
                    }
                }
            }
        }
    }

    private func interruptor(_ t: String, _ d: String, _ v: Bool, _ cambiar: @escaping (Bool) -> Void) -> some View {
        Toggle(isOn: Binding(get: { v }, set: { Haptico.seleccion(); cambiar($0) })) {
            VStack(alignment: .leading, spacing: 1) {
                Text(t).font(.sans(15.5, .w800)).foregroundStyle(Color.texto)
                Text(d).font(.sans(13.5)).foregroundStyle(Color.sec)
            }
        }
        .tint(Color.verde)
        .frame(minHeight: 60)
    }
}
