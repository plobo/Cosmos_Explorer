import Foundation

/// Exponential backoff with jitter. Only transient failures are retried;
/// client errors, decoding failures, and cancellation are surfaced immediately.
struct RetryPolicy: Sendable {
    var maxAttempts: Int
    var baseDelay: Duration
    var multiplier: Double
    var jitterFraction: Double

    static let standard = RetryPolicy(
        maxAttempts: 3,
        baseDelay: .milliseconds(400),
        multiplier: 2.0,
        jitterFraction: 0.25
    )

    static let none = RetryPolicy(
        maxAttempts: 1,
        baseDelay: .zero,
        multiplier: 1.0,
        jitterFraction: 0.0
    )

    func isRetryable(_ error: any Error) -> Bool {
        switch error {
        case is CancellationError:
            return false
        case APIError.httpStatus(let code, _):
            return code == 408 || code == 429 || (500...599).contains(code)
        case APIError.transport(let urlError):
            switch urlError.code {
            case .timedOut, .networkConnectionLost, .cannotConnectToHost,
                 .dnsLookupFailed, .notConnectedToInternet:
                return true
            default:
                return false
            }
        default:
            return false
        }
    }

    /// Delay before retrying after `attempt` (1-based) failed attempts.
    func delay(afterAttempt attempt: Int) -> Duration {
        let exponent = Double(max(attempt - 1, 0))
        let seconds = Double(baseDelay.components.seconds)
            + Double(baseDelay.components.attoseconds) / 1e18
        let backoff = seconds * pow(multiplier, exponent)
        let jitter = backoff * jitterFraction * Double.random(in: -1...1)
        return .seconds(max(0, backoff + jitter))
    }
}
