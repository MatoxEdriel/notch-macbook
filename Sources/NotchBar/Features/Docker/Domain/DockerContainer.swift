import Foundation

struct DockerContainer: Identifiable, Equatable {
    let id: String
    let image: String
    let name: String
    let status: String
}
