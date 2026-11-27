import Foundation

enum PlayerSource: String, CaseIterable, Sendable {
    case music = "Music"
    case spotify = "Spotify"
    case safari = "Safari"
    case chrome = "Google Chrome"
    case arc = "Arc"
    case brave = "Brave Browser"
    case edge = "Microsoft Edge"

    var bundleID: String {
        switch self {
        case .music: return "com.apple.Music"
        case .spotify: return "com.spotify.client"
        case .safari: return "com.apple.Safari"
        case .chrome: return "com.google.Chrome"
        case .arc: return "company.thebrowser.Browser"
        case .brave: return "com.brave.Browser"
        case .edge: return "com.microsoft.edgemac"
        }
    }

    var isBrowser: Bool { self != .music && self != .spotify }

    static let musicApps: [PlayerSource] = [.music, .spotify]

    static var browsers: [PlayerSource] { allCases.filter(\.isBrowser) }
}

enum PlayerCommand: Sendable {
    case playPause, next, previous
    case seek(Double)

    var appleScript: String {
        switch self {
        case .playPause: return "playpause"
        case .next: return "next track"
        case .previous: return "previous track"
        case .seek(let s): return "set player position to \(Int(s))"
        }
    }
}

struct TrackSnapshot: Sendable, Equatable {
    var source: PlayerSource
    var isPlaying: Bool
    var title: String
    var artist: String
    var album: String
    var duration: Double
    var position: Double
    var artworkURL: String?
    var videoID: String? = nil

    var key: String { "\(source.rawValue)|\(title)|\(artist)|\(album)" }
}
