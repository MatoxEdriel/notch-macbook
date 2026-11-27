import Testing
import Foundation
@testable import NotchBar

struct ScriptParsingTests {
    let f = "\u{1F}"
    let r = "\u{1E}"

    @Test func parsesNativeStateWithLocaleDecimalComma() {
        let out = ["playing", "Song, Part 2", "Artist", "Album", "215,5", "12,25", "https://i.scdn.co/a.jpg"].joined(separator: f)
        let s = ScriptRunner.parseState(out, source: .spotify)
        #expect(s?.isPlaying == true)
        #expect(s?.title == "Song, Part 2")
        #expect(s?.artist == "Artist")
        #expect(s?.album == "Album")
        #expect(s?.duration == 215.5)
        #expect(s?.position == 12.25)
        #expect(s?.artworkURL == "https://i.scdn.co/a.jpg")
    }

    @Test func pausedAndMissingArtwork() {
        let out = ["paused", "Song", "", "", "100", "3", ""].joined(separator: f)
        let s = ScriptRunner.parseState(out, source: .music)
        #expect(s?.isPlaying == false)
        #expect(s?.artworkURL == nil)
    }

    @Test func stoppedOrEmptyTitleIsNil() {
        #expect(ScriptRunner.parseState("stopped", source: .spotify) == nil)
        #expect(ScriptRunner.parseState(["playing", "", "a", "b", "1", "0", ""].joined(separator: f), source: .spotify) == nil)
        #expect(ScriptRunner.parseState("", source: .spotify) == nil)
    }

    @Test func parsesArtworkHexData() {
        #expect(ScriptRunner.parseArtwork("«data JPEGFFD8FF00»") == Data([0xFF, 0xD8, 0xFF, 0x00]))
        #expect(ScriptRunner.parseArtwork("«data PNGf89504E47»") == Data([0x89, 0x50, 0x4E, 0x47]))
        #expect(ScriptRunner.parseArtwork("") == nil)
        #expect(ScriptRunner.parseArtwork("«data JPEGXYZ»") == nil)
    }

    @Test func youTubePicksPlayingTab() {
        let paused = #"{"p":false,"t":"A","c":"C1","d":10,"x":1,"id":"aaa"}"#
        let playing = #"{"p":true,"t":"B","c":"C2","d":20,"x":2,"id":"bbb"}"#
        let s = YouTubeBridge.parse(paused + r + playing + r, source: .brave)
        #expect(s?.title == "B")
        #expect(s?.videoID == "bbb")
        #expect(s?.artworkURL == "https://i.ytimg.com/vi/bbb/mqdefault.jpg")
    }

    @Test func youTubeEmptyOutputIsNil() {
        #expect(YouTubeBridge.parse("", source: .safari) == nil)
    }
}
