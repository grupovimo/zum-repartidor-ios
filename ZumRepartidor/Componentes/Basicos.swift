import SwiftUI
import CoreImage.CIFilterBuiltins

// MARK: - Botones

/// Achica apenas el botón al apretarlo.
struct Apretable: ButtonStyle {
    var escala: CGFloat = 0.97
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? escala : 1)
            .opacity(configuration.isPressed ? 0.92 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

/// .btn.m: el botón principal del repartidor (mostaza, texto chocolate, 56 de alto, radio 18).
struct BotonMostaza: View {
    let titulo: String
    var cargando = false
    var activo = true
    let accion: () -> Void

    init(_ titulo: String, cargando: Bool = false, activo: Bool = true, accion: @escaping () -> Void) {
        self.titulo = titulo; self.cargando = cargando; self.activo = activo; self.accion = accion
    }

    var body: some View {
        Button(action: accion) {
            ZStack {
                Text(titulo).font(.sans(17, .w800, .headline)).opacity(cargando ? 0 : 1)
                if cargando { ProgressView().tint(Color.chocolate) }
            }
            .foregroundStyle(Color.chocolate)
            .frame(maxWidth: .infinity, minHeight: 56)
            .background(fondo)
            .opacity(activo ? 1 : 0.45)
            .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .buttonStyle(Apretable())
        .disabled(!activo || cargando)
    }

    private var fondo: some View {
        RoundedRectangle(cornerRadius: 18, style: .continuous)
            .fill(Color.mostaza)
            .overlay(alignment: .bottom) {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(Color.black.opacity(0.1))
                    .frame(height: 6)
                    .mask(alignment: .bottom) { Rectangle().frame(height: 2) }
            }
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

/// .btn.s de noche: fondo de la hoja con borde.
struct BotonSecundario: View {
    let titulo: String
    var icono: Icono?
    var cargando = false
    let accion: () -> Void

    init(_ titulo: String, icono: Icono? = nil, cargando: Bool = false, accion: @escaping () -> Void) {
        self.titulo = titulo; self.icono = icono; self.cargando = cargando; self.accion = accion
    }

    var body: some View {
        Button(action: accion) {
            HStack(spacing: 10) {
                if let icono { IconoVista(icono, tamano: 20) }
                Text(titulo).font(.sans(17, .w800, .headline))
            }
            .opacity(cargando ? 0 : 1)
            .overlay { if cargando { ProgressView().tint(Color.texto) } }
            .foregroundStyle(Color.texto)
            .frame(maxWidth: .infinity, minHeight: 56)
            .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Color.sup))
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Color.linea, lineWidth: 1.5))
            .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .buttonStyle(Apretable())
        .disabled(cargando)
    }
}

/// .redondo: botón de ícono (42 redondo arriba; 56 con radio 18 junto al botón principal).
struct BotonRedondo: View {
    let icono: Icono
    var lado: CGFloat = 42
    var etiqueta: String
    var insignia = false
    let accion: () -> Void

    init(_ icono: Icono, lado: CGFloat = 42, etiqueta: String, insignia: Bool = false, accion: @escaping () -> Void) {
        self.icono = icono; self.lado = lado; self.etiqueta = etiqueta; self.insignia = insignia; self.accion = accion
    }

    var body: some View {
        Button(action: accion) {
            IconoVista(icono, tamano: 21)
                .foregroundStyle(Color.texto)
                .frame(width: lado, height: lado)
                .background(forma.fill(Color.sup2))
                .overlay(alignment: .topTrailing) {
                    if insignia {
                        Circle().fill(Color.tomateNoche).frame(width: 10, height: 10)
                            .overlay(Circle().stroke(Color.sup2, lineWidth: 2))
                            .offset(x: -9, y: 9)
                    }
                }
                .contentShape(forma)
        }
        .buttonStyle(Apretable(escala: 0.92))
        .accessibilityLabel(etiqueta)
    }

    private var forma: RoundedRectangle {
        RoundedRectangle(cornerRadius: lado > 50 ? 18 : lado / 2, style: .continuous)
    }
}

// MARK: - Superficies

extension View {
    /// .caja de noche: superficie con borde de 1.
    func caja(radio: CGFloat = 20) -> some View {
        self.background(RoundedRectangle(cornerRadius: radio, style: .continuous).fill(Color.sup))
            .overlay(RoundedRectangle(cornerRadius: radio, style: .continuous).strokeBorder(Color.linea, lineWidth: 1))
    }
    /// Casilla rellena (sup2) sin borde.
    func casilla(radio: CGFloat = 16) -> some View {
        self.background(RoundedRectangle(cornerRadius: radio, style: .continuous).fill(Color.sup2))
    }
}

/// .hoja de noche: la hoja fija de abajo, a la medida de su contenido. Sin manija: no se arrastra, así que no la
/// promete (las que se arrastran son `HojaArrastrable`).
struct Hoja<Contenido: View>: View {
    var abajo: CGFloat = 34
    @ViewBuilder var contenido: Contenido

    var body: some View {
        VStack(spacing: 0) {
            contenido
        }
        .padding(.top, 22)
        .padding(.horizontal, 20)
        .padding(.bottom, abajo)
        .frame(maxWidth: .infinity)
        .background(
            UnevenRoundedRectangle(topLeadingRadius: 28, topTrailingRadius: 28, style: .continuous)
                .fill(Color.sup)
                .shadow(color: .black.opacity(0.6), radius: 20, y: -6)
                .ignoresSafeArea(edges: .bottom)
        )
    }
}

/// La hoja de abajo de la navegación, arrastrable de verdad: compacta (lo esencial y los botones) o abierta (el resto).
/// Se arrastra desde la manija o la cabecera, con resorte; tocar la manija alterna. El mapa sigue arriba.
struct HojaArrastrable<Fija: View, Resto: View, Pie: View>: View {
    @Binding var abierta: Bool
    var altoMaximoResto: CGFloat = 320
    @ViewBuilder var fija: () -> Fija
    @ViewBuilder var resto: () -> Resto
    @ViewBuilder var pie: () -> Pie
    @State private var altoResto: CGFloat = 0
    @GestureState(resetTransaction: Transaction(animation: .spring(response: 0.35, dampingFraction: 0.86)))
    private var arrastre: CGFloat = 0

    var body: some View {
        VStack(spacing: 0) {
            cabecera
            ScrollView {
                resto()
                    .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { altoResto = $0 }
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollDisabled(!abierta || altoResto <= altoMaximoResto)
            .frame(height: visible)
            .clipped()
            .accessibilityHidden(!abierta)
            pie()
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 12)
        .frame(maxWidth: .infinity)
        .background(
            UnevenRoundedRectangle(topLeadingRadius: 28, topTrailingRadius: 28, style: .continuous)
                .fill(Color.sup)
                .shadow(color: .black.opacity(0.6), radius: 20, y: -6)
                .ignoresSafeArea(edges: .bottom)
        )
    }

    private var cabecera: some View {
        VStack(spacing: 0) {
            Button(action: alternar) {
                Capsule().fill(Color.linea).frame(width: 40, height: 5)
                    .frame(maxWidth: .infinity, minHeight: 29)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(abierta ? "Achicar la hoja" : "Ver más detalle")
            fija()
        }
        .contentShape(Rectangle())
        .gesture(arrastrar)
    }

    private var tope: CGFloat { min(altoResto, altoMaximoResto) }

    /// Cuánto del resto se ve: lo de la altura elegida más lo que se está arrastrando (para arriba abre).
    private var visible: CGFloat {
        let base: CGFloat = abierta ? tope : 0
        return min(max(0, base - arrastre), tope)
    }

    private var arrastrar: some Gesture {
        DragGesture(minimumDistance: 6)
            .updating($arrastre) { v, s, _ in s = v.translation.height }
            .onEnded { v in
                let fin = v.predictedEndTranslation.height
                withAnimation(.spring(response: 0.38, dampingFraction: 0.86)) {
                    if fin < -40 { abierta = true } else if fin > 40 { abierta = false }
                }
            }
    }

    private func alternar() {
        Haptico.seleccion()
        withAnimation(.spring(response: 0.38, dampingFraction: 0.86)) { abierta.toggle() }
    }
}

/// Separador de las filas.
struct Linea: View {
    var body: some View { Rectangle().fill(Color.linea).frame(height: 1) }
}

/// .ico: el cuadradito de 42 con el ícono de una fila.
struct IconoCaja: View {
    let icono: Icono
    var fondo: Color = .sup2
    var tinta: Color = .texto
    var body: some View {
        IconoVista(icono, tamano: 21)
            .foregroundStyle(tinta)
            .frame(width: 42, height: 42)
            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(fondo))
    }
}

/// .etq: etiqueta chica (mostaza por defecto).
struct Etiqueta: View {
    let texto: String
    var icono: Icono?
    var fondo: Color = .mostaza
    var tinta: Color = .chocolate
    var tamano: CGFloat = 12

    var body: some View {
        HStack(spacing: 4) {
            if let icono { IconoVista(icono, tamano: tamano + 1, grosor: 2.2) }
            Text(texto).font(.sans(tamano, .w800, .caption))
        }
        .foregroundStyle(tinta)
        .padding(.horizontal, 8).padding(.vertical, 6)
        .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(fondo))
    }
}

/// Encabezado de las pantallas completas (.cab): atrás, título o etiqueta, ayuda.
struct Cabecera<Centro: View>: View {
    var atras: (() -> Void)?
    var ayuda: (() -> Void)?
    @ViewBuilder var centro: Centro

    var body: some View {
        HStack(spacing: 10) {
            if let atras { BotonRedondo(.atras, etiqueta: "Volver", accion: atras) } else { Color.clear.frame(width: 42, height: 42) }
            Spacer(minLength: 0)
            centro
            Spacer(minLength: 0)
            if let ayuda { BotonRedondo(.ayuda, etiqueta: "Ayuda", accion: ayuda) } else { Color.clear.frame(width: 42, height: 42) }
        }
        .frame(height: 52)
        .padding(.horizontal, 16)
    }
}

// MARK: - Logos y avatares

/// Logo tipográfico de un local (app.js `LOC`), con el aro crema.
struct LogoLocal: View {
    let local: Local
    var lado: CGFloat = 44
    var aro = true

    var body: some View {
        Text(local.iniciales)
            .font(.nunito(lado * 0.34, .w1000))
            .tracking(-0.03 * lado * 0.34)
            .foregroundStyle(Color(hex: local.tinta))
            .frame(width: lado, height: lado)
            .background(Circle().fill(Color(hex: local.fondo)))
            .overlay { if aro { Circle().stroke(Color.crema, lineWidth: 2.5) } }
            .accessibilityLabel(local.nombre)
    }
}

/// .av: foto o iniciales en un círculo.
struct Avatar: View {
    let nombre: String
    var foto: String?
    var lado: CGFloat = 44
    var fondo: Color = .mostazaSuave
    var tinta: Color = .mostazaTinta

    var body: some View {
        ZStack {
            Circle().fill(fondo)
            Text(Formato.iniciales(nombre)).font(.nunito(lado * 0.34, .w900)).foregroundStyle(tinta)
            if let foto, let img = UIImage(named: foto) {
                Image(uiImage: img).resizable().scaledToFill()
            }
        }
        .frame(width: lado, height: lado)
        .clipShape(Circle())
        .accessibilityHidden(true)
    }
}

/// El ícono de zas (la billetera de Vimo con la que se paga).
struct FichaZas: View {
    var lado: CGFloat = 40
    var body: some View {
        Image("zas").resizable().scaledToFit().frame(width: lado, height: lado)
            .clipShape(RoundedRectangle(cornerRadius: lado * 0.3, style: .continuous))
            .accessibilityHidden(true)
    }
}

// MARK: - QR

/// QR de verdad (escaneable) con el número del pedido, chocolate sobre crema.
struct CodigoQR: View {
    let contenido: String

    var body: some View {
        if let img = CodigoQR.imagen(contenido) {
            Image(uiImage: img).interpolation(.none).resizable().scaledToFit()
                .accessibilityLabel("Código QR del pedido")
        }
    }

    static func imagen(_ texto: String) -> UIImage? {
        let f = CIFilter.qrCodeGenerator()
        f.message = Data(texto.utf8)
        f.correctionLevel = "M"
        guard let salida = f.outputImage else { return nil }
        let color = CIFilter.falseColor()
        color.inputImage = salida
        color.color0 = CIColor(red: 0x24 / 255, green: 0x13 / 255, blue: 0x0A / 255)
        color.color1 = CIColor(red: 0xFF / 255, green: 0xF3 / 255, blue: 0xE3 / 255)
        guard let teñida = color.outputImage else { return nil }
        let escalada = teñida.transformed(by: CGAffineTransform(scaleX: 10, y: 10))
        guard let cg = CIContext().createCGImage(escalada, from: escalada.extent) else { return nil }
        return UIImage(cgImage: cg)
    }
}

// MARK: - Estados

/// Banda de «sin conexión» que aparece arriba del mapa o de una pantalla.
struct BandaSinConexion: View {
    var body: some View {
        HStack(spacing: 10) {
            IconoVista(.sinwifi, tamano: 18, grosor: 2.1)
            Text("Sin conexión. Reintentamos solos.").font(.sans(14, .w700))
            Spacer(minLength: 0)
            ProgressView().tint(Color.texto).scaleEffect(0.8)
        }
        .foregroundStyle(Color.texto)
        .padding(.horizontal, 14).padding(.vertical, 11)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color(hex: 0x7B2414)))
        .shadow(color: .black.opacity(0.35), radius: 14, y: 6)
        .accessibilityElement(children: .combine)
    }
}
