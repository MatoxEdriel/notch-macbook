import AppKit
import SwiftUI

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

struct CalcInput: Equatable {
    enum Op: String, CaseIterable, Equatable {
        case add = "+", sub = "−", mul = "×", div = "÷"

        var symbol: String { rawValue }

        var math: String {
            switch self {
            case .add: return "+"
            case .sub: return "-"
            case .mul: return "*"
            case .div: return "/"
            }
        }

        init?(key: Character) {
            switch key {
            case "+": self = .add
            case "-", "−", "–": self = .sub
            case "*", "x", "X", "×": self = .mul
            case "/", "÷", ":": self = .div
            default: return nil
            }
        }
    }

    enum Token: Equatable {
        case number(String)
        case op(Op)

        var text: String {
            switch self {
            case .number(let n): return n
            case .op(let o): return o.symbol
            }
        }
    }

    private(set) var raw = ""
    private(set) var tokens: [Token] = []
    private(set) var current = ""

    var isEmpty: Bool { tokens.isEmpty && current.isEmpty }

    mutating func update(_ text: String) {
        raw = text
        tokens = []
        var cur = ""
        for ch in text {
            if ch.isASCII && ch.isNumber || ch == "," || ch == "." || ch == "%" {
                cur.append(ch)
            } else if let op = Op(key: ch) {
                if cur.isEmpty || cur == "-" {
                    if case .op = tokens.last {
                        tokens[tokens.count - 1] = .op(op)
                    } else if tokens.isEmpty && op == .sub {
                        cur = "-"
                    }
                } else {
                    tokens.append(.number(cur))
                    tokens.append(.op(op))
                    cur = ""
                }
            }
        }
        current = cur
    }

    mutating func clear() {
        raw = ""
        tokens = []
        current = ""
    }

    var expression: String {
        var parts = tokens
        if current.isEmpty || current == "-" {
            if case .op = parts.last { parts.removeLast() }
        } else {
            parts.append(.number(current))
        }
        return parts.map {
            switch $0 {
            case .number(let n): return n
            case .op(let o): return o.math
            }
        }.joined()
    }

    var displayText: String {
        (tokens.map(\.text) + (current.isEmpty ? [] : [current])).joined(separator: " ")
    }

    var result: Double? { isEmpty ? nil : Calculator.evaluate(expression) }
}

struct CalcEntry: Identifiable, Codable, Equatable {
    var id = UUID()
    let expression: String
    let result: String
}

@MainActor
final class CalculatorModel: ObservableObject {
    @Published private(set) var input = CalcInput()
    @Published private(set) var history: [CalcEntry] = []
    @Published private(set) var copiedID: UUID?

    private let maxHistory = 20
    private let fileURL: URL

    init(fileURL: URL = CalculatorModel.defaultURL) {
        self.fileURL = fileURL
        if let data = try? Data(contentsOf: fileURL),
           let saved = try? JSONDecoder().decode([CalcEntry].self, from: data) {
            history = saved
        }
    }

    nonisolated static var defaultURL: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return base.appendingPathComponent("NotchBar", isDirectory: true).appendingPathComponent("calculator.json")
    }

    var fieldText: Binding<String> {
        Binding(get: { self.input.raw }, set: { self.input.update($0) })
    }

    func clear() { input.clear() }

    func commit() {
        guard !input.tokens.isEmpty, let value = input.result else { return }
        let entry = CalcEntry(expression: input.displayText, result: Calculator.format(value))
        history.insert(entry, at: 0)
        if history.count > maxHistory { history.removeLast(history.count - maxHistory) }
        input.clear()
        save()
    }

    func copy(_ entry: CalcEntry) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(entry.result, forType: .string)
        copiedID = entry.id
        let id = entry.id
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { [weak self] in
            if self?.copiedID == id { self?.copiedID = nil }
        }
    }

    func remove(_ entry: CalcEntry) {
        history.removeAll { $0.id == entry.id }
        save()
    }

    private func save() {
        do {
            try FileManager.default.createDirectory(at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
            try JSONEncoder().encode(history).write(to: fileURL, options: .atomic)
        } catch {
            NSLog("NotchBar: no se pudo guardar el historial de la calculadora: \(error)")
        }
    }
}

private enum CalcStyle {
    static let accent = Color(red: 1.0, green: 0.62, blue: 0.1)
    static let spring = Animation.spring(response: 0.32, dampingFraction: 0.68)
}

struct CalculatorTabView: View {
    @ObservedObject var calc: CalculatorModel
    @FocusState private var focused: Bool

    var body: some View {
        VStack(spacing: 8) {
            display
            historyStrip
        }
        .frame(height: 100)
    }

    private var display: some View {
        HStack(spacing: 12) {
            ScrollViewReader { proxy in
                ScrollView(.horizontal) {
                    HStack(spacing: 7) {
                        ForEach(Array(calc.input.tokens.enumerated()), id: \.offset) { _, token in
                            TokenView(token: token)
                                .transition(.scale(scale: 0.4, anchor: .leading).combined(with: .opacity))
                        }
                        CurrentNumberView(text: calc.input.current,
                                          placeholder: calc.input.isEmpty,
                                          focused: focused)
                            .id("end")
                    }
                    .padding(.horizontal, 2)
                    .animation(CalcStyle.spring, value: calc.input.tokens)
                }
                .scrollIndicators(.never)
                .onChange(of: calc.input) {
                    withAnimation(.easeOut(duration: 0.2)) { proxy.scrollTo("end", anchor: .trailing) }
                }
            }
            .allowsHitTesting(false)

            ResultView(value: calc.input.result, active: !calc.input.tokens.isEmpty)
        }
        .padding(.horizontal, 14)
        .frame(height: 56)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(LinearGradient(colors: [Color.white.opacity(0.13), Color.white.opacity(0.04)],
                                     startPoint: .top, endPoint: .bottom)))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .strokeBorder(focused ? CalcStyle.accent.opacity(0.6) : Color.white.opacity(0.08), lineWidth: 1))
        .contentShape(RoundedRectangle(cornerRadius: 14))
        .onTapGesture { focused = true }
        .overlay(
            TextField("", text: calc.fieldText)
                .textFieldStyle(.plain)
                .font(.system(size: 1))
                .foregroundStyle(.clear)
                .focused($focused)
                .onSubmit(calc.commit)
                .onKeyPress(.escape) { calc.clear(); return .handled }
        )
        .animation(.easeOut(duration: 0.2), value: focused)
    }

    @ViewBuilder
    private var historyStrip: some View {
        if calc.history.isEmpty {
            Text(focused ? "Enter guarda la cuenta · Esc la borra" : "Haz clic y escribe: 120 + 45 …")
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(.white.opacity(0.4))
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.leading, 4)
                .frame(height: 26)
        } else {
            ScrollView(.horizontal) {
                HStack(spacing: 6) {
                    ForEach(calc.history) { entry in
                        HistoryChip(entry: entry, copied: calc.copiedID == entry.id,
                                    onCopy: { calc.copy(entry) },
                                    onRemove: { withAnimation(CalcStyle.spring) { calc.remove(entry) } })
                            .transition(.scale(scale: 0.6).combined(with: .opacity))
                    }
                }
                .animation(CalcStyle.spring, value: calc.history)
            }
            .scrollIndicators(.never)
            .frame(height: 26)
        }
    }
}

private struct TokenView: View {
    let token: CalcInput.Token

    var body: some View {
        switch token {
        case .number(let n):
            Text(n)
                .font(.system(size: 24, weight: .semibold, design: .rounded))
                .foregroundStyle(.white.opacity(0.75))
                .fixedSize()
        case .op(let o):
            Text(o.symbol)
                .font(.system(size: 17, weight: .bold, design: .rounded))
                .foregroundStyle(.black)
                .frame(width: 26, height: 26)
                .background(Circle().fill(CalcStyle.accent))
                .shadow(color: CalcStyle.accent.opacity(0.5), radius: 6)
        }
    }
}

private struct CurrentNumberView: View {
    let text: String
    let placeholder: Bool
    let focused: Bool

    var body: some View {
        HStack(spacing: 2) {
            Text(placeholder ? "0" : text)
                .font(.system(size: 26, weight: .bold, design: .rounded))
                .foregroundStyle(placeholder ? .white.opacity(0.25) : .white)
                .contentTransition(.numericText())
                .animation(CalcStyle.spring, value: text)
                .fixedSize()
            if focused { Caret() }
        }
    }
}

private struct Caret: View {
    var body: some View {
        RoundedRectangle(cornerRadius: 1)
            .fill(CalcStyle.accent)
            .frame(width: 2, height: 24)
            .phaseAnimator([1.0, 0.15]) { content, phase in
                content.opacity(phase)
            } animation: { _ in .easeInOut(duration: 0.55) }
    }
}

private struct ResultView: View {
    let value: Double?
    let active: Bool

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 4) {
            Text("=")
                .font(.system(size: 18, weight: .semibold, design: .rounded))
                .foregroundStyle(CalcStyle.accent.opacity(0.8))
            Text(value.map(Calculator.format) ?? "—")
                .font(.system(size: 30, weight: .heavy, design: .rounded))
                .foregroundStyle(CalcStyle.accent)
                .contentTransition(.numericText(value: value ?? 0))
                .lineLimit(1)
                .minimumScaleFactor(0.5)
        }
        .opacity(active && value != nil ? 1 : 0.3)
        .scaleEffect(active && value != nil ? 1 : 0.92, anchor: .trailing)
        .animation(CalcStyle.spring, value: value)
        .animation(CalcStyle.spring, value: active)
        .fixedSize(horizontal: true, vertical: false)
    }
}

private struct HistoryChip: View {
    let entry: CalcEntry
    let copied: Bool
    let onCopy: () -> Void
    let onRemove: () -> Void

    var body: some View {
        HStack(spacing: 6) {
            Button(action: onCopy) {
                HStack(spacing: 5) {
                    Text(entry.expression)
                        .foregroundStyle(.white.opacity(0.5))
                    Text("= \(entry.result)")
                        .foregroundStyle(copied ? .black : .white)
                    if copied {
                        Image(systemName: "checkmark").foregroundStyle(.black)
                    }
                }
                .font(.system(size: 11, weight: .semibold, design: .rounded))
                .lineLimit(1)
            }
            .buttonStyle(PressableStyle())
            .help("Clic para copiar · clic derecho para quitar")
        }
        .padding(.horizontal, 10)
        .frame(height: 24)
        .background(Capsule().fill(copied ? CalcStyle.accent : Color.white.opacity(0.1)))
        .contextMenu { Button("Quitar del historial", action: onRemove) }
        .animation(.easeOut(duration: 0.15), value: copied)
    }
}
