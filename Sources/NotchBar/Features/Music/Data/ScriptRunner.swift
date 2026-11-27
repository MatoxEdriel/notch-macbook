import AppKit
import ImageIO
import SwiftUI

final class ScriptRunner: @unchecked Sendable {
    private let queue = DispatchQueue(label: "notchbar.applescript", qos: .userInitiated)
    private var cache: [String: NSAppleScript] = [:]

    private func execute(_ source: String, cached: Bool) -> NSAppleEventDescriptor? {
        let script: NSAppleScript?
        if cached {
            if let s = cache[source] { script = s } else {
                script = NSAppleScript(source: source)
                cache[source] = script
            }
        } else {
            script = NSAppleScript(source: source)
        }
        var error: NSDictionary?
        let result = script?.executeAndReturnError(&error)
        return error == nil ? result : nil
    }

    func command(_ source: String) {
        queue.async { _ = self.execute(source, cached: false) }
    }

    func fetch(_ sources: [PlayerSource], completion: @escaping @Sendable ([TrackSnapshot]) -> Void) {
        queue.async {
            let snaps = sources.compactMap { src -> TrackSnapshot? in
                if src.isBrowser {
                    guard let d = self.execute(YouTubeBridge.stateScript(for: src), cached: true) else { return nil }
                    return YouTubeBridge.parse(d, source: src)
                }
                guard let d = self.execute(Self.stateScript(for: src), cached: true) else { return nil }
                return Self.parse(d, source: src)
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
            let d = self.execute(script, cached: true)
            completion(d?.descriptorType == typeUnicodeText ? nil : d?.data)
        }
    }

    private static func stateScript(for src: PlayerSource) -> String {
        let durationExpr = src == .spotify ? "(duration of t) / 1000" : "duration of t"
        let artworkExpr = src == .spotify ? "artwork url of t" : "\"\""
        return """
        tell application "\(src.rawValue)"
            try
                if player state is stopped then return {"stopped"}
                set t to current track
                if player state is playing then
                    set s to "playing"
                else
                    set s to "paused"
                end if
                return {s, name of t, artist of t, album of t, \(durationExpr), player position, \(artworkExpr)}
            on error
                return {"stopped"}
            end try
        end tell
        """
    }

    private static func parse(_ d: NSAppleEventDescriptor, source: PlayerSource) -> TrackSnapshot? {
        guard d.numberOfItems >= 6, let state = d.atIndex(1)?.stringValue, state != "stopped" else { return nil }
        let title = d.atIndex(2)?.stringValue ?? ""
        guard !title.isEmpty else { return nil }
        let art = d.numberOfItems >= 7 ? d.atIndex(7)?.stringValue : nil
        return TrackSnapshot(
            source: source,
            isPlaying: state == "playing",
            title: title,
            artist: d.atIndex(3)?.stringValue ?? "",
            album: d.atIndex(4)?.stringValue ?? "",
            duration: d.atIndex(5)?.doubleValue ?? 0,
            position: d.atIndex(6)?.doubleValue ?? 0,
            artworkURL: (art?.isEmpty ?? true) ? nil : art)
    }
}
