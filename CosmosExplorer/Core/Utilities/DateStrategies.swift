import Foundation

/// Sendable date parsing helpers for NASA's assorted date formats.
/// (`DateFormatter` is not Sendable, so formatters are created per call.)
enum DateStrategies {
    /// "2024-07-11"
    static func parseDay(_ string: String) -> Date? {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        let parts = string.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3 else { return nil }
        return calendar.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2]))
    }

    /// ISO 8601 with or without fractional seconds, plus NASA's
    /// "2024-07-11 00:31:45" and "2024-07-11T00:31Z" variants.
    static func parseTimestamp(_ string: String) -> Date? {
        let iso = ISO8601DateFormatter()
        if let date = iso.date(from: string) { return date }

        iso.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let date = iso.date(from: string) { return date }

        iso.formatOptions = [.withFullDate, .withTime, .withColonSeparatorInTime]
        if let date = iso.date(from: string) { return date }

        let normalized = string.replacingOccurrences(of: " ", with: "T")
        iso.formatOptions = [.withInternetDateTime]
        if let date = iso.date(from: normalized + "Z") { return date }
        if let date = iso.date(from: normalized) { return date }

        return nil
    }

    /// "2024-07-11" for query parameters.
    static func dayString(from date: Date) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", parts.year!, parts.month!, parts.day!)
    }
}
