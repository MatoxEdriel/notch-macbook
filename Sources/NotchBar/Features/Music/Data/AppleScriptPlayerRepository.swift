import AppKit

final class AppleScriptPlayerRepository: PlayerRepository, @unchecked Sendable {
    private let runner = ScriptRunner()

    func runningSources() -> [PlayerSource] {
        PlayerSource.allCases.filter {
            !NSRunningApplication.runningApplications(withBundleIdentifier: $0.bundleID).isEmpty
        }
    }

    func fetch(_ sources: [PlayerSource], completion: @escaping @Sendable ([TrackSnapshot]) -> Void) {
        runner.fetch(sources, completion: completion)
    }

    func send(_ command: PlayerCommand, to source: PlayerSource, videoID: String?) {
        if source.isBrowser {
            guard let videoID, let script = YouTubeBridge.commandScript(command, videoID: videoID, in: source) else { return }
            runner.command(script)
        } else {
            runner.command("tell application \"\(source.rawValue)\" to \(command.appleScript)")
        }
    }

    func artwork(for snapshot: TrackSnapshot, completion: @escaping @Sendable (Data?) -> Void) {
        if snapshot.source == .music {
            runner.fetchMusicArtwork(completion: completion)
            return
        }
        guard let str = snapshot.artworkURL, let url = URL(string: str) else { completion(nil); return }
        URLSession.shared.dataTask(with: url) { data, _, _ in completion(data) }.resume()
    }

    func appURL(for source: PlayerSource) -> URL? {
        NSWorkspace.shared.urlForApplication(withBundleIdentifier: source.bundleID)
    }

    func open(_ source: PlayerSource) {
        guard let url = appURL(for: source) else { return }
        NSWorkspace.shared.openApplication(at: url, configuration: .init())
    }
}
