import Testing
import Foundation
@testable import NotchBar

final class FakePlayerRepository: PlayerRepository, @unchecked Sendable {
    var running: [PlayerSource] = []
    var tracks: [PlayerSource: TrackSnapshot] = [:]
    private(set) var fetches: [[PlayerSource]] = []
    private(set) var commands: [(PlayerCommand, PlayerSource)] = []

    func runningSources() -> [PlayerSource] { running }

    func fetch(_ sources: [PlayerSource], completion: @escaping @Sendable ([TrackSnapshot]) -> Void) {
        fetches.append(sources)
        completion(sources.compactMap { tracks[$0] })
    }

    func send(_ command: PlayerCommand, to source: PlayerSource, videoID: String?) {
        commands.append((command, source))
    }

    func artwork(for snapshot: TrackSnapshot, completion: @escaping @Sendable (Data?) -> Void) { completion(nil) }
    func appURL(for source: PlayerSource) -> URL? { nil }
    func open(_ source: PlayerSource) {}
}

func track(_ source: PlayerSource, _ title: String, playing: Bool) -> TrackSnapshot {
    TrackSnapshot(source: source, isPlaying: playing, title: title, artist: "", album: "",
                  duration: 100, position: 0, artworkURL: nil)
}

@MainActor
struct MusicManagerTests {
    @Test func startOnlyAsksNativePlayersNeverBrowsers() {
        let repo = FakePlayerRepository()
        repo.running = [.spotify, .brave, .safari]
        let music = MusicManager(repository: repo)
        music.start()
        #expect(repo.fetches == [[.spotify]])
        music.stop()
    }

    @Test func noPollingWhileIdle() async throws {
        let repo = FakePlayerRepository()
        repo.running = [.spotify]
        repo.tracks[.spotify] = track(.spotify, "Song", playing: true)
        let music = MusicManager(repository: repo)
        music.start()
        try await Task.sleep(for: .seconds(5))
        #expect(repo.fetches.count == 1)
        music.stop()
    }

    @Test func playerNotificationOnlyAsksThatPlayer() {
        let repo = FakePlayerRepository()
        repo.running = [.music, .spotify]
        let music = MusicManager(repository: repo)
        music.start()
        music.playerDidChange(.music)
        #expect(repo.fetches.last == [.music])
        music.stop()
    }

    @Test func browsersOnlyWhileLiveUpdatesAreOn() {
        let repo = FakePlayerRepository()
        repo.running = [.brave]
        repo.tracks[.brave] = track(.brave, "Video", playing: true)
        let music = MusicManager(repository: repo)
        music.start()
        #expect(!music.hasTrack)
        music.setLiveUpdates(true)
        #expect(repo.fetches.last == [.brave])
        #expect(music.title == "Video")
        music.setLiveUpdates(false)
        #expect(!music.hasTrack)
        music.stop()
    }

    @Test func liveUpdatesAlsoResyncNativePlayers() {
        let repo = FakePlayerRepository()
        repo.running = [.spotify, .safari]
        let music = MusicManager(repository: repo)
        music.start()
        music.setLiveUpdates(true)
        #expect(repo.fetches.last == [.spotify, .safari])
        music.stop()
    }

    @Test func playingTrackWinsOverPaused() {
        let repo = FakePlayerRepository()
        repo.running = [.music, .spotify]
        repo.tracks[.music] = track(.music, "Paused", playing: false)
        repo.tracks[.spotify] = track(.spotify, "Playing", playing: true)
        let music = MusicManager(repository: repo)
        music.start()
        #expect(music.title == "Playing")
        music.stop()
    }

    @Test func quittingPlayerClearsItsTrack() {
        let repo = FakePlayerRepository()
        repo.running = [.spotify]
        repo.tracks[.spotify] = track(.spotify, "Song", playing: true)
        let music = MusicManager(repository: repo)
        music.start()
        #expect(music.hasTrack)
        repo.running = []
        music.playerDidQuit(.spotify)
        #expect(!music.hasTrack)
        music.stop()
    }

    @Test func commandsGoToCurrentSource() {
        let repo = FakePlayerRepository()
        repo.running = [.spotify]
        repo.tracks[.spotify] = track(.spotify, "Song", playing: true)
        let music = MusicManager(repository: repo)
        music.start()
        music.next()
        #expect(repo.commands.count == 1)
        #expect(repo.commands.first?.1 == .spotify)
        music.stop()
    }
}
