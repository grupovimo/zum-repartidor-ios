import SwiftUI

/// El molde de las hojas: título, bajada y contenido, sobre el chocolate de la hoja.
struct HojaBase<Contenido: View>: View {
    let titulo: String
    var bajada: String?
    @ViewBuilder var contenido: Contenido

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Titulo(titulo, tamano: 24)
                if let bajada { Text(bajada).parrafo().padding(.top, 6) }
                contenido.padding(.top, 18)
            }
            .padding(.horizontal, 20)
            .padding(.top, 28)
            .padding(.bottom, 24)
        }
        .scrollBounceBehavior(.basedOnSize)
        .background(Color.sup.ignoresSafeArea())
    }
}

/// Una opción tocable de las hojas de ayuda.
struct FilaOpcion: View {
    let icono: Icono
    let titulo: String
    var detalle: String?
    var tinta: Color = .texto
    let accion: () -> Void

    var body: some View {
        Button(action: accion) {
            HStack(spacing: 12) {
                IconoCaja(icono: icono, fondo: .sup2, tinta: tinta)
                VStack(alignment: .leading, spacing: 1) {
                    Text(titulo).font(.sans(15.5, .w800)).foregroundStyle(Color.texto)
                    if let detalle { Text(detalle).font(.sans(13.5)).foregroundStyle(Color.sec).fixedSize(horizontal: false, vertical: true) }
                }
                Spacer(minLength: 0)
                IconoVista(.sig, tamano: 20).foregroundStyle(Color.sec)
            }
            .frame(minHeight: 60)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }
}

/// r06 › «No me lo sabe decir».
struct SinCodigoHoja: View {
    @Environment(Estado.self) private var estado
    @Environment(\.dismiss) private var cerrar

    var body: some View {
        let p = estado.fase.pedido
        let nombre = p?.cliente.nombre ?? "el cliente"
        HojaBase(titulo: "¿No te sabe decir el código?",
                 bajada: nombre + " lo ve en su app, en el pedido " + (p?.id ?? "") + ". Sin el código no se puede cerrar la entrega.") {
            VStack(spacing: 0) {
                FilaOpcion(icono: .charla, titulo: "Escribile", detalle: "Le llega al toque, sin ver tu número.") { estado.abrir(.chat) }
                Linea()
                FilaOpcion(icono: .tel, titulo: "Llamala", detalle: "La llamada sale por zum.") { estado.abrir(.llamada(aLocal: false)) }
                Linea()
                FilaOpcion(icono: .alerta, titulo: "No está en el domicilio", detalle: "Avisamos a soporte y te decimos qué hacer.", tinta: .tomateNoche) {
                    Haptico.aviso()
                    cerrar()
                    estado.avisar("Avisamos a soporte. Esperá 5 minutos en la puerta y te escribimos.", .info)
                }
            }
            .padding(.horizontal, 16).padding(.vertical, 2)
            .caja()
        }
    }
}

/// r04 › ayuda: problemas en el local.
struct AyudaRetiroHoja: View {
    @Environment(Estado.self) private var estado
    @Environment(\.dismiss) private var cerrar

    var body: some View {
        HojaBase(titulo: "¿Algún problema en el local?", bajada: "Le avisamos al local y al cliente por vos.") {
            VStack(spacing: 0) {
                opcion(.reloj, "Todavía no está listo", "Esperá tranquilo: el tiempo de espera también se paga.",
                       "Listo. Le avisamos al cliente que sale en unos minutos.")
                Linea()
                opcion(.bolsa, "Falta algo del pedido", "El local lo completa antes de que salgas.",
                       "Le avisamos al local. Revisen juntos la bolsa.")
                Linea()
                opcion(.alerta, "No encuentran el pedido", "Mostrales el número de nuevo: " + (estado.fase.pedido?.id ?? ""),
                       "Llamamos al local para destrabarlo.")
            }
            .padding(.horizontal, 16).padding(.vertical, 2)
            .caja()
            FilaOpcion(icono: .tel, titulo: "Llamar al local", detalle: estado.fase.pedido?.local.nombre) { estado.abrir(.llamada(aLocal: true)) }
                .padding(.horizontal, 16).padding(.vertical, 2)
                .caja()
                .padding(.top, 12)
        }
    }

    private func opcion(_ i: Icono, _ t: String, _ d: String, _ aviso: String) -> some View {
        FilaOpcion(icono: i, titulo: t, detalle: d) {
            Haptico.exito()
            cerrar()
            estado.avisar(aviso)
        }
    }
}

/// Confirmación para terminar el turno, con lo hecho desde que se conectó.
struct DesconectarHoja: View {
    @Environment(Estado.self) private var estado
    @Environment(\.dismiss) private var cerrar

    var body: some View {
        let desde = estado.conectadoDesde ?? estado.reloj()
        let viajes = estado.panel.viajes.filter { $0.fecha >= desde }
        let total = viajes.reduce(0) { $0 + $1.total }
        let minutos = max(0, Int(estado.reloj().timeIntervalSince(desde) / 60))
        HojaBase(titulo: "¿Terminás el turno?", bajada: "Al desconectarte se apaga el seguro y dejan de entrarte pedidos.") {
            VStack(spacing: 18) {
                HStack(spacing: 8) {
                    cifra(Formato.plata(total), "En este turno")
                    cifra(String(viajes.count), viajes.count == 1 ? "Viaje" : "Viajes")
                    cifra(Formato.duracion(minutos: minutos), "Conectado")
                }
                VStack(spacing: 10) {
                    BotonMostaza("Sí, desconectarme", cargando: estado.ocupado) {
                        cerrar()
                        Task { await estado.desconectar() }
                    }
                    BotonSecundario("Sigo un rato") { cerrar() }
                }
            }
        }
    }

    private func cifra(_ v: String, _ r: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(v).font(.nunito(18, .w900)).foregroundStyle(Color.texto).lineLimit(1).minimumScaleFactor(0.7)
            Text(r).font(.sans(12, .w700, .caption)).foregroundStyle(Color.sec)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 12).padding(.vertical, 10)
        .casilla()
        .accessibilityElement(children: .combine)
    }
}

/// Los avisos de la campana.
struct NotificacionesHoja: View {
    @Environment(Estado.self) private var estado

    var body: some View {
        HojaBase(titulo: "Avisos") {
            if estado.panel.notificaciones.isEmpty {
                VStack(spacing: 10) {
                    IconoCaja(icono: .campana)
                    Text("No tenés avisos").font(.nunito(18, .w900)).foregroundStyle(Color.texto)
                    Text("Acá te contamos de zonas con más pedidos, cobros y tus papeles.").parrafo().multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity).padding(.vertical, 40)
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(estado.panel.notificaciones.enumerated()), id: \.element.id) { i, n in
                        if i > 0 { Linea() }
                        fila(n)
                    }
                }
                .padding(.horizontal, 16).padding(.vertical, 2)
                .caja()
            }
        }
        .task {
            try? await Task.sleep(for: .seconds(1.2))
            await estado.leerNotificaciones()
        }
    }

    private func fila(_ n: Notificacion) -> some View {
        let (icono, tinta): (Icono, Color) = {
            switch n.tipo {
            case .zona: return (.fuego, .tomateNoche)
            case .cobro: return (.dinero, .verde)
            case .papel: return (.documento, .mostaza)
            case .aviso: return (.info, .texto)
            }
        }()
        return HStack(alignment: .top, spacing: 12) {
            IconoCaja(icono: icono, tinta: tinta)
            VStack(alignment: .leading, spacing: 2) {
                HStack {
                    Text(n.titulo).font(.sans(15.5, .w800)).foregroundStyle(Color.texto)
                    Spacer(minLength: 6)
                    Text(Fecha.encabezado(n.fecha, hoy: estado.reloj()) == "Hoy" ? Fecha.hora(n.fecha) : Fecha.encabezado(n.fecha, hoy: estado.reloj()))
                        .font(.sans(12, .w700, .caption)).foregroundStyle(Color.sec)
                }
                Text(n.detalle).font(.sans(13.5)).foregroundStyle(Color.sec).fixedSize(horizontal: false, vertical: true)
            }
            if !n.leida { Circle().fill(Color.tomateNoche).frame(width: 8, height: 8).padding(.top, 6) }
        }
        .padding(.vertical, 12)
        .accessibilityElement(children: .combine)
    }
}
