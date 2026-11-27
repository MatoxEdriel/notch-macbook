import AppKit
import SwiftUI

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
