import UIKit
import Vision
import CoreImage

enum ImageStore {
    private static let cache = NSCache<NSString, UIImage>()

    static var folder: URL {
        let url = Persist.documents.appendingPathComponent("images", isDirectory: true)
        if !FileManager.default.fileExists(atPath: url.path) {
            try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        }
        return url
    }

    static func url(_ name: String) -> URL { folder.appendingPathComponent(name) }

    static func load(_ name: String?) -> UIImage? {
        guard let name, !name.isEmpty else { return nil }
        if let cached = cache.object(forKey: name as NSString) { return cached }
        guard let img = UIImage(contentsOfFile: url(name).path) else { return nil }
        cache.setObject(img, forKey: name as NSString)
        return img
    }

    static func save(_ image: UIImage, maxDimension: CGFloat = 1024) -> String? {
        let scaled = normalized(image, maxDimension: maxDimension)
        guard let data = scaled.pngData() else { return nil }
        let name = UUID().uuidString + ".png"
        do {
            try data.write(to: url(name), options: .atomic)
            cache.setObject(scaled, forKey: name as NSString)
            return name
        } catch {
            return nil
        }
    }

    static func data(_ name: String) -> Data? { try? Data(contentsOf: url(name)) }

    static func write(_ data: Data, name: String) {
        try? data.write(to: url(name), options: .atomic)
        cache.removeObject(forKey: name as NSString)
    }

    static func delete(_ name: String?) {
        guard let name, !name.isEmpty else { return }
        try? FileManager.default.removeItem(at: url(name))
        cache.removeObject(forKey: name as NSString)
    }

    static func cleanup(keeping names: Set<String>) {
        guard let files = try? FileManager.default.contentsOfDirectory(atPath: folder.path) else { return }
        for f in files where !names.contains(f) {
            try? FileManager.default.removeItem(at: url(f))
        }
    }

    static func normalized(_ image: UIImage, maxDimension: CGFloat) -> UIImage {
        let size = image.size
        let scale = min(1, maxDimension / max(size.width, size.height, 1))
        let target = CGSize(width: max(1, floor(size.width * scale)), height: max(1, floor(size.height * scale)))
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = false
        return UIGraphicsImageRenderer(size: target, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: target))
        }
    }

    static func removeBackground(_ image: UIImage) async -> UIImage? {
        guard let cg = image.cgImage else { return nil }
        return await Task.detached(priority: .userInitiated) { () -> UIImage? in
            let request = VNGenerateForegroundInstanceMaskRequest()
            let handler = VNImageRequestHandler(cgImage: cg, options: [:])
            do {
                try handler.perform([request])
                guard let result = request.results?.first else { return nil }
                let buffer = try result.generateMaskedImage(ofInstances: result.allInstances, from: handler, croppedToInstancesExtent: true)
                let ci = CIImage(cvPixelBuffer: buffer)
                let ctx = CIContext()
                guard let out = ctx.createCGImage(ci, from: ci.extent) else { return nil }
                return UIImage(cgImage: out)
            } catch {
                return nil
            }
        }.value
    }
}
