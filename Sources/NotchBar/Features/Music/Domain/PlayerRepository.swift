import Foundation

protocol PlayerRepository: AnyObject, Sendable {
    func runningSources() -> [PlayerSource]
    func fetch(_ sources: [PlayerSource], completion: @escaping @Sendable ([TrackSnapshot]) -> Void)
    func send(_ command: PlayerCommand, to source: PlayerSource, videoID: String?)
    func artwork(for snapshot: TrackSnapshot, completion: @escaping @Sendable (Data?) -> Void)
    func appURL(for source: PlayerSource) -> URL?
    func open(_ source: PlayerSource)
}
