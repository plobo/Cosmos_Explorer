import Foundation

/// Streams downloads to the user's Documents/Downloads folder with live
/// progress, deduplicating concurrent requests for the same URL.
actor DownloadManager {
    struct Progress: Sendable {
        let fractionCompleted: Double
        let bytesReceived: Int64
    }

    enum DownloadError: Error, LocalizedError {
        case badResponse

        var errorDescription: String? { "The file could not be downloaded." }
    }

    static let shared = DownloadManager()

    private let session: URLSession
    private var active: [URL: Task<URL, any Error>] = [:]

    init(session: URLSession = .shared) {
        self.session = session
    }

    /// Downloads `url` and returns the local file URL. `onProgress` is
    /// delivered on the caller's executor via the Sendable closure.
    func download(
        from url: URL,
        onProgress: (@Sendable (Progress) -> Void)? = nil
    ) async throws -> URL {
        if let existing = active[url] {
            return try await existing.value
        }

        let task = Task<URL, any Error> { [session] in
            let (bytes, response) = try await session.bytes(from: url)
            guard let http = response as? HTTPURLResponse,
                  (200..<300).contains(http.statusCode) else {
                throw DownloadError.badResponse
            }

            let expected = response.expectedContentLength
            let destination = try Self.destinationURL(for: url)
            FileManager.default.createFile(atPath: destination.path(), contents: nil)
            let handle = try FileHandle(forWritingTo: destination)
            defer { try? handle.close() }

            var received: Int64 = 0
            var buffer = Data(capacity: 64 * 1024)
            for try await byte in bytes {
                buffer.append(byte)
                if buffer.count >= 64 * 1024 {
                    try handle.write(contentsOf: buffer)
                    received += Int64(buffer.count)
                    buffer.removeAll(keepingCapacity: true)
                    if expected > 0 {
                        onProgress?(Progress(
                            fractionCompleted: Double(received) / Double(expected),
                            bytesReceived: received
                        ))
                    }
                    try Task.checkCancellation()
                }
            }
            if !buffer.isEmpty {
                try handle.write(contentsOf: buffer)
                received += Int64(buffer.count)
            }
            onProgress?(Progress(fractionCompleted: 1.0, bytesReceived: received))
            return destination
        }

        active[url] = task
        defer { active[url] = nil }
        return try await task.value
    }

    private static func destinationURL(for url: URL) throws -> URL {
        let documents = FileManager.default.urls(for: .documentDirectory,
                                                 in: .userDomainMask)[0]
        let downloads = documents.appending(path: "Downloads")
        try FileManager.default.createDirectory(at: downloads,
                                                withIntermediateDirectories: true)
        let name = url.lastPathComponent.isEmpty ? UUID().uuidString : url.lastPathComponent
        var destination = downloads.appending(path: name)
        if FileManager.default.fileExists(atPath: destination.path()) {
            destination = downloads.appending(path: "\(UUID().uuidString)-\(name)")
        }
        return destination
    }
}
