import CryptoKit
import SwiftUI
import UIKit

enum Images {
    static func load(_ link: String?, pixels: CGFloat) async -> UIImage? {
        guard let link, let url = URL(string: link) else { return nil }
        let file = folder.appending(path: name(link, pixels))
        if let data = try? Data(contentsOf: file), let image = UIImage(data: data) { return image }
        guard let (data, _) = try? await URLSession.shared.data(from: url),
              let full = UIImage(data: data),
              let image = full.preparingThumbnail(of: fit(full.size, pixels)) else { return nil }
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try? image.jpegData(compressionQuality: 0.85)?.write(to: file, options: .atomic)
        return image
    }

    static func clearOld() {
        let cutoff = Date.now.addingTimeInterval(-3 * 86400)
        let files = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: [.contentModificationDateKey])) ?? []
        for file in files {
            let changed = (try? file.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate ?? .distantPast
            if changed < cutoff { try? FileManager.default.removeItem(at: file) }
        }
    }

    private static var folder: URL { Store.folder.appending(path: "images") }

    private static func name(_ link: String, _ pixels: CGFloat) -> String {
        SHA256.hash(data: Data("\(link)#\(Int(pixels))".utf8)).map { String(format: "%02x", $0) }.joined() + ".jpg"
    }

    private static func fit(_ size: CGSize, _ pixels: CGFloat) -> CGSize {
        let scale = min(1, pixels / max(size.width, size.height, 1))
        return CGSize(width: (size.width * scale).rounded(), height: (size.height * scale).rounded())
    }
}

extension UIImage {
    var backdrop: Color {
        guard let cg = cgImage else { return .ink }
        var px = [UInt8](repeating: 0, count: 4)
        let drawn: Bool = px.withUnsafeMutableBytes { buffer in
            guard let ctx = CGContext(data: buffer.baseAddress, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
                                      space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return false }
            ctx.interpolationQuality = .medium
            ctx.draw(cg, in: CGRect(x: 0, y: 0, width: 1, height: 1))
            return true
        }
        guard drawn else { return .ink }
        var h: CGFloat = 0, s: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        UIColor(red: CGFloat(px[0]) / 255, green: CGFloat(px[1]) / 255, blue: CGFloat(px[2]) / 255, alpha: 1)
            .getHue(&h, saturation: &s, brightness: &b, alpha: &a)
        return Color(hue: h, saturation: min(s, 0.75), brightness: min(b * 0.55, 0.3))
    }
}
