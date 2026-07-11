import Foundation

/// Unified error surface for the networking stack.
enum APIError: Error, LocalizedError {
    case invalidURL
    case invalidResponse
    case httpStatus(Int, Data?)
    case transport(URLError)
    case decoding(String)
    case underlying(String)

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "The request URL could not be built."
        case .invalidResponse:
            return "The server returned an unexpected response."
        case .httpStatus(let code, _):
            if code == 429 {
                return "NASA's rate limit was reached. Try again in a moment (or add your own API key in Config/Secrets.xcconfig)."
            }
            return "The server responded with status \(code)."
        case .transport(let urlError):
            return urlError.localizedDescription
        case .decoding(let context):
            return "The response could not be read (\(context))."
        case .underlying(let message):
            return message
        }
    }

    /// Normalizes arbitrary thrown errors into `APIError`, preserving
    /// cancellation so callers can treat it distinctly.
    static func wrap(_ error: any Error) -> any Error {
        switch error {
        case is CancellationError:
            return error
        case let apiError as APIError:
            return apiError
        case let urlError as URLError where urlError.code == .cancelled:
            return CancellationError()
        case let urlError as URLError:
            return APIError.transport(urlError)
        case let decodingError as DecodingError:
            return APIError.decoding(String(describing: decodingError))
        default:
            return APIError.underlying(error.localizedDescription)
        }
    }
}
