import Foundation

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
