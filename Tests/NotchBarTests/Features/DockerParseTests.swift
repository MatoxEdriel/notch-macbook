import Testing
@testable import NotchBar

struct DockerParseTests {
    @Test func parsesDockerPsOutput() {
        let out = "abc\tmongo:8.0\tdb\tUp 2 hours\nbad line\n"
        #expect(DockerCLIRepository.parse(out) == [DockerContainer(id: "abc", image: "mongo:8.0", name: "db", status: "Up 2 hours")])
    }
}
