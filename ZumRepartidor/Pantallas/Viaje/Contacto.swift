import SwiftUI

/// Chat con el cliente por zum (sin compartir números), con respuestas rápidas.
struct ChatHoja: View {
    @Environment(Estado.self) private var estado
    @Environment(\.dismiss) private var cerrar
    @State private var texto = ""
    @FocusState private var escribiendo: Bool

    private let rapidas = ["Estoy abajo", "Llego en 5 min", "No encuentro el timbre", "¿Me abrís?"]

    var body: some View {
        VStack(spacing: 0) {
            encabezado
            Linea()
            conversacion
            respuestas
            entrada
        }
        .background(Color.sup.ignoresSafeArea())
    }

    private var encabezado: some View {
        let p = estado.fase.pedido
        let bajada: String = "Pedido " + (p?.id ?? "") + " · por zum, sin ver tu número"
        return HStack(spacing: 12) {
            Avatar(nombre: p?.cliente.nombre ?? "", lado: 40)
            VStack(alignment: .leading, spacing: 1) {
                Text(p?.cliente.nombre ?? "Cliente").font(.nunito(18, .w900)).foregroundStyle(Color.texto)
                Text(bajada).font(.sans(12.5, .w600, .footnote)).foregroundStyle(Color.sec)
            }
            Spacer(minLength: 0)
            BotonRedondo(.x, etiqueta: "Cerrar") { cerrar() }
        }
        .padding(.horizontal, 20).padding(.top, 20).padding(.bottom, 12)
    }

    private var conversacion: some View {
        ScrollViewReader { lector in
            ScrollView {
                LazyVStack(spacing: 8) {
                    ForEach(estado.mensajes) { m in Burbuja(mensaje: m).id(m.id) }
                    if estado.escribiendo {
                        HStack { Escribiendo(); Spacer() }.id("escribiendo").transition(.opacity)
                    }
                }
                .padding(.horizontal, 16).padding(.vertical, 14)
            }
            .onChange(of: estado.mensajes.count) { _, _ in
                withAnimation { lector.scrollTo(estado.mensajes.last?.id, anchor: .bottom) }
            }
            .onChange(of: estado.escribiendo) { _, e in
                if e { withAnimation { lector.scrollTo("escribiendo", anchor: .bottom) } }
            }
        }
    }

    private var respuestas: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(rapidas, id: \.self) { r in
                    Button { Task { await estado.enviar(r) } } label: {
                        Text(r).font(.sans(14, .w700)).foregroundStyle(Color.texto)
                            .padding(.horizontal, 14).frame(height: 38)
                            .background(Capsule().fill(Color.fondo))
                            .overlay(Capsule().strokeBorder(Color.linea, lineWidth: 1.5))
                    }
                    .buttonStyle(Apretable())
                }
            }
            .padding(.horizontal, 16)
        }
        .padding(.vertical, 8)
    }

    private var entrada: some View {
        let nombre: String = estado.fase.pedido?.cliente.nombre ?? ""
        let vacio = texto.trimmingCharacters(in: .whitespaces).isEmpty
        return HStack(spacing: 10) {
            TextField("", text: $texto, prompt: Text("Escribile a " + nombre).foregroundStyle(Color.sec), axis: .vertical)
                .font(.sans(16))
                .foregroundStyle(Color.texto)
                .lineLimit(1...4)
                .focused($escribiendo)
                .submitLabel(.send)
                .onSubmit(enviar)
                .padding(.horizontal, 16).padding(.vertical, 12)
                .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(Color.fondo))
                .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(Color.linea, lineWidth: 1.5))
            Button(action: enviar) {
                IconoVista(.enviar, tamano: 20, grosor: 2.1).foregroundStyle(Color.chocolate)
                    .frame(width: 46, height: 46)
                    .background(Circle().fill(Color.mostaza))
            }
            .buttonStyle(Apretable(escala: 0.9))
            .disabled(vacio)
            .opacity(vacio ? 0.5 : 1)
            .accessibilityLabel("Enviar")
        }
        .padding(.horizontal, 16).padding(.bottom, 12)
    }

    private func enviar() {
        let t = texto
        texto = ""
        Task { await estado.enviar(t) }
    }
}

struct Burbuja: View {
    let mensaje: Mensaje
    var body: some View {
        HStack {
            if mensaje.mio { Spacer(minLength: 60) }
            VStack(alignment: mensaje.mio ? .trailing : .leading, spacing: 3) {
                Text(mensaje.texto).font(.sans(15.5, .w600)).foregroundStyle(mensaje.mio ? Color.chocolate : Color.texto)
                Text(Fecha.hora(mensaje.fecha)).font(.sans(11, .w700, .caption2))
                    .foregroundStyle(mensaje.mio ? Color.chocolate.opacity(0.6) : Color.sec)
            }
            .padding(.horizontal, 14).padding(.vertical, 10)
            .background(
                UnevenRoundedRectangle(topLeadingRadius: 18, bottomLeadingRadius: mensaje.mio ? 18 : 6,
                                       bottomTrailingRadius: mensaje.mio ? 6 : 18, topTrailingRadius: 18, style: .continuous)
                    .fill(mensaje.mio ? Color.mostaza : Color.sup2)
            )
            if !mensaje.mio { Spacer(minLength: 60) }
        }
        .transition(.move(edge: .bottom).combined(with: .opacity))
        .accessibilityElement(children: .combine)
    }
}

struct Escribiendo: View {
    @State private var fase = 0
    var body: some View {
        HStack(spacing: 5) {
            ForEach(0..<3) { i in
                Circle().fill(Color.sec).frame(width: 7, height: 7).opacity(fase == i ? 1 : 0.35)
            }
        }
        .padding(.horizontal, 14).padding(.vertical, 13)
        .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Color.sup2))
        .task {
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(300))
                fase = (fase + 1) % 3
            }
        }
        .accessibilityLabel("Escribiendo")
    }
}

/// Llamada simulada por zum (el número de las dos partes queda oculto).
struct LlamadaPantalla: View {
    @Environment(Estado.self) private var estado
    @Environment(\.dismiss) private var cerrar
    let aLocal: Bool
    @State private var segundos = 0
    @State private var atendio = false
    @State private var silencio = false
    @State private var altavoz = false
    @State private var latir = false

    var body: some View {
        let p = estado.fase.pedido ?? DatosDeMuestra.pedidos[0]
        let nombre = aLocal ? p.local.nombre : p.cliente.nombre
        VStack(spacing: 0) {
            Spacer().frame(height: 60)
            ZStack {
                Circle().stroke(Color.mostaza.opacity(0.3), lineWidth: 2).frame(width: 150, height: 150)
                    .scaleEffect(latir && !atendio ? 1.25 : 1).opacity(latir && !atendio ? 0 : 1)
                if aLocal { LogoLocal(local: p.local, lado: 112) } else { Avatar(nombre: nombre, lado: 112) }
            }
            Text(nombre).font(.nunito(30, .w900)).foregroundStyle(Color.texto).padding(.top, 22)
            Text(atendio ? Formato.reloj(segundos: segundos) : "Llamando…")
                .font(.sans(17, .w700)).monospacedDigit().foregroundStyle(atendio ? Color.mostaza : Color.sec).padding(.top, 6)
                .contentTransition(.numericText())
            HStack(spacing: 6) {
                IconoVista(.candado, tamano: 14, grosor: 2.2)
                Text("Llamada por zum · tu número no se ve").font(.sans(13, .w600, .footnote))
            }
            .foregroundStyle(Color.sec).padding(.top, 14)
            Spacer()
            HStack(spacing: 28) {
                control(.microfono, "Silencio", silencio) { silencio.toggle() }
                control(.teclado, "Teclado", false) {}
                control(.volumen, "Altavoz", altavoz) { altavoz.toggle() }
            }
            Button {
                Haptico.fuerte()
                cerrar()
            } label: {
                IconoVista(.colgar, tamano: 34).foregroundStyle(.white)
                    .frame(width: 76, height: 76)
                    .background(Circle().fill(Color.tomate))
            }
            .buttonStyle(Apretable(escala: 0.9))
            .accessibilityLabel("Cortar")
            .padding(.top, 36).padding(.bottom, 40)
        }
        .frame(maxWidth: .infinity)
        .background(Color.fondo.ignoresSafeArea())
        .onAppear { withAnimation(.easeOut(duration: 1.3).repeatForever(autoreverses: false)) { latir = true } }
        .task {
            try? await Task.sleep(for: .seconds(2.2))
            if Task.isCancelled { return }
            Haptico.exito()
            withAnimation { atendio = true }
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1))
                withAnimation { segundos += 1 }
            }
        }
    }

    private func control(_ icono: Icono, _ titulo: String, _ prendido: Bool, _ accion: @escaping () -> Void) -> some View {
        Button {
            Haptico.seleccion()
            accion()
        } label: {
            VStack(spacing: 8) {
                IconoVista(icono, tamano: 26)
                    .foregroundStyle(prendido ? Color.chocolate : Color.texto)
                    .frame(width: 68, height: 68)
                    .background(Circle().fill(prendido ? Color.texto : Color.sup2))
                Text(titulo).font(.sans(13, .w700, .footnote)).foregroundStyle(Color.sec)
            }
        }
        .buttonStyle(Apretable(escala: 0.92))
        .accessibilityAddTraits(prendido ? .isSelected : [])
    }
}
