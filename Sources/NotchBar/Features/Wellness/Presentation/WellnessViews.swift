import SwiftUI

private struct AnimatedSprite: View {
    let frames: [[String]]

    var body: some View {
        TimelineView(.periodic(from: .now, by: 0.6)) { context in
            let index = Int(context.date.timeIntervalSinceReferenceDate / 0.6) % frames.count
            PixelArt(rows: frames[index])
        }
    }
}

private struct SmallButton: View {
    let title: String
    var prominent = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(prominent ? .black : .white)
                .padding(.horizontal, 10)
                .frame(height: 22)
                .background(Capsule().fill(prominent ? Color.white : Color.white.opacity(0.12)))
                .contentShape(Capsule())
        }
        .buttonStyle(PressableStyle())
    }
}

struct WellnessPeekView: View {
    let alert: WellnessAlert
    let notchHeight: CGFloat

    private var frames: [[String]] {
        switch alert.kind {
        case .pomodoro: return [PixelSprites.tomato]
        case .reminders(let r) where r.contains(.stand): return [PixelSprites.stretchUp, PixelSprites.stretchSide]
        case .reminders: return [PixelSprites.bottle(fill: 0.35), PixelSprites.bottle(fill: 0.75)]
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            Color.clear.frame(height: notchHeight)
            HStack(spacing: 10) {
                AnimatedSprite(frames: frames).frame(width: 40, height: 40)
                VStack(alignment: .leading, spacing: 1) {
                    Text(alert.title).font(.system(size: 12, weight: .semibold)).foregroundStyle(.white)
                    Text(alert.detail).font(.system(size: 11)).foregroundStyle(.white.opacity(0.55))
                }
                .lineLimit(1)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 14)
            .frame(maxHeight: .infinity)
        }
    }
}

struct WellnessTabView: View {
    @ObservedObject var wellness: WellnessManager

    var body: some View {
        Group {
            if !wellness.pending.isEmpty {
                reminder
            } else if wellness.showsOptions {
                WellnessOptionsView(wellness: wellness) { wellness.showsOptions = false }
            } else {
                HStack(alignment: .center, spacing: 0) {
                    pomodoro.frame(maxWidth: .infinity, alignment: .leading)
                    water.frame(maxWidth: .infinity)
                    history.frame(maxWidth: .infinity, alignment: .trailing)
                }
            }
        }
        .frame(height: 116)
    }

    private var reminder: some View {
        let stand = wellness.pending.contains(.stand)
        let alert = WellnessAlert(kind: .reminders(wellness.pending))
        return HStack(spacing: 16) {
            AnimatedSprite(frames: stand
                           ? [PixelSprites.stretchUp, PixelSprites.stretchSide]
                           : [PixelSprites.bottle(fill: 0.35), PixelSprites.bottle(fill: 0.75)])
                .frame(width: 90, height: 90)
            VStack(alignment: .leading, spacing: 8) {
                Text(alert.title).font(.system(size: 15, weight: .semibold)).foregroundStyle(.white)
                Text(alert.detail).font(.system(size: 11)).foregroundStyle(.white.opacity(0.55))
                HStack(spacing: 8) {
                    SmallButton(title: "Hecho", prominent: true) { wellness.completePending() }
                    SmallButton(title: "En 10 min") { wellness.snoozePending() }
                }
            }
            Spacer(minLength: 0)
        }
    }

    private var phaseName: String {
        switch wellness.pomodoro.phase {
        case .work: return "TRABAJO"
        case .shortBreak: return "DESCANSO"
        case .longBreak: return "DESCANSO LARGO"
        }
    }

    private var pomodoro: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                PixelArt(rows: PixelSprites.tomato).frame(width: 18, height: 18)
                Text(phaseName).font(.system(size: 10, weight: .bold)).foregroundStyle(.white.opacity(0.6))
            }
            TimelineView(.periodic(from: .now, by: 0.5)) { context in
                let left = Int(wellness.pomodoro.remaining(now: context.date, config: wellness.config).rounded(.up))
                Text(String(format: "%02d:%02d", left / 60, left % 60))
                    .font(.system(size: 30, weight: .bold, design: .monospaced))
                    .foregroundStyle(.white)
            }
            HStack(spacing: 4) {
                ForEach(0..<Pomodoro.roundsPerCycle, id: \.self) { i in
                    Rectangle()
                        .fill(i < wellness.pomodoro.rounds ? Color(red: 0.92, green: 0.26, blue: 0.21) : Color.white.opacity(0.18))
                        .frame(width: 7, height: 7)
                }
            }
            HStack(spacing: 2) {
                ControlButton(symbol: wellness.pomodoro.isRunning ? "pause.fill" : "play.fill", size: 15) { wellness.toggle() }
                ControlButton(symbol: "forward.end.fill", size: 13) { wellness.skip() }
                ControlButton(symbol: "arrow.counterclockwise", size: 13) { wellness.reset() }
            }
        }
    }

    private var water: some View {
        let goal = wellness.config.goalGlasses
        let done = wellness.glasses >= goal
        return HStack(spacing: 12) {
            PixelArt(rows: PixelSprites.bottle(fill: Double(wellness.glasses) / Double(max(goal, 1))),
                     overrides: done ? ["a": PixelSprites.goalWater] : [:])
                .frame(width: 66, height: 96)
            VStack(spacing: 6) {
                Text("\(wellness.glasses) / \(goal)")
                    .font(.system(size: 18, weight: .bold, design: .monospaced)).foregroundStyle(.white)
                Text(done ? "¡Meta lograda!" : "vasos hoy")
                    .font(.system(size: 10)).foregroundStyle(done ? PixelSprites.goalWater : .white.opacity(0.5))
                SmallButton(title: "+ vaso", prominent: true) { wellness.addGlass() }
                SmallButton(title: "− vaso") { wellness.addGlass(-1) }
            }
        }
    }

    private var history: some View {
        let week = wellness.week
        return VStack(alignment: .trailing, spacing: 10) {
            Button { wellness.showsOptions = true } label: {
                Image(systemName: "slider.horizontal.3")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.6))
                    .frame(width: 26, height: 20)
                    .contentShape(Rectangle())
            }
            .buttonStyle(PressableStyle())
            .help("Opciones de bienestar")

            HStack(spacing: 4) {
                ForEach(Array(week.enumerated()), id: \.offset) { index, day in
                    VStack(spacing: 3) {
                        PixelArt(rows: PixelSprites.bottle(fill: day.progress),
                                 overrides: day.completed ? ["a": PixelSprites.goalWater] : [:])
                            .frame(width: 18, height: 24)
                            .opacity(day.glasses == 0 && index < 6 ? 0.35 : 1)
                        Text(weekdayLetter(daysAgo: 6 - index))
                            .font(.system(size: 9, weight: index == 6 ? .bold : .regular))
                            .foregroundStyle(.white.opacity(index == 6 ? 0.9 : 0.45))
                    }
                    .help("\(day.glasses) de \(day.goal) vasos")
                }
            }
            Text("\(week.filter(\.completed).count) de 7 días completos")
                .font(.system(size: 10)).foregroundStyle(.white.opacity(0.5))
        }
    }

    private func weekdayLetter(daysAgo: Int) -> String {
        let date = Calendar.current.date(byAdding: .day, value: -daysAgo, to: Date()) ?? Date()
        let letters = ["D", "L", "M", "X", "J", "V", "S"]
        return letters[Calendar.current.component(.weekday, from: date) - 1]
    }
}

private struct WellnessOptionsView: View {
    @ObservedObject var wellness: WellnessManager
    let close: () -> Void

    var body: some View {
        VStack(spacing: 6) {
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 24), GridItem(.flexible())], spacing: 6) {
                row("Moverte", \.standMinutes, [0, 30, 45, 60], unit: "min")
                row("Pomodoro", \.workMinutes, [15, 25, 45, 50], unit: "min")
                row("Aviso de agua", \.waterMinutes, [0, 30, 60, 90], unit: "min")
                row("Descanso", \.shortBreakMinutes, [3, 5, 10], unit: "min")
                row("Meta de agua", \.goalGlasses, [4, 6, 8, 10, 12], unit: "vasos")
                row("Descanso largo", \.longBreakMinutes, [15, 20, 30], unit: "min")
            }
            HStack(spacing: 8) {
                SmallButton(title: "Probar aviso") { close(); wellness.previewAlert() }
                SmallButton(title: "Listo", prominent: true, action: close)
            }
            .padding(.top, 4)
        }
    }

    private func row(_ title: String, _ key: WritableKeyPath<WellnessConfig, Int>, _ values: [Int], unit: String) -> some View {
        let current = wellness.config[keyPath: key]
        return HStack {
            Text(title).font(.system(size: 11, weight: .semibold)).foregroundStyle(.white)
            Spacer()
            SmallButton(title: current == 0 ? "No" : "\(current) \(unit)") {
                let next = values.first { $0 > current } ?? values[0]
                wellness.update { $0[keyPath: key] = next }
            }
        }
    }
}
