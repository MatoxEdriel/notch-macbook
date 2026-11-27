import Foundation

protocol DockerRepository: Sendable {
    func runningContainers() -> [DockerContainer]?
}
