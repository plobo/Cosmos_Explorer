import Foundation
@testable import CosmosExplorer

struct MockResponse: Sendable {
    let status: Int
    let data: Data
    var delay: Duration = .zero

    static func ok(_ data: Data) -> MockResponse {
        MockResponse(status: 200, data: data)
    }

    static func ok(json: String) -> MockResponse {
        MockResponse(status: 200, data: Data(json.utf8))
    }

    static func status(_ code: Int) -> MockResponse {
        MockResponse(status: code, data: Data())
    }
}

/// Scripted transport: routes are matched by URL substring; a route with
/// multiple responses pops them in order (the last one repeats).
actor MockTransport: NetworkTransport {
    private var routes: [(matcher: String, responses: [MockResponse])] = []
    private(set) var requestedURLs: [URL] = []

    var requestCount: Int { requestedURLs.count }

    func stub(_ matcher: String, _ responses: MockResponse...) {
        routes.append((matcher, responses))
    }

    func requests(matching substring: String) -> Int {
        requestedURLs.filter { $0.absoluteString.contains(substring) }.count
    }

    func data(for request: URLRequest) async throws -> (Data, URLResponse) {
        guard let url = request.url else { throw URLError(.badURL) }
        requestedURLs.append(url)

        guard let index = routes.firstIndex(where: {
            url.absoluteString.contains($0.matcher)
        }) else {
            throw URLError(.unsupportedURL)
        }

        var response = routes[index].responses.first ?? .status(500)
        if routes[index].responses.count > 1 {
            response = routes[index].responses.removeFirst()
        }

        if response.delay > .zero {
            try await Task.sleep(for: response.delay)
        }
        try Task.checkCancellation()

        let httpResponse = HTTPURLResponse(
            url: url,
            statusCode: response.status,
            httpVersion: nil,
            headerFields: nil
        )!
        return (response.data, httpResponse)
    }
}
