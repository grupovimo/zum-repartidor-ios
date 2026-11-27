import SwiftUI

/// El cierre del viaje: «Entregado», lo ganado (envío + propina) y cómo va el día.
struct CierrePantalla: View {
    @Environment(Estado.self) private var estado
    let pedido: Pedido
    let viaje: Viaje
    @State private var entro = false
    @State private var mostrado: Centavos = 0

    var body: some View {
        VStack(spacing: 0) {
            ScrollView { contenido }
                .scrollBounceBehavior(.basedOnSize)
            VStack(spacing: 10) {
                BotonMostaza("Seguir conectado") { estado.seguirConectado() }
                BotonSecundario("Terminar el turno") { Task { await estado.desconectar() } }
            }
            .padding(.horizontal, 20).padding(.top, 8).padding(.bottom, 8)
        }
        .background(Color.fondo.ignoresSafeArea())
        .onAppear {
            withAnimation(.spring(response: 0.6, dampingFraction: 0.6).delay(0.1)) { entro = true }
            withAnimation(.easeOut(duration: 0.9).delay(0.35)) { mostrado = viaje.total }
        }
    }

    private var contenido: some View {
        let bajada: String = pedido.cliente.nombre + " ya tiene su pedido de " + pedido.local.nombre + "."
        return VStack(alignment: .leading, spacing: 0) {
            Sello(entro: entro).frame(maxWidth: .infinity).padding(.top, 28)
            Titulo("Entregado", tamano: 34, centrado: true).padding(.top, 20)
            Text(bajada).parrafo().multilineTextAlignment(.center).frame(maxWidth: .infinity).padding(.top, 6)
            ganaste.padding(.top, 26)
            desglose.padding(.top, 16)
            dia.padding(.top, 12)
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 16)
    }

    private var ganaste: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Ganaste").rotulo()
            Text(Formato.plata(mostrado))
                .font(.nunito(52, .w900)).tracking(-1).foregroundStyle(Color.mostaza)
                .contentTransition(.numericText(value: Double(mostrado)))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Ganaste " + Formato.plata(viaje.total))
    }

    private var desglose: some View {
        VStack(spacing: 0) {
            fila(.moto, "Envío", Formato.km(viaje.metros) + " en " + Formato.duracion(minutos: viaje.minutos), Formato.plata(viaje.envio), .texto)
            Linea()
            fila(.corazon, "Propina", viaje.propina > 0 ? "Entera tuya, sin descuentos" : "Esta vez no dejó",
                 Formato.plata(viaje.propina), viaje.propina > 0 ? .verde : .sec)
        }
        .padding(.horizontal, 16).padding(.vertical, 2)
        .caja()
    }

    private var dia: some View {
        let n = estado.viajesDeHoy.count
        return HStack(spacing: 10) {
            FichaZas(lado: 34)
            textoDelDia(n)
                .font(.sans(13.5, .w700)).foregroundStyle(Color.sec).fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 14).padding(.vertical, 12)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color.sup))
        .accessibilityElement(children: .combine)
    }

    private func textoDelDia(_ n: Int) -> Text {
        let plata: String = Formato.plata(estado.gananciaDeHoy)
        let viajes: String = " en " + String(n) + (n == 1 ? " viaje" : " viajes") + ". Lo cobrás el "
        let lunes: String = Fecha.diaNumero(Fecha.proximoLunes(hoy: estado.reloj()))
        let a: Text = Text("Hoy llevás ") + Text(plata).foregroundStyle(Color.texto).bold()
        let b: Text = Text(viajes) + Text(lunes).foregroundStyle(Color.texto).bold() + Text(" en tu zas.")
        return a + b
    }

    private func fila(_ icono: Icono, _ titulo: String, _ detalle: String, _ monto: String, _ color: Color) -> some View {
        HStack(spacing: 12) {
            IconoCaja(icono: icono)
            VStack(alignment: .leading, spacing: 1) {
                Text(titulo).font(.sans(15.5, .w800)).foregroundStyle(Color.texto)
                Text(detalle).font(.sans(13.5)).foregroundStyle(Color.sec)
            }
            Spacer(minLength: 0)
            Text(monto).font(.sans(15.5, .w800)).monospacedDigit().foregroundStyle(color)
        }
        .frame(minHeight: 60)
        .accessibilityElement(children: .combine)
    }
}

/// La Z de zum con las líneas de velocidad que entran, sobre un círculo mostaza con el tilde.
struct Sello: View {
    let entro: Bool
    var body: some View {
        ZStack {
            Circle().fill(Color.mostaza.opacity(0.12)).frame(width: 150, height: 150).scaleEffect(entro ? 1 : 0.4)
            Circle().fill(Color.mostaza).frame(width: 104, height: 104).scaleEffect(entro ? 1 : 0.2)
            IconoVista(.tilde, tamano: 54, grosor: 3).foregroundStyle(Color.chocolate)
                .scaleEffect(entro ? 1 : 0.2).opacity(entro ? 1 : 0)
            VStack(alignment: .trailing, spacing: 9) {
                Capsule().fill(Color.crema).frame(width: 46, height: 9)
                Capsule().fill(Color.crema).frame(width: 60, height: 9)
                Capsule().fill(Color.crema).frame(width: 22, height: 9)
            }
            .offset(x: entro ? -96 : -190)
            .opacity(entro ? 1 : 0)
        }
        .frame(height: 150)
        .accessibilityHidden(true)
    }
}
