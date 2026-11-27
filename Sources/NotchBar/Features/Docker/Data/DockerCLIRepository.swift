import Foundation

struct DockerCLIRepository: DockerRepository {
    private static let candidates = [
        "/usr/local/bin/docker",
        "/opt/homebrew/bin/docker",
        "/Applications/Docker.app/Contents/Resources/bin/docker",
    ]

    func runningContainers() -> [DockerContainer]? {
        guard let bin = Self.candidates.first(where: { FileManager.default.isExecutableFile(atPath: $0) }) else { return nil }
        let p = Process()
        p.executableURL = URL(fileURLWithPath: bin)
        p.arguments = ["ps", "--format", "{{.ID}}\t{{.Image}}\t{{.Names}}\t{{.Status}}"]
        let out = Pipe()
        p.standardOutput = out
        p.standardError = FileHandle.nullDevice
        do { try p.run() } catch { return nil }
        let data = out.fileHandleForReading.readDataToEndOfFile()
        p.waitUntilExit()
        guard p.terminationStatus == 0 else { return nil }
        return Self.parse(String(decoding: data, as: UTF8.self))
    }

    static func parse(_ output: String) -> [DockerContainer] {
        output.split(separator: "\n").compactMap { line in
            let f = line.split(separator: "\t", omittingEmptySubsequences: false).map(String.init)
            guard f.count >= 4 else { return nil }
            return DockerContainer(id: f[0], image: f[1], name: f[2], status: f[3])
        }
    }
}
