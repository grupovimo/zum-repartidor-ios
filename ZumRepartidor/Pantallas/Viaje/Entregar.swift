import SwiftUI

/// r06: el código de 4 números que dicta el cliente. Si no coincide, tiembla y se borra.
struct EntregarPantalla: View {
    @Environment(Estado.self) private var estado
    let pedido: Pedido
    @State private var digitos: [Int] = []
    @State private var error: String?
    @State private var temblor: CGFloat = 0
    @State private var cursor = true

    var body: some View {
        VStack(spacing: 0) {
            Cabecera(atras: volver, ayuda: { estado.abrir(.sinCodigo) }) {
                Etiqueta(texto: "Pedido " + pedido.id + " · " + pedido.cliente.nombre, fondo: .sup2, tinta: .sec, tamano: 12)
            }
            VStack(spacing: 0) {
                Titulo("Pedile el código a " + pedido.cliente.nombre, tamano: 28, centrado: true).padding(.top, 8)
                Text("Son 4 números. " + pedido.cliente.nombre + " los ve en su app.")
                    .parrafo().multilineTextAlignment(.center).frame(maxWidth: 300).padding(.top, 6)
                casillas.padding(.top, 24).modifier(Temblor(cantidad: temblor))
                if let error {
                    Text(error).font(.sans(14, .w800)).foregroundStyle(Color.tomateNoche)
                        .multilineTextAlignment(.center).padding(.top, 14).transition(.opacity)
                        .accessibilityAddTraits(.updatesFrequently)
                }
                Button { estado.abrir(.sinCodigo) } label: {
                    Text("No me lo sabe decir").font(.sans(14, .w800)).foregroundStyle(error == nil ? Color.tomateNoche : Color.sec)
                        .padding(.vertical, 6)
                }
                .buttonStyle(.plain)
                .padding(.top, error == nil ? 8 : 2)
                resumen.padding(.top, 18)
                Spacer(minLength: 8)
                Teclado { tocar($0) }
            }
            .padding(.horizontal, 20)
            BotonMostaza("Entregar", cargando: estado.ocupado, activo: digitos.count == 4) { Task { await entregar() } }
                .padding(.horizontal, 20).padding(.top, 6).padding(.bottom, 8)
        }
        .background(Color.fondo.ignoresSafeArea())
        .animation(.easeInOut(duration: 0.2), value: error)
        .task {
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(530))
                cursor.toggle()
            }
        }
    }

    private var casillas: some View {
        HStack(spacing: 10) {
            ForEach(0..<4, id: \.self) { i in
                let activa = i == digitos.count
                ZStack {
                    RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Color.sup)
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .strokeBorder(error != nil ? Color.tomateNoche : activa ? Color.mostaza : Color.linea, lineWidth: activa || error != nil ? 2.5 : 2)
                    if i < digitos.count {
                        Text(String(digitos[i])).font(.nunito(40, .w1000)).foregroundStyle(Color.texto)
                            .transition(.scale(scale: 0.5).combined(with: .opacity))
                    } else if activa {
                        Rectangle().fill(Color.mostaza).frame(width: 2, height: 36).opacity(cursor ? 1 : 0)
                    }
                }
                .frame(width: 64, height: 78)
            }
        }
        .animation(.spring(response: 0.25, dampingFraction: 0.65), value: digitos)
        .accessibilityElement()
        .accessibilityLabel("Código: " + (digitos.isEmpty ? "vacío" : digitos.map(String.init).joined(separator: " ")))
    }

    private var resumen: some View {
        HStack(spacing: 12) {
            LogoLocal(local: pedido.local, lado: 44)
            VStack(alignment: .leading, spacing: 2) {
                Text(String(pedido.unidades) + (pedido.unidades == 1 ? " producto de " : " productos de ") + pedido.local.nombre)
                    .font(.sans(15.5, .w800)).foregroundStyle(Color.texto)
                Text("Pagado con " + pedido.medioDePago + " · no cobrás nada").font(.sans(13, .w400, .footnote)).foregroundStyle(Color.sec)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 14).padding(.vertical, 12)
        .caja()
        .accessibilityElement(children: .combine)
    }

    private func tocar(_ t: Tecla) {
        if error != nil { error = nil }
        switch t {
        case .digito(let d):
            guard digitos.count < 4 else { return }
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            digitos.append(d)
            if digitos.count == 4 { Haptico.firme() }
        case .borrar:
            guard !digitos.isEmpty else { return }
            Haptico.seleccion()
            digitos.removeLast()
        }
    }

    private func entregar() async {
        let codigo = digitos.map(String.init).joined()
        guard let e = await estado.entregar(pedido, codigo: codigo) else { return }
        if case .codigoIncorrecto(let n) = e {
            error = n >= 3 ? "Tres intentos sin coincidir. Escribile o llamala antes de seguir." : e.texto
        } else {
            error = e.texto
        }
        if let error { UIAccessibility.post(notification: .announcement, argument: error) }
        withAnimation(.linear(duration: 0.45)) { temblor += 1 }
        try? await Task.sleep(for: .milliseconds(450))
        withAnimation(.easeOut(duration: 0.2)) { digitos = [] }
    }

    private func volver() {
        guard !estado.ocupado else { return }
        Haptico.tocar()
        estado.progreso = 1
        withAnimation(.spring(response: 0.45, dampingFraction: 0.9)) { estado.fase = .alCliente(pedido) }
    }
}

enum Tecla: Hashable { case digito(Int), borrar }

/// .teclado: tres columnas de 62 de alto, Nunito 800.
struct Teclado: View {
    let alTocar: (Tecla) -> Void

    var body: some View {
        let filas: [[Tecla?]] = [[.digito(1), .digito(2), .digito(3)], [.digito(4), .digito(5), .digito(6)],
                                 [.digito(7), .digito(8), .digito(9)], [nil, .digito(0), .borrar]]
        VStack(spacing: 0) {
            ForEach(0..<filas.count, id: \.self) { f in
                HStack(spacing: 0) {
                    ForEach(0..<3, id: \.self) { c in tecla(filas[f][c]) }
                }
            }
        }
        .padding(.bottom, 6)
    }

    private func etiqueta(_ t: Tecla) -> String {
        if case .digito(let d) = t { return String(d) }
        return "Borrar"
    }

    @ViewBuilder
    private func tecla(_ t: Tecla?) -> some View {
        if let t {
            Button { alTocar(t) } label: {
                Group {
                    switch t {
                    case .digito(let d): Text(String(d)).font(.nunito(28, .w800))
                    case .borrar: IconoVista(.atras, tamano: 26)
                    }
                }
                .foregroundStyle(Color.texto)
                .frame(maxWidth: .infinity, minHeight: 62)
                .contentShape(Rectangle())
            }
            .buttonStyle(TeclaEstilo())
            .accessibilityLabel(etiqueta(t))
        } else {
            Color.clear.frame(maxWidth: .infinity, minHeight: 62)
        }
    }
}

struct TeclaEstilo: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(Circle().fill(Color.sup2).frame(width: 58, height: 58).opacity(configuration.isPressed ? 1 : 0))
            .scaleEffect(configuration.isPressed ? 0.94 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

/// El temblor de «no coincide».
struct Temblor: GeometryEffect {
    var cantidad: CGFloat
    var animatableData: CGFloat {
        get { cantidad }
        set { cantidad = newValue }
    }
    func effectValue(size: CGSize) -> ProjectionTransform {
        ProjectionTransform(CGAffineTransform(translationX: 10 * sin(cantidad * .pi * 6), y: 0))
    }
}
