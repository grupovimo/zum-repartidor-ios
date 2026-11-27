import SwiftUI

/// .desliza: «Deslizá para conectarte». La bola chocolate con la moto se arrastra hasta el final;
/// si se suelta antes, vuelve. Golpecitos a cada cuarto y uno fuerte al llegar.
struct Deslizador: View {
    let texto: String
    var activo = true
    var cargando = false
    let alLlegar: () -> Void

    @State private var corrimiento: CGFloat = 0
    @State private var cuarto = 0
    @State private var brillo = false

    var body: some View {
        GeometryReader { geo in
            pista(maximo: max(geo.size.width - 64, 1))
        }
        .frame(height: 64)
        .opacity(activo ? 1 : 0.5)
        .allowsHitTesting(activo && !cargando)
        .onAppear { withAnimation(.easeInOut(duration: 1.1).repeatForever(autoreverses: true)) { brillo = true } }
        .onChange(of: cargando) { _, c in
            if !c { withAnimation(.spring(response: 0.45, dampingFraction: 0.8)) { corrimiento = 0 } }
        }
        .accessibilityElement()
        .accessibilityLabel(texto)
        .accessibilityAddTraits(.isButton)
        .accessibilityHint("Tocá dos veces para conectarte")
        .accessibilityAction { if activo { Haptico.fuerte(); alLlegar() } }
    }

    private func pista(maximo: CGFloat) -> some View {
        let avance: Double = Double(min(max(corrimiento / maximo, 0), 1))
        let verTexto: Double = 1 - avance * 1.4
        let verFlechas: Double = 0.5 * (1 - avance * 2)
        let relleno: CGFloat = 64 + corrimiento
        return ZStack(alignment: .leading) {
            Capsule().fill(Color.mostaza)
            Capsule().fill(Color.chocolate.opacity(0.12)).frame(width: relleno)
            etiqueta.opacity(verTexto)
            flechas
                .frame(maxWidth: .infinity, alignment: .trailing)
                .padding(.trailing, 20)
                .opacity(verFlechas)
            bola
                .offset(x: corrimiento)
                .gesture(arrastre(maximo))
        }
        .padding(6)
    }

    private var etiqueta: some View {
        let fuente: Font = .nunito(18, .w900)
        return Text(verbatim: rotulo)
            .font(fuente)
            .foregroundStyle(Color.chocolate)
            .frame(maxWidth: .infinity)
    }

    private var rotulo: String { cargando ? "Conectando…" : texto }

    private var bola: some View {
        ZStack {
            Circle().fill(Color.chocolate)
            if cargando { ProgressView().tint(Color.mostaza) } else { IconoVista(.moto, tamano: 26).foregroundStyle(Color.mostaza) }
        }
        .frame(width: 52, height: 52)
        .shadow(color: .black.opacity(0.2), radius: 6, y: 2)
    }

    private var flechas: some View {
        HStack(spacing: -8) {
            ForEach(0..<3) { i in
                IconoVista(.sig, tamano: 18)
                    .opacity(brillo ? (i == 2 ? 1 : 0.5) : (i == 0 ? 1 : 0.5))
            }
        }
        .foregroundStyle(Color.chocolate)
    }

    private func arrastre(_ maximo: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: 2)
            .onChanged { v in
                corrimiento = min(max(v.translation.width, 0), maximo)
                let c = Int(corrimiento / maximo * 4)
                if c != cuarto {
                    cuarto = c
                    UIImpactFeedbackGenerator(style: .rigid).impactOccurred(intensity: 0.4 + 0.15 * CGFloat(c))
                }
            }
            .onEnded { _ in
                cuarto = 0
                if corrimiento > maximo * 0.82 {
                    withAnimation(.spring(response: 0.25, dampingFraction: 0.9)) { corrimiento = maximo }
                    Haptico.fuerte()
                    alLlegar()
                } else {
                    withAnimation(.spring(response: 0.45, dampingFraction: 0.7)) { corrimiento = 0 }
                }
            }
    }
}
