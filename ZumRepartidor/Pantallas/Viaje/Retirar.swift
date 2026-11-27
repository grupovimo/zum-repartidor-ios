import SwiftUI

/// r04: el código para el mostrador, la lista de lo que hay que llevar y la bolsa cerrada.
struct RetirarPantalla: View {
    @Environment(Estado.self) private var estado
    let pedido: Pedido
    @State private var marcados: Set<String> = []

    private var items: [(id: String, titulo: String, detalle: String?)] {
        pedido.productos.map { ($0.id, String($0.cantidad) + " · " + $0.nombre, $0.detalle) } + [("bolsa", "Bolsa cerrada con el sticker", nil)]
    }
    private var completo: Bool { marcados.count == items.count }

    var body: some View {
        VStack(spacing: 0) {
            Cabecera(atras: volver, ayuda: { estado.abrir(.ayudaRetiro) }) {
                Text("Retirar").font(.sans(18, .w800, .headline)).foregroundStyle(Color.texto)
            }
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    Titulo("Mostrale esto al mostrador", tamano: 28)
                    Text("Así el local sabe que el pedido es tuyo.").parrafo().padding(.top, 6)
                    codigo.padding(.top, 16)
                    lista.padding(.top, 14)
                    pagado.padding(.top, 12)
                    HStack(spacing: 10) {
                        IconoVista(.info, tamano: 18).foregroundStyle(Color.mostaza)
                        Text(completo ? "Todo listo. Cerrá la bolsa y salí." : "Si falta algo, avisale al local antes de salir.")
                            .font(.sans(13.5, .w700)).foregroundStyle(Color.sec)
                            .contentTransition(.opacity)
                    }
                    .padding(.top, 12)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 20)
            }
            .scrollBounceBehavior(.basedOnSize)
            BotonMostaza("Ya lo tengo, salgo", cargando: estado.ocupado, activo: completo) {
                Task { await estado.retirado(pedido) }
            }
            .padding(.horizontal, 20).padding(.top, 12).padding(.bottom, 8)
        }
        .background(Color.fondo.ignoresSafeArea())
    }

    private func volver() {
        guard !estado.ocupado else { return }
        Haptico.tocar()
        estado.progreso = 1
        withAnimation(.spring(response: 0.45, dampingFraction: 0.9)) { estado.fase = .alLocal(pedido) }
    }

    /// .cod: QR crema y el número grande.
    private var codigo: some View {
        HStack(spacing: 16) {
            CodigoQR(contenido: "zum:pedido:" + pedido.id)
                .padding(8)
                .frame(width: 96, height: 96)
                .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.texto))
            VStack(alignment: .leading, spacing: 6) {
                Text(pedido.id).font(.nunito(34, .w1000)).tracking(2).foregroundStyle(Color.texto)
                Text(pedido.local.nombre + "\nPedido para " + pedido.cliente.nombre)
                    .font(.sans(13.5, .w700)).foregroundStyle(Color.sec).lineSpacing(2)
            }
            Spacer(minLength: 0)
        }
        .padding(16)
        .caja()
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Pedido " + pedido.id.map(String.init).joined(separator: " ") + ", de " + pedido.local.nombre + " para " + pedido.cliente.nombre)
    }

    private var lista: some View {
        VStack(spacing: 0) {
            ForEach(Array(items.enumerated()), id: \.element.id) { i, item in
                if i > 0 { Linea() }
                FilaMarcable(titulo: item.titulo, detalle: item.detalle, marcado: marcados.contains(item.id)) {
                    if marcados.contains(item.id) { marcados.remove(item.id) } else { marcados.insert(item.id) }
                    if marcados.count == items.count { Haptico.exito() } else { Haptico.seleccion() }
                }
            }
        }
        .padding(.horizontal, 16).padding(.vertical, 4)
        .caja()
    }

    private var pagado: some View {
        HStack(spacing: 12) {
            FichaZas(lado: 40)
            VStack(alignment: .leading, spacing: 2) {
                Text("Ya está pagado con " + pedido.medioDePago).font(.sans(15.5, .w800)).foregroundStyle(Color.texto)
                Text("No tenés que cobrar nada en la puerta.").font(.sans(13, .w400, .footnote)).foregroundStyle(Color.sec)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 14).padding(.vertical, 12)
        .caja()
        .accessibilityElement(children: .combine)
    }
}

/// .opc con .check: la casilla verde con el tilde.
struct FilaMarcable: View {
    let titulo: String
    var detalle: String?
    let marcado: Bool
    let accion: () -> Void

    var body: some View {
        Button(action: accion) {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 8, style: .continuous).fill(marcado ? Color.verde : Color.sup2)
                    RoundedRectangle(cornerRadius: 8, style: .continuous).strokeBorder(Color.linea, lineWidth: marcado ? 0 : 2)
                    if marcado {
                        IconoVista(.tilde, tamano: 16, grosor: 2.4).foregroundStyle(Color.fondo).transition(.scale.combined(with: .opacity))
                    }
                }
                .frame(width: 24, height: 24)
                VStack(alignment: .leading, spacing: 1) {
                    Text(titulo).font(.sans(15.5, .w700)).foregroundStyle(Color.texto)
                    if let detalle { Text(detalle).font(.sans(13, .w600, .footnote)).foregroundStyle(Color.sec) }
                }
                Spacer(minLength: 0)
            }
            .frame(minHeight: 52)
            .contentShape(Rectangle())
            .animation(.spring(response: 0.3, dampingFraction: 0.6), value: marcado)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(marcado ? [.isButton, .isSelected] : .isButton)
    }
}
