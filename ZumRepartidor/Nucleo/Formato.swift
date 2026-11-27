import Foundation

/// La plata va siempre en centavos (Int): nada de Double para montos.
typealias Centavos = Int

enum Formato {
    static let nbsp = "\u{00A0}"

    /// «186.400» (miles con punto, es-AR).
    static func miles(_ n: Int) -> String {
        let s = String(abs(n))
        var out = ""
        for (i, c) in s.reversed().enumerated() {
            if i > 0 && i % 3 == 0 { out.append(".") }
            out.append(c)
        }
        return (n < 0 ? "-" : "") + String(out.reversed())
    }

    /// «$ 3.400». Los centavos aparecen sólo si no es redondo: «$ 1.250,50».
    static func plata(_ c: Centavos) -> String {
        let a = abs(c)
        let resto = a % 100
        let entero = miles(a / 100)
        let cola = resto == 0 ? "" : "," + String(format: "%02d", resto)
        return (c < 0 ? "−" : "") + "$" + nbsp + entero + cola
    }

    /// «1,1 km» (con coma decimal); los enteros van sin decimales: «143 km».
    static func km(_ metros: Int) -> String {
        if metros < 1000 { return String(metros) + nbsp + "m" }
        let decimas = Int((Double(metros) / 100).rounded())
        if decimas % 10 == 0 || metros >= 20_000 { return String(Int((Double(metros) / 1000).rounded())) + nbsp + "km" }
        return String(decimas / 10) + "," + String(decimas % 10) + nbsp + "km"
    }

    /// «4,9»
    static func decimal(_ v: Double, decimales: Int = 1) -> String {
        let f = NumberFormatter()
        f.locale = Fecha.locale
        f.minimumFractionDigits = decimales
        f.maximumFractionDigits = decimales
        return f.string(from: NSNumber(value: v)) ?? String(v)
    }

    /// «Ana» → «AN», «Horno Varese» → «HV».
    static func iniciales(_ nombre: String) -> String {
        let p = nombre.split(separator: " ").filter { $0.first?.isLetter == true }
        guard let primera = p.first else { return "" }
        if p.count == 1 { return String(primera.prefix(2)).uppercased() }
        return (String(primera.prefix(1)) + String(p.last?.prefix(1) ?? "")).uppercased()
    }

    /// «21 h», «1 h 20 min», «14 min».
    static func duracion(minutos m: Int) -> String {
        if m < 60 { return String(m) + nbsp + "min" }
        let h = m / 60, r = m % 60
        return r == 0 ? String(h) + nbsp + "h" : String(h) + nbsp + "h " + String(r) + nbsp + "min"
    }

    /// «00:42»
    static func reloj(segundos s: Int) -> String {
        String(format: "%02d:%02d", s / 60, s % 60)
    }
}

enum Fecha {
    static let locale = Locale(identifier: "es_AR")
    static var calendario: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.locale = locale
        c.firstWeekday = 2
        c.timeZone = TimeZone(identifier: "America/Argentina/Buenos_Aires") ?? .current
        return c
    }()

    private static func f(_ formato: String) -> DateFormatter {
        let d = DateFormatter()
        d.locale = locale
        d.timeZone = calendario.timeZone
        d.dateFormat = formato
        return d
    }
    private static let fHora = f("H:mm")
    private static let fDiaNum = f("EEEE d")
    private static let fDiaMes = f("d 'de' MMMM")
    private static let fMes = f("MMMM")
    private static let fMesAnio = f("MMMM 'de' yyyy")

    /// «21:47»
    static func hora(_ d: Date) -> String { fHora.string(from: d) }
    /// «lunes 30»
    static func diaNumero(_ d: Date) -> String { fDiaNum.string(from: d) }
    /// «27 de noviembre»
    static func diaMes(_ d: Date) -> String { fDiaMes.string(from: d) }
    /// «noviembre»
    static func mes(_ d: Date) -> String { fMes.string(from: d) }
    /// «agosto de 2028»
    static func mesAnio(_ d: Date) -> String { fMesAnio.string(from: d) }

    /// La letra del día en el gráfico: L M M J V S D.
    static func letra(_ d: Date) -> String {
        ["D", "L", "M", "M", "J", "V", "S"][calendario.component(.weekday, from: d) - 1]
    }

    /// El lunes de la semana de `d`, a las 0.
    static func lunes(de d: Date) -> Date {
        calendario.dateInterval(of: .weekOfYear, for: d)?.start ?? calendario.startOfDay(for: d)
    }

    /// El próximo lunes (el día de cobro).
    static func proximoLunes(hoy: Date = .now) -> Date {
        calendario.date(byAdding: .day, value: 7, to: lunes(de: hoy)) ?? hoy
    }

    /// Hoy (o `dias` atrás o adelante) a una hora fija.
    static func hoy(_ h: Int, _ m: Int, dias: Int = 0, hoy: Date = .now) -> Date {
        let base = calendario.date(byAdding: .day, value: dias, to: hoy) ?? hoy
        return calendario.date(bySettingHour: h, minute: m, second: 0, of: base) ?? base
    }

    /// «hoy», «ayer», «miércoles 25».
    static func encabezado(_ d: Date, hoy: Date = .now) -> String {
        if calendario.isDate(d, inSameDayAs: hoy) { return "Hoy" }
        if let ayer = calendario.date(byAdding: .day, value: -1, to: hoy), calendario.isDate(d, inSameDayAs: ayer) { return "Ayer" }
        return diaNumero(d).capitalizandoPrimera
    }
}

extension String {
    var capitalizandoPrimera: String { prefix(1).uppercased() + dropFirst() }
}
