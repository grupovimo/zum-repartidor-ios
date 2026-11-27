import SwiftUI

extension View {
    /// El aviso flotante va arriba de todo, en la raíz y en cada hoja (las hojas tapan la raíz).
    func capas() -> some View { modifier(CapaAviso()) }
}

struct CapaAviso: ViewModifier {
    @Environment(Estado.self) private var estado
    func body(content: Content) -> some View {
        content.overlay(alignment: .top) {
            if let a = estado.aviso {
                AvisoFlotante(aviso: a)
                    .padding(.top, 6)
                    .padding(.horizontal, 16)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .onTapGesture { withAnimation { estado.aviso = nil } }
                    .zIndex(100)
            }
        }
    }
}

struct AvisoFlotante: View {
    let aviso: Aviso
    var body: some View {
        HStack(spacing: 10) {
            IconoVista(aviso.tipo == .error ? .alerta : aviso.tipo == .info ? .info : .tilde, tamano: 18, grosor: 2.2)
                .foregroundStyle(aviso.tipo == .error ? Color.tomateNoche : aviso.tipo == .info ? Color.mostaza : Color.verde)
            Text(aviso.texto).font(.sans(14, .w700)).foregroundStyle(Color.texto).fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 16).padding(.vertical, 13)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color.sup2))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Color.linea, lineWidth: 1))
        .shadow(color: .black.opacity(0.45), radius: 18, y: 8)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isStaticText)
    }
}

/// .tabs de noche: Turno, Ganancias y Perfil. La activa en tomate.
struct BarraPestanas: View {
    @Environment(Estado.self) private var estado

    var body: some View {
        HStack(spacing: 0) {
            ForEach(Pestana.allCases) { p in
                let on = estado.pestana == p
                Button {
                    if estado.pestana != p { Haptico.seleccion() }
                    estado.pestana = p
                } label: {
                    VStack(spacing: 3) {
                        IconoVista(p.icono, tamano: 25)
                        Text(p.titulo).font(.sans(11.5, .w700, .caption2))
                    }
                    .foregroundStyle(on ? Color.tomateNoche : Color.sec)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 8)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(p.titulo)
                .accessibilityAddTraits(on ? [.isSelected, .isButton] : .isButton)
            }
        }
        .padding(.horizontal, 8)
        .padding(.bottom, 4)
        .background(
            Color.fondo.opacity(0.94)
                .background(.ultraThinMaterial)
                .overlay(alignment: .top) { Linea() }
                .ignoresSafeArea(edges: .bottom)
        )
    }
}
