import Foundation

/// HTTP method for an `Endpoint`.
enum HTTPMethod: String, Sendable {
    case get = "GET"
    case post = "POST"
}

/// A declarative description of a single API call. Providers build these;
/// `HTTPClient` turns them into `URLRequest`s.
struct Endpoint: Sendable {
    var baseURL: URL
    var path: String
    var queryItems: [URLQueryItem] = []
    var method: HTTPMethod = .get
    var headers: [String: String] = [:]

    func urlRequest() throws -> URLRequest {
        guard var components = URLComponents(
            url: baseURL.appending(path: path),
            resolvingAgainstBaseURL: false
        ) else {
            throw APIError.invalidURL
        }
        if !queryItems.isEmpty {
            components.queryItems = (components.queryItems ?? []) + queryItems
        }
        guard let url = components.url else { throw APIError.invalidURL }

        var request = URLRequest(url: url)
        request.httpMethod = method.rawValue
        for (field, value) in headers {
            request.setValue(value, forHTTPHeaderField: field)
        }
        return request
    }
}
