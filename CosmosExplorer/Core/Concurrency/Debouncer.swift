import Foundation

/// Coalesces bursts of calls (e.g. keystrokes) into one execution after a
/// quiet period. Scheduling a new operation cancels the pending one, which
/// also propagates cancellation into any async work it had started.
actor Debouncer {
    private let delay: Duration
    private var pending: Task<Void, Never>?

    init(delay: Duration = .milliseconds(300)) {
        self.delay = delay
    }

    func schedule(_ operation: @escaping @Sendable () async -> Void) {
        pending?.cancel()
        pending = Task { [delay] in
            do {
                try await Task.sleep(for: delay)
            } catch {
                return // superseded by a newer call
            }
            await operation()
        }
    }

    func cancel() {
        pending?.cancel()
        pending = nil
    }
}
