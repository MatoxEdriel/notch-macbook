import Foundation

@MainActor
final class DockerManager: ObservableObject {
    @Published private(set) var containers: [DockerContainer] = []
    @Published private(set) var dockerAvailable = true

    private var timer: Timer?
    private let work = DispatchQueue(label: "notchbar.docker", qos: .utility)
    private var inFlight = false

    private let repository: DockerRepository

    init(repository: DockerRepository = DockerCLIRepository()) {
        self.repository = repository
    }

    func setWatching(_ on: Bool) {
        if on {
            guard timer == nil else { return }
            refresh()
            timer = Timer.scheduledTimer(withTimeInterval: 4, repeats: true) { [weak self] _ in
                Task { @MainActor in self?.refresh() }
            }
        } else {
            timer?.invalidate()
            timer = nil
        }
    }

    func refresh() {
        guard !inFlight else { return }
        inFlight = true
        let repository = repository
        work.async { [weak self] in
            let result = repository.runningContainers()
            DispatchQueue.main.async {
                guard let self else { return }
                self.inFlight = false
                switch result {
                case .some(let list):
                    self.dockerAvailable = true
                    if list != self.containers { self.containers = list }
                case .none:
                    self.dockerAvailable = false
                    if !self.containers.isEmpty { self.containers = [] }
                }
            }
        }
    }
}
