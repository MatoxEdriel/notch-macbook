import AppKit
import SwiftUI

@MainActor
final class MusicManager: ObservableObject {
    @Published private(set) var source: PlayerSource?
    @Published private(set) var title = ""
    @Published private(set) var artist = ""
    @Published private(set) var album = ""
    @Published private(set) var isPlaying = false
    @Published private(set) var duration: Double = 0
    @Published private(set) var artwork: NSImage?
    @Published private(set) var accentColor: Color = .white
    @Published private(set) var backgroundTint: Color = .black
    @Published var scrubPosition: Double?

    private let repository: PlayerRepository
    private var snapshots: [PlayerSource: TrackSnapshot] = [:]
    private var position: Double = 0
    private var positionDate = Date()
    private var trackKey = ""
    private var videoID: String?
    private var running = false
    private var liveUpdates = false
    private var liveTimer: Timer?

    private static let notifications: [(String, PlayerSource)] = [
        ("com.apple.Music.playerInfo", .music),
        ("com.spotify.client.PlaybackStateChanged", .spotify),
    ]

    init(repository: PlayerRepository = AppleScriptPlayerRepository()) {
        self.repository = repository
    }

    var hasTrack: Bool { !title.isEmpty }

    func start() {
        guard !running else { return }
        running = true
        let dnc = DistributedNotificationCenter.default()
        for (name, _) in Self.notifications {
            dnc.addObserver(self, selector: #selector(distributedPlayerChanged(_:)), name: .init(name), object: nil)
        }
        let wnc = NSWorkspace.shared.notificationCenter
        wnc.addObserver(self, selector: #selector(appLaunched(_:)), name: NSWorkspace.didLaunchApplicationNotification, object: nil)
        wnc.addObserver(self, selector: #selector(appQuit(_:)), name: NSWorkspace.didTerminateApplicationNotification, object: nil)
        refresh(PlayerSource.musicApps)
        if liveUpdates { startLiveTimer() }
    }

    func stop() {
        guard running else { return }
        running = false
        DistributedNotificationCenter.default().removeObserver(self)
        NSWorkspace.shared.notificationCenter.removeObserver(self)
        stopLiveTimer()
        snapshots.removeAll()
        apply(nil)
    }

    func setLiveUpdates(_ on: Bool) {
        guard on != liveUpdates else { return }
        liveUpdates = on
        guard running else { return }
        if on {
            refresh(PlayerSource.allCases)
            startLiveTimer()
        } else {
            stopLiveTimer()
            PlayerSource.browsers.forEach { snapshots[$0] = nil }
            recompute()
        }
    }

    func playerDidChange(_ source: PlayerSource) {
        refresh([source])
    }

    func playerDidQuit(_ source: PlayerSource) {
        guard snapshots.removeValue(forKey: source) != nil else { return }
        recompute()
    }

    @objc private func distributedPlayerChanged(_ note: Notification) {
        guard let source = Self.notifications.first(where: { $0.0 == note.name.rawValue })?.1 else { return }
        playerDidChange(source)
    }

    @objc private func appLaunched(_ note: Notification) {
        guard let source = Self.source(of: note), !source.isBrowser || liveUpdates else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in self?.refresh([source]) }
    }

    @objc private func appQuit(_ note: Notification) {
        guard let source = Self.source(of: note) else { return }
        playerDidQuit(source)
    }

    private static func source(of note: Notification) -> PlayerSource? {
        let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
        return PlayerSource.allCases.first { $0.bundleID == app?.bundleIdentifier }
    }

    private func startLiveTimer() {
        guard liveTimer == nil else { return }
        let t = Timer(timeInterval: 2, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.refresh(PlayerSource.browsers) }
        }
        t.tolerance = 0.5
        RunLoop.main.add(t, forMode: .common)
        liveTimer = t
    }

    private func stopLiveTimer() {
        liveTimer?.invalidate()
        liveTimer = nil
    }

    private func refresh(_ sources: [PlayerSource]) {
        guard running else { return }
        let allowed = sources.filter { !$0.isBrowser || liveUpdates }
        let open = Set(repository.runningSources())
        let targets = allowed.filter(open.contains)
        for s in allowed where !open.contains(s) { snapshots[s] = nil }
        guard !targets.isEmpty else { recompute(); return }
        repository.fetch(targets) { [weak self] snaps in
            let owner = self
            let update: @MainActor @Sendable () -> Void = {
                guard let self = owner, self.running else { return }
                for s in targets { self.snapshots[s] = nil }
                for snap in snaps where !snap.source.isBrowser || self.liveUpdates { self.snapshots[snap.source] = snap }
                self.recompute()
            }
            if Thread.isMainThread {
                MainActor.assumeIsolated { update() }
            } else {
                DispatchQueue.main.async { update() }
            }
        }
    }

    private func recompute() {
        let all = PlayerSource.allCases.compactMap { snapshots[$0] }
        apply(all.first(where: \.isPlaying) ?? all.first(where: { $0.source == source }) ?? all.first)
    }

    private func apply(_ s: TrackSnapshot?) {
        guard let s else {
            if hasTrack {
                source = nil; title = ""; artist = ""; album = ""
                isPlaying = false; duration = 0; artwork = nil; trackKey = ""; videoID = nil
                accentColor = .white
                backgroundTint = .black
            }
            return
        }
        if source != s.source { source = s.source }
        videoID = s.videoID
        if title != s.title { title = s.title }
        if artist != s.artist { artist = s.artist }
        if album != s.album { album = s.album }
        if isPlaying != s.isPlaying { isPlaying = s.isPlaying }
        if duration != s.duration { duration = s.duration }
        position = s.position
        positionDate = Date()

        if s.key != trackKey {
            trackKey = s.key
            loadArtwork(for: s)
        }
    }

    private func loadArtwork(for s: TrackSnapshot) {
        let key = s.key
        repository.artwork(for: s) { [weak self] data in
            let palette = data.flatMap(ArtworkPalette.extract(from:))
            DispatchQueue.main.async {
                guard let self, self.trackKey == key else { return }
                self.artwork = data.flatMap(NSImage.init(data:))
                self.accentColor = palette?.accent ?? .white
                self.backgroundTint = palette?.background ?? .black
            }
        }
    }

    func elapsed(at date: Date) -> Double {
        let p = position + (isPlaying ? date.timeIntervalSince(positionDate) : 0)
        return min(max(p, 0), duration > 0 ? duration : p)
    }

    func playPause() {
        send(.playPause)
        position = elapsed(at: Date()); positionDate = Date()
        isPlaying.toggle()
    }

    func next() { send(.next) }
    func previous() { send(.previous) }

    func seek(to seconds: Double) {
        position = seconds; positionDate = Date()
        objectWillChange.send()
        send(.seek(seconds))
    }

    func appURL(for source: PlayerSource) -> URL? { repository.appURL(for: source) }

    func open(_ app: PlayerSource) { repository.open(app) }

    private func send(_ cmd: PlayerCommand) {
        guard let source else { return }
        repository.send(cmd, to: source, videoID: videoID)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self] in self?.refresh([source]) }
    }
}
