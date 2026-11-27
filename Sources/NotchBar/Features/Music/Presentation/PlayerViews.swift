import SwiftUI

struct PlayerView: View {
    @ObservedObject var music: MusicManager

    var body: some View {
        HStack(spacing: 16) {
            ArtworkView(image: music.artwork, size: 104, radius: 16)
                .shadow(color: music.accentColor.opacity(0.45), radius: 12)
                .scaleEffect(music.isPlaying ? 1 : 0.92)
                .animation(.spring(response: 0.35, dampingFraction: 0.7), value: music.isPlaying)

            VStack(alignment: .leading, spacing: 6) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(music.title)
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(.white)
                        Text(music.artist)
                            .font(.system(size: 13))
                            .foregroundStyle(.white.opacity(0.6))
                    }
                    .lineLimit(1)
                    Spacer()
                    Visualizer(isPlaying: music.isPlaying, color: music.accentColor, height: 16)
                }
                Spacer(minLength: 0)
                ProgressBarView(music: music)
                HStack(spacing: 34) {
                    ControlButton(symbol: "backward.fill", size: 16) { music.previous() }
                    ControlButton(symbol: music.isPlaying ? "pause.fill" : "play.fill", size: 24) { music.playPause() }
                    ControlButton(symbol: "forward.fill", size: 16) { music.next() }
                }
                .frame(maxWidth: .infinity)
            }
            .frame(height: 104)
        }
    }
}

struct IdleView: View {
    @ObservedObject var music: MusicManager

    var body: some View {
        HStack(spacing: 14) {
            ArtworkView(image: nil, size: 64, radius: 14)
            VStack(alignment: .leading, spacing: 3) {
                Text("Nada en reproducción")
                    .font(.system(size: 15, weight: .semibold)).foregroundStyle(.white)
                Text("Pon música o un video de YouTube")
                    .font(.system(size: 12)).foregroundStyle(.white.opacity(0.55))
            }
            Spacer()
            ForEach(PlayerSource.musicApps, id: \.self) { src in
                if let url = music.appURL(for: src) {
                    Button { music.open(src) } label: {
                        Image(nsImage: NSWorkspace.shared.icon(forFile: url.path))
                            .resizable().frame(width: 40, height: 40)
                    }
                    .buttonStyle(PressableStyle())
                    .help("Abrir \(src.rawValue)")
                }
            }
        }
        .padding(.top, 14)
    }
}

struct ProgressBarView: View {
    @ObservedObject var music: MusicManager

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { ctx in
            let current = music.scrubPosition ?? music.elapsed(at: ctx.date)
            let frac = music.duration > 0 ? min(max(current / music.duration, 0), 1) : 0
            VStack(spacing: 3) {
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.white.opacity(0.18))
                        Capsule().fill(music.accentColor)
                            .frame(width: max(5, geo.size.width * frac))
                    }
                    .contentShape(Rectangle())
                    .gesture(DragGesture(minimumDistance: 0)
                        .onChanged { v in
                            music.scrubPosition = clamp(v.location.x / geo.size.width) * music.duration
                        }
                        .onEnded { v in
                            music.seek(to: clamp(v.location.x / geo.size.width) * music.duration)
                            music.scrubPosition = nil
                        })
                }
                .frame(height: music.scrubPosition == nil ? 5 : 7)
                .animation(.easeOut(duration: 0.15), value: music.scrubPosition == nil)

                HStack {
                    Text(format(current))
                    Spacer()
                    Text("-" + format(max(music.duration - current, 0)))
                }
                .font(.system(size: 10, weight: .medium).monospacedDigit())
                .foregroundStyle(.white.opacity(0.5))
            }
        }
    }

    private func clamp(_ x: Double) -> Double { min(max(x, 0), 1) }

    private func format(_ s: Double) -> String {
        guard s.isFinite else { return "0:00" }
        let total = Int(s)
        return String(format: "%d:%02d", total / 60, total % 60)
    }
}
