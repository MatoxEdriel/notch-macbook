import AppKit
import ImageIO

let clipCacheDir: URL = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
    .appendingPathComponent("NotchBar/Clips", isDirectory: true)
