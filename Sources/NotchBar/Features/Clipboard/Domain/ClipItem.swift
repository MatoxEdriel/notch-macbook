import AppKit
import ImageIO

struct ClipItem: Identifiable, Equatable {
    enum Kind: Equatable {
        case text(String)
        case image(URL)
        case files([URL])
    }

    let id = UUID()
    var date = Date()
    let kind: Kind
    let thumbnail: NSImage?
    let detail: String
    let signature: Int

    static func == (a: ClipItem, b: ClipItem) -> Bool { a.id == b.id }

    var isLink: Bool {
        guard case .text(let s) = kind else { return false }
        let t = s.trimmingCharacters(in: .whitespacesAndNewlines)
        return !t.contains(" ") && (t.hasPrefix("http://") || t.hasPrefix("https://"))
    }

    var title: String {
        switch kind {
        case .text: return isLink ? "Enlace copiado" : "Texto copiado"
        case .image: return "Imagen copiada"
        case .files(let urls): return urls.count == 1 ? "Archivo copiado" : "\(urls.count) archivos copiados"
        }
    }
}
