import Foundation

enum Calculator {
    static func evaluate(_ text: String) -> Double? {
        var p = Parser(Array(normalize(text)))
        guard let value = p.expression(), p.atEnd, value.isFinite else { return nil }
        return value
    }

    static func format(_ value: Double) -> String {
        let f = NumberFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.numberStyle = .decimal
        f.usesGroupingSeparator = true
        f.groupingSize = 3
        f.groupingSeparator = "."
        f.decimalSeparator = ","
        f.maximumFractionDigits = 10
        let rounded = (value * 1e10).rounded() / 1e10
        return f.string(from: NSNumber(value: rounded == 0 ? 0 : rounded)) ?? "\(value)"
    }

    private static func normalize(_ text: String) -> String {
        var s = ""
        for ch in text {
            switch ch {
            case " ", "\t": continue
            case "×", "x", "X": s.append("*")
            case "÷", ":": s.append("/")
            case "−", "–": s.append("-")
            case ",": s.append(".")
            default: s.append(ch)
            }
        }
        return s
    }

    private struct Parser {
        let chars: [Character]
        var i = 0
        var lastPercent = false
        var percentTerm = false

        init(_ chars: [Character]) { self.chars = chars }

        var atEnd: Bool { i == chars.count }

        private func peek() -> Character? { i < chars.count ? chars[i] : nil }

        private mutating func eat(_ c: Character) -> Bool {
            guard peek() == c else { return false }
            i += 1
            return true
        }

        mutating func expression() -> Double? {
            guard var value = term() else { return nil }
            while true {
                if eat("+") { guard let r = term() else { return nil }; value += percentTerm ? value * r : r }
                else if eat("-") { guard let r = term() else { return nil }; value -= percentTerm ? value * r : r }
                else { return value }
            }
        }

        mutating func term() -> Double? {
            guard var value = power() else { return nil }
            var pct = lastPercent
            while true {
                if eat("*") { guard let r = power() else { return nil }; value *= r; pct = false }
                else if eat("/") { guard let r = power() else { return nil }; value /= r; pct = false }
                else { percentTerm = pct; return value }
            }
        }

        mutating func power() -> Double? {
            guard let base = unary() else { return nil }
            guard eat("^") else { return base }
            guard let exp = power() else { return nil }
            lastPercent = false
            return pow(base, exp)
        }

        mutating func unary() -> Double? {
            if eat("-") { return unary().map { -$0 } }
            if eat("+") { return unary() }
            guard var value = primary() else { return nil }
            lastPercent = false
            while eat("%") { value /= 100; lastPercent = true }
            return value
        }

        mutating func primary() -> Double? {
            if eat("(") {
                guard let value = expression(), eat(")") else { return nil }
                return value
            }
            let start = i
            var dots = 0
            while let c = peek(), c.isASCII, c.isNumber || c == "." {
                if c == "." { dots += 1 }
                i += 1
            }
            guard i > start, dots <= 1 else { return nil }
            return Double(String(chars[start..<i]))
        }
    }
}
