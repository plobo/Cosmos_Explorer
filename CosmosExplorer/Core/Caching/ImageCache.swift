import CryptoKit
import Foundation
import UIKit

/// Two-tier (memory + disk) image cache with in-flight request coalescing.
/// Being an actor, all bookkeeping is data-race free under Swift 6.
actor ImageCache {
    static let shared = ImageCache()

    private let memory = NSCache<NSURL, UIImage>()
    private let directory: URL
    private let transport: any NetworkTransport
    private var inFlight: [URL: Task<UIImage, any Error>] = [:]

    init(transport: any NetworkTransport = URLSession.shared,
         directoryName: String = "ImageCache") {
        self.transport = transport
        let caches = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
        self.directory = caches.appending(path: directoryName)
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        memory.countLimit = 300
    }

    /// Returns the image for `url`, consulting memory, then disk, then the
    /// network. Concurrent requests for the same URL share one download.
    func image(for url: URL) async throws -> UIImage {
        if let cached = memory.object(forKey: url as NSURL) {
            return cached
        }
        if let existing = inFlight[url] {
            return try await existing.value
        }

        let task = Task<UIImage, any Error> { [directory, transport] in
            let fileURL = directory.appending(path: Self.fileName(for: url))
            if let data = try? Data(contentsOf: fileURL), let image = UIImage(data: data) {
                return image
            }
            let (data, response) = try await transport.data(for: URLRequest(url: url))
            if let http = response as? HTTPURLResponse,
               !(200..<300).contains(http.statusCode) {
                throw APIError.httpStatus(http.statusCode, data)
            }
            guard let image = UIImage(data: data) else {
                throw APIError.decoding("not an image: \(url.absoluteString)")
            }
            try? data.write(to: fileURL, options: .atomic)
            return image
        }

        inFlight[url] = task
        defer { inFlight[url] = nil }

        do {
            let image = try await task.value
            memory.setObject(image, forKey: url as NSURL)
            return image
        } catch {
            throw APIError.wrap(error)
        }
    }

    /// Memory-tier lookup only; never touches disk or network.
    func cachedImage(for url: URL) -> UIImage? {
        memory.object(forKey: url as NSURL)
    }

    func removeAll() {
        memory.removeAllObjects()
        try? FileManager.default.removeItem(at: directory)
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    }

    func diskUsageBytes() -> Int {
        let files = (try? FileManager.default.contentsOfDirectory(
            at: directory, includingPropertiesForKeys: [.fileSizeKey])) ?? []
        return files.reduce(0) { total, file in
            total + ((try? file.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0)
        }
    }

    private static func fileName(for url: URL) -> String {
        let digest = SHA256.hash(data: Data(url.absoluteString.utf8))
        return digest.map { String(format: "%02x", $0) }.joined()
    }
}
