import AppKit

/// Lee y controla videos de YouTube abiertos en pestañas del navegador,
/// ejecutando JavaScript vía AppleScript. Requiere que el usuario active
/// "Permitir JavaScript desde Apple Events" en su navegador.
enum YouTubeBridge {
    private struct TabState: Decodable {
        var p: Bool      // reproduciendo
        var t: String    // título
        var c: String    // canal
        var d: Double    // duración (s)
        var x: Double    // posición (s)
        var id: String   // id del video
    }

    // JS sin comillas dobles ni barras invertidas, para incrustarlo tal cual en AppleScript.
    private static let findVideo = """
    var pth=location.pathname;\
    if(!(pth.indexOf('/watch')===0||pth.indexOf('/shorts/')===0))return '';\
    var id=new URLSearchParams(location.search).get('v')||pth.split('/')[2]||'';\
    var v=document.querySelector('video.html5-main-video')||document.querySelector('video');\
    if(!v||!id)return '';
    """

    private static let stateJS = """
    (function(){\(findVideo)\
    var m=navigator.mediaSession&&navigator.mediaSession.metadata;\
    var t=(m&&m.title)||document.title.replace(' - YouTube Music','').replace(' - YouTube','');\
    var c=(m&&m.artist)||'';\
    if(!c){var e=document.querySelector('#owner #channel-name a, ytd-video-owner-renderer #channel-name a');if(e)c=e.textContent.trim();}\
    return JSON.stringify({p:!v.paused&&!v.ended,t:t,c:c,d:isFinite(v.duration)?v.duration:0,x:v.currentTime||0,id:id});\
    })()
    """

    static func thumbnailURL(videoID: String) -> String {
        "https://i.ytimg.com/vi/\(videoID)/mqdefault.jpg"
    }

    static func stateScript(for src: PlayerSource) -> String {
        tabLoop(src, js: stateJS)
    }

    static func commandScript(_ cmd: PlayerCommand, videoID: String, in src: PlayerSource) -> String? {
        let safeID = videoID.filter { $0.isLetter || $0.isNumber || $0 == "-" || $0 == "_" }
        guard !safeID.isEmpty else { return nil }
        let action: String
        switch cmd {
        case .playPause: action = "if(v.paused){v.play()}else{v.pause()}"
        case .next: action = "var b=document.querySelector('.ytp-next-button');if(b)b.click()"
        case .previous: action = "v.currentTime=0"
        case .seek(let s): action = "v.currentTime=\(Int(s))"
        }
        let js = "(function(){\(findVideo)if(id!=='\(safeID)')return '';\(action);return 'ok';})()"
        return tabLoop(src, js: js)
    }

    private static func tabLoop(_ src: PlayerSource, js: String) -> String {
        let run = src == .safari ? "do JavaScript \"\(js)\" in t" : "execute t javascript \"\(js)\""
        return """
        tell application "\(src.rawValue)"
            set out to {}
            repeat with w in windows
                try
                    repeat with t in tabs of w
                        if URL of t contains "youtube.com/" then
                            try
                                set r to \(run)
                                if r is not missing value and r is not "" then set end of out to r
                            end try
                        end if
                    end repeat
                end try
            end repeat
            return out
        end tell
        """
    }

    /// Elige la pestaña que reproduce; si ninguna, la primera con video.
    static func parse(_ d: NSAppleEventDescriptor, source: PlayerSource) -> TrackSnapshot? {
        guard d.numberOfItems > 0 else { return nil }
        let states: [TabState] = (1...d.numberOfItems).compactMap { i in
            guard let json = d.atIndex(i)?.stringValue?.data(using: .utf8) else { return nil }
            return try? JSONDecoder().decode(TabState.self, from: json)
        }
        guard let s = states.first(where: \.p) ?? states.first, !s.t.isEmpty else { return nil }
        return TrackSnapshot(
            source: source,
            isPlaying: s.p,
            title: s.t,
            artist: s.c,
            album: "YouTube",
            duration: s.d,
            position: s.x,
            artworkURL: thumbnailURL(videoID: s.id),
            videoID: s.id)
    }
}
