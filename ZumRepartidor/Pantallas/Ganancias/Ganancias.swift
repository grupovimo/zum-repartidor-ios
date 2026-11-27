import SwiftUI

/// r07: lo ganado en el día, la semana o el mes, con el gráfico, el desglose y cuándo se cobra.
struct GananciasPantalla: View {
    @Environment(Estado.self) private var estado
    @State private var periodo: Periodo = .semana
    @State private var elegida: String?

    var body: some View {
        let r = estado.resumen(periodo)
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Text("Ganancias").font(.nunito(28, .w900)).tracking(-0.7).foregroundStyle(Color.texto)
                    .accessibilityAddTraits(.isHeader)
                    .padding(.top, 14)
                Segmento(periodo: $periodo).padding(.top, 14)
                total(r).padding(.top, 16)
                Grafico(barras: r.barras, elegida: $elegida).padding(.top, 16)
                desglose(r).padding(.top, 16)
                cobro.padding(.top, 12)
                if periodo != .mes { viajes(r).padding(.top, 22) }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
        }
        .scrollBounceBehavior(.basedOnSize)
        .background(Color.fondo.ignoresSafeArea())
        .onChange(of: periodo) { _, _ in
            Haptico.seleccion()
            elegida = nil
        }
    }

    private func total(_ r: Resumen) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(Formato.plata(r.total))
                .font(.nunito(46, .w900)).tracking(-0.9).foregroundStyle(Color.mostaza)
                .contentTransition(.numericText(value: Double(r.total)))
                .animation(.easeOut(duration: 0.4), value: r.total)
            Text(r.subtitulo).font(.sans(14, .w700)).foregroundStyle(Color.sec)
        }
        .accessibilityElement(children: .combine)
    }

    private func desglose(_ r: Resumen) -> some View {
        VStack(spacing: 0) {
            fila(.moto, "Envíos", String(r.viajes) + (r.viajes == 1 ? " viaje, " : " viajes, ") + Formato.km(r.metros), Formato.plata(r.envios), .texto)
            Linea()
            fila(.corazon, "Propinas", "Enteras tuyas, sin descuentos", Formato.plata(r.propinas), .verde)
            Linea()
            fila(.escudo, "Seguro por turno", "Lo paga la red, no vos", Formato.plata(0), .texto)
        }
        .padding(.horizontal, 16).padding(.vertical, 2)
        .caja()
    }

    private func fila(_ icono: Icono, _ titulo: String, _ detalle: String, _ monto: String, _ color: Color) -> some View {
        HStack(spacing: 12) {
            IconoCaja(icono: icono)
            VStack(alignment: .leading, spacing: 1) {
                Text(titulo).font(.sans(15.5, .w800)).foregroundStyle(Color.texto)
                Text(detalle).font(.sans(13.5)).foregroundStyle(Color.sec).lineLimit(1).minimumScaleFactor(0.85)
            }
            Spacer(minLength: 6)
            Text(monto).font(.sans(15.5, .w800)).monospacedDigit().foregroundStyle(color)
        }
        .frame(minHeight: 52)
        .padding(.vertical, 2)
        .accessibilityElement(children: .combine)
    }

    private var cobro: some View {
        let lunes = Fecha.diaNumero(Fecha.proximoLunes(hoy: estado.reloj()))
        return HStack(spacing: 10) {
            FichaZas(lado: 34)
            Group {
                if periodo == .mes {
                    Text("Cobrás cada lunes en tu zas, sin comisión.")
                } else {
                    Text("Lo cobrás el ") + Text(lunes).foregroundStyle(Color.texto) + Text(" en tu zas, sin comisión.")
                }
            }
            .font(.sans(13.5, .w700)).foregroundStyle(Color.sec).fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 14).padding(.vertical, 12)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color.sup))
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private func viajes(_ r: Resumen) -> some View {
        let lista = periodo == .hoy ? estado.viajesDeHoy : Array(estado.panel.viajes.filter { $0.fecha >= Fecha.lunes(de: estado.reloj()) }.prefix(12))
        VStack(alignment: .leading, spacing: 12) {
            Text(periodo == .hoy ? "Viajes de hoy" : "Últimos viajes").rotulo()
            if lista.isEmpty {
                HStack(spacing: 12) {
                    IconoCaja(icono: .moto, tinta: .sec)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Todavía no hiciste viajes hoy").font(.sans(15.5, .w800)).foregroundStyle(Color.texto)
                        Text("Conectate en Turno y acá vas a ver cada uno.").font(.sans(13.5)).foregroundStyle(Color.sec)
                    }
                    Spacer(minLength: 0)
                }
                .padding(14)
                .caja()
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(lista.enumerated()), id: \.element.id) { i, v in
                        if i > 0 { Linea() }
                        FilaViaje(viaje: v, conDia: periodo != .hoy, hoy: estado.reloj())
                    }
                }
                .padding(.horizontal, 16).padding(.vertical, 2)
                .caja()
            }
        }
    }
}

/// .seg: Hoy · Semana · Mes.
struct Segmento: View {
    @Binding var periodo: Periodo
    @Namespace private var ns

    var body: some View {
        HStack(spacing: 4) {
            ForEach(Periodo.allCases) { p in
                Button {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) { periodo = p }
                } label: {
                    Text(p.titulo).font(.sans(14.5, .w800))
                        .foregroundStyle(periodo == p ? Color.texto : Color.sec)
                        .frame(maxWidth: .infinity, minHeight: 38)
                        .background {
                            if periodo == p {
                                RoundedRectangle(cornerRadius: 11, style: .continuous).fill(Color.sup2).matchedGeometryEffect(id: "seg", in: ns)
                            }
                        }
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(periodo == p ? [.isButton, .isSelected] : .isButton)
            }
        }
        .padding(4)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.sup))
    }
}

/// .graf: barras con radio 8 arriba; la actual en mostaza. Al tocar una, muestra su monto.
struct Grafico: View {
    let barras: [Barra]
    @Binding var elegida: String?
    @State private var crecer = false

    var body: some View {
        let maximo = max(barras.map(\.total).max() ?? 0, 1)
        HStack(alignment: .bottom, spacing: barras.count > 6 ? 10 : 14) {
            ForEach(barras) { b in
                columna(b, maximo: maximo)
            }
        }
        .frame(height: 150)
        .onAppear { withAnimation(.spring(response: 0.7, dampingFraction: 0.8).delay(0.1)) { crecer = true } }
        .onChange(of: barras.map(\.id)) { _, _ in
            crecer = false
            withAnimation(.spring(response: 0.6, dampingFraction: 0.8)) { crecer = true }
        }
    }

    private func columna(_ b: Barra, maximo: Centavos) -> some View {
        let on = elegida == nil ? b.actual : elegida == b.id
        let alto = b.total == 0 ? 0.08 : max(0.08, Double(b.total) / Double(maximo))
        return Button {
            Haptico.seleccion()
            withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) { elegida = elegida == b.id ? nil : b.id }
        } label: {
            VStack(spacing: 6) {
                GeometryReader { geo in
                    VStack(spacing: 4) {
                        Spacer(minLength: 0)
                        if elegida == b.id {
                            Text(Formato.plata(b.total))
                                .font(.sans(11, .w800, .caption2)).foregroundStyle(Color.texto)
                                .fixedSize()
                                .padding(.horizontal, 6).padding(.vertical, 3)
                                .background(Capsule().fill(Color.sup2))
                                .transition(.opacity.combined(with: .scale(scale: 0.8)))
                        }
                        UnevenRoundedRectangle(topLeadingRadius: 8, bottomLeadingRadius: 4, bottomTrailingRadius: 4, topTrailingRadius: 8, style: .continuous)
                            .fill(on ? Color.mostaza : Color.sup2)
                            .opacity(b.futura || b.total == 0 ? 0.5 : 1)
                            .frame(height: max(8, (geo.size.height - 24) * (crecer ? alto : 0.04)))
                    }
                    .frame(width: geo.size.width)
                }
                Text(b.etiqueta).font(.sans(b.etiqueta.count > 2 ? 10 : 12, .w800, .caption)).foregroundStyle(on ? Color.texto : Color.sec)
                    .lineLimit(1).minimumScaleFactor(0.8)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement()
        .accessibilityLabel(b.detalle + ": " + Formato.plata(b.total) + ", " + String(b.viajes) + (b.viajes == 1 ? " viaje" : " viajes"))
    }
}

struct FilaViaje: View {
    let viaje: Viaje
    var conDia = false
    var hoy: Date = .now

    private var detalle: String {
        let dia: String = conDia ? Fecha.encabezado(viaje.fecha, hoy: hoy) + " · " : ""
        let hora: String = Fecha.hora(viaje.fecha)
        return dia + hora + " · " + Formato.km(viaje.metros)
    }

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 1) {
                Text(viaje.local + " → " + viaje.barrio).font(.sans(15, .w800)).foregroundStyle(Color.texto).lineLimit(1)
                Text(detalle)
                    .font(.sans(13, .w600, .footnote)).foregroundStyle(Color.sec)
            }
            Spacer(minLength: 6)
            VStack(alignment: .trailing, spacing: 1) {
                Text(Formato.plata(viaje.total)).font(.sans(15, .w800)).monospacedDigit().foregroundStyle(Color.texto)
                if viaje.propina > 0 {
                    Text("+ " + Formato.plata(viaje.propina) + " propina").font(.sans(12, .w700, .caption)).foregroundStyle(Color.verde)
                }
            }
        }
        .frame(minHeight: 58)
        .accessibilityElement(children: .combine)
    }
}
