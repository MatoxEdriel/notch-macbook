import Foundation

final class ScriptRunner: @unchecked Sendable {
    static let fieldSeparator = "\u{1F}"
    static let recordSeparator = "\u{1E}"

    private let queue = DispatchQueue(label: "notchbar.applescript", qos: .userInitiated)
    private let process = OSAScriptProcess()

    func command(_ source: String) {
        queue.async { _ = self.process.run(source) }
    }

    func fetch(_ sources: [PlayerSource], completion: @escaping @Sendable ([TrackSnapshot]) -> Void) {
        queue.async {
            let snaps = sources.compactMap { src -> TrackSnapshot? in
                if src.isBrowser {
                    guard let out = self.process.run(YouTubeBridge.stateScript(for: src)) else { return nil }
                    return YouTubeBridge.parse(out, source: src)
                }
                guard let out = self.process.run(Self.stateScript(for: src)) else { return nil }
                return Self.parseState(out, source: src)
            }
            completion(snaps)
        }
    }

    func fetchMusicArtwork(completion: @escaping @Sendable (Data?) -> Void) {
        queue.async {
            let script = """
            tell application "Music"
                try
                    return raw data of artwork 1 of current track
                on error
                    return ""
                end try
            end tell
            """
            completion(self.process.run(script).flatMap(Self.parseArtwork))
        }
    }

    private static func stateScript(for src: PlayerSource) -> String {
        let durationExpr = src == .spotify ? "(duration of t) / 1000" : "duration of t"
        let artworkExpr = src == .spotify ? "artwork url of t" : "\"\""
        return """
        tell application "\(src.rawValue)"
            try
                if player state is stopped then return "stopped"
                set t to current track
                if player state is playing then
                    set s to "playing"
                else
                    set s to "paused"
                end if
                set f to character id 31
                return s & f & (name of t) & f & (artist of t) & f & (album of t) & f & ((\(durationExpr)) as text) & f & ((player position) as text) & f & (\(artworkExpr))
            on error
                return "stopped"
            end try
        end tell
        """
    }

    static func parseState(_ output: String, source: PlayerSource) -> TrackSnapshot? {
        let f = output.components(separatedBy: fieldSeparator)
        guard f.count >= 6, f[0] != "stopped", !f[1].isEmpty else { return nil }
        let number: (String) -> Double = { Double($0.replacingOccurrences(of: ",", with: ".")) ?? 0 }
        let art = f.count >= 7 ? f[6] : ""
        return TrackSnapshot(
            source: source,
            isPlaying: f[0] == "playing",
            title: f[1],
            artist: f[2],
            album: f[3],
            duration: number(f[4]),
            position: number(f[5]),
            artworkURL: art.isEmpty ? nil : art)
    }

    static func parseArtwork(_ output: String) -> Data? {
        guard output.hasPrefix("«data "), output.hasSuffix("»") else { return nil }
        let hex = Array(output.dropFirst(6 + 4).dropLast())
        guard !hex.isEmpty, hex.count % 2 == 0 else { return nil }
        var data = Data(capacity: hex.count / 2)
        var i = 0
        while i < hex.count {
            guard let byte = UInt8(String(hex[i...i + 1]), radix: 16) else { return nil }
            data.append(byte)
            i += 2
        }
        return data
    }
}
