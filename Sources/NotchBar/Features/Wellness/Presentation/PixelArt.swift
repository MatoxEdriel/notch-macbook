import SwiftUI

enum PixelSprites {
    static let tomato = [
        "................",
        ".......gg.......",
        "....g..gg..g....",
        ".....gggggg.....",
        "...rrrggggrrr...",
        "..rrrrrggrrrrr..",
        ".rrwwrrrrrrrrrr.",
        ".rwwrrrrrrrrrrr.",
        ".rwrrrrrrrrrrrr.",
        ".rrrkrrrrrrkrrr.",
        ".rrrkrrrrrrkrrr.",
        ".rrrrrkrrkrrrrr.",
        "..rrrrrkkrrrrr..",
        "...rrrrrrrrrr...",
        ".....rrrrrr.....",
        "................",
    ]

    static let stretchUp = [
        "..s..........s..",
        "..s...hhhh...s..",
        "..s..hhhhhh..s..",
        "..s..hsssshh.s..",
        "..s..skssks..s..",
        "...s.ssssss.s...",
        "...ss.skks.ss...",
        "....ssttttss....",
        "......tttt......",
        "......tttt......",
        "......tttt......",
        "......pppp......",
        ".....pp..pp.....",
        ".....pp..pp.....",
        ".....pp..pp.....",
        "....kkk..kkk....",
    ]

    static let stretchSide = [
        "................",
        "......hhhh....ss",
        ".....hhhhhh..ss.",
        ".....hsssshhss..",
        ".....skssks.s...",
        ".....ssssss.s...",
        "......skks.ss...",
        "....ssttttss....",
        "...ss.tttt......",
        "..ss..tttt......",
        "..s...tttt......",
        "......pppp......",
        ".....pp..pp.....",
        "....pp....pp....",
        "....pp....pp....",
        "...kkk....kkk...",
    ]

    private static let bottleOutline = [
        "....kkkk....",
        "....kkkk....",
        "....o..o....",
        "...o....o...",
        "..o......o..",
        ".o........o.",
        ".o........o.",
        ".o........o.",
        ".o........o.",
        ".o........o.",
        ".o........o.",
        ".o........o.",
        ".o........o.",
        ".o........o.",
        ".o........o.",
        "..oooooooo..",
    ]

    static func bottle(fill: Double) -> [String] {
        let rows = 3...14
        let level = Int((min(max(fill, 0), 1) * Double(rows.count)).rounded())
        let surface = rows.upperBound - level + 1
        return bottleOutline.enumerated().map { y, line in
            guard level > 0, rows.contains(y), y >= surface else { return line }
            var chars = Array(line)
            guard let left = chars.firstIndex(of: "o"), let right = chars.lastIndex(of: "o") else { return line }
            for x in (left + 1)..<right { chars[x] = y == surface ? "w" : "a" }
            return String(chars)
        }
    }

    static let palette: [Character: Color] = [
        "r": Color(red: 0.92, green: 0.26, blue: 0.21),
        "g": Color(red: 0.30, green: 0.75, blue: 0.35),
        "a": Color(red: 0.16, green: 0.56, blue: 0.96),
        "w": Color(white: 0.92),
        "o": Color(white: 0.62),
        "k": Color(white: 0.35),
        "s": Color(red: 0.96, green: 0.76, blue: 0.60),
        "h": Color(red: 0.45, green: 0.27, blue: 0.16),
        "t": Color(red: 0.55, green: 0.40, blue: 0.95),
        "p": Color(red: 0.25, green: 0.35, blue: 0.65),
    ]

    static let goalWater = Color(red: 0.20, green: 0.85, blue: 0.75)
}

struct PixelArt: View {
    let rows: [String]
    var overrides: [Character: Color] = [:]

    var body: some View {
        Canvas { context, size in
            let columns = rows.first?.count ?? 0
            guard columns > 0 else { return }
            let side = min(size.width / CGFloat(columns), size.height / CGFloat(rows.count))
            let origin = CGPoint(x: (size.width - side * CGFloat(columns)) / 2,
                                 y: (size.height - side * CGFloat(rows.count)) / 2)
            for (y, line) in rows.enumerated() {
                for (x, key) in line.enumerated() {
                    guard let color = overrides[key] ?? PixelSprites.palette[key] else { continue }
                    let cell = CGRect(x: origin.x + CGFloat(x) * side, y: origin.y + CGFloat(y) * side,
                                      width: side + 0.5, height: side + 0.5)
                    context.fill(Path(cell), with: .color(color))
                }
            }
        }
    }
}
