import SwiftUI

struct DockerTabView: View {
    @ObservedObject var docker: DockerManager

    var body: some View {
        HStack(spacing: 20) {
            PixelWhale(active: !docker.containers.isEmpty)

            if docker.containers.isEmpty {
                VStack(alignment: .leading, spacing: 3) {
                    Text(docker.dockerAvailable ? "0 corriendo" : "docker apagado")
                        .font(.system(size: 14, weight: .semibold, design: .monospaced))
                        .foregroundStyle(.white)
                    Text(docker.dockerAvailable ? "nada activo" : "abre Docker Desktop")
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundStyle(.white.opacity(0.45))
                }
                Spacer()
            } else {
                VStack(alignment: .leading, spacing: 6) {
                    Text("\(docker.containers.count) corriendo")
                        .font(.system(size: 11, weight: .medium, design: .monospaced))
                        .foregroundStyle(.white.opacity(0.45))
                    ScrollView(.vertical, showsIndicators: false) {
                        VStack(alignment: .leading, spacing: 7) {
                            ForEach(docker.containers) { c in
                                HStack(spacing: 8) {
                                    Rectangle().fill(Color.green).frame(width: 6, height: 6)
                                    Text(c.image)
                                        .font(.system(size: 14, weight: .semibold, design: .monospaced))
                                        .foregroundStyle(.white)
                                        .lineLimit(1)
                                    Spacer(minLength: 6)
                                    Text(c.status)
                                        .font(.system(size: 11, design: .monospaced))
                                        .foregroundStyle(.white.opacity(0.45))
                                        .lineLimit(1)
                                }
                            }
                        }
                    }
                    .frame(maxHeight: 80)
                }
            }
        }
        .padding(.top, 10)
        .frame(maxHeight: .infinity, alignment: .top)
    }
}

struct PixelWhale: View {
    var active: Bool
    var pixel: CGFloat = 2

    private static let art: [String] = [
        "...........................######.......................",
        "...........................######.......................",
        "...........................######.......................",
        "...........................######.......................",
        "...........................######.......................",
        "...........................######.......................",
        "........................................................",
        "............#######.######.######.......................",
        "............#######.######.######.......................",
        "............#######.######.######.............##........",
        "............#######.######.######............#####......",
        "............#######.######.######............#####......",
        ".............................................######.....",
        "............................................#######.....",
        ".....######.#######.######.######..#####....########....",
        ".....######.#######.######.######..#####....############",
        ".....######.#######.######.######..#####.....###########",
        ".....######.#######.######.######..#####.....###########",
        ".....######.#######.######.######..#####.....###########",
        ".............................................###########",
        "..######################################################",
        "########################################################",
        "#####################################################...",
        "##################################################......",
        "##################################################......",
        "#################################################.......",
        "#################################################.......",
        "################################################........",
        ".###############################################........",
        ".##############################################.........",
        ".##############################################.........",
        ".#############################################..........",
        "..###########################################...........",
        "..##########################################............",
        "...########################################.............",
        "...#######################################..............",
        "....#####################################...............",
        ".....###################################................",
        "......################################..................",
        ".......##############################...................",
        "........##########################......................",
        "...........#####################........................",
        "...............###########..............................",
    ]

    private static let runs: [(row: Int, start: Int, len: Int)] = {
        var out: [(Int, Int, Int)] = []
        for (y, line) in art.enumerated() {
            let chars = Array(line)
            var x = 0
            while x < chars.count {
                if chars[x] == "#" {
                    var e = x
                    while e < chars.count && chars[e] == "#" { e += 1 }
                    out.append((y, x, e - x))
                    x = e
                } else { x += 1 }
            }
        }
        return out
    }()

    var body: some View {
        let rows = Self.art.count, cols = Self.art[0].count
        let colors: [Color] = active
            ? [Color(red: 0.55, green: 0.88, blue: 1.0), Color(red: 0.14, green: 0.58, blue: 0.95), Color(red: 0.05, green: 0.25, blue: 0.75)]
            : [Color.white.opacity(0.45), Color.white.opacity(0.2)]
        Canvas { ctx, size in
            var path = Path()
            for r in Self.runs {
                path.addRect(CGRect(x: CGFloat(r.start) * pixel, y: CGFloat(r.row) * pixel,
                                    width: CGFloat(r.len) * pixel, height: pixel + 0.4))
            }
            ctx.fill(path, with: .linearGradient(Gradient(colors: colors),
                                                 startPoint: .zero, endPoint: CGPoint(x: size.width * 0.35, y: size.height)))
        }
        .frame(width: CGFloat(cols) * pixel, height: CGFloat(rows) * pixel)
        .shadow(color: active ? Color(red: 0.14, green: 0.58, blue: 0.95).opacity(0.45) : .clear, radius: 10)
    }
}
