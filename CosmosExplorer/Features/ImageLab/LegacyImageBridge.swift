import LegacyImageFramework
import UIKit

/// Swift 6 bridge over the Objective-C framework: the legacy
/// completion-handler API becomes async/await via a checked continuation,
/// and the NSArray-based histogram becomes a Sendable value type.

extension LegacyImageOperation {
    var displayName: String {
        switch self {
        case .grayscale: "Grayscale"
        case .sepia: "Sepia"
        case .blur: "Blur"
        case .sharpen: "Sharpen"
        case .edgeDetection: "Edges"
        case .contrast: "Contrast"
        case .noiseReduction: "Denoise"
        @unknown default: "Filter"
        }
    }

    var systemImage: String {
        switch self {
        case .grayscale: "circle.lefthalf.filled"
        case .sepia: "camera.filters"
        case .blur: "drop.fill"
        case .sharpen: "triangle.fill"
        case .edgeDetection: "square.on.square.intersection.dashed"
        case .contrast: "circle.righthalf.filled"
        case .noiseReduction: "waveform.path.ecg"
        @unknown default: "wand.and.stars"
        }
    }

    static let all: [LegacyImageOperation] = [
        .grayscale, .sepia, .blur, .sharpen, .edgeDetection, .contrast, .noiseReduction,
    ]
}

extension LegacyImageProcessor {
    /// async/await facade over the legacy completion-handler API.
    static func applyAsync(
        _ operation: LegacyImageOperation,
        to image: UIImage,
        parameter: CGFloat = 0
    ) async throws -> UIImage {
        try await withCheckedThrowingContinuation { continuation in
            apply(operation, to: image, parameter: parameter) { result, error in
                if let result {
                    continuation.resume(returning: result)
                } else {
                    continuation.resume(throwing: error ?? NSError(
                        domain: LIFImageProcessorErrorDomain,
                        code: LIFImageProcessorError.renderFailed.rawValue
                    ))
                }
            }
        }
    }
}

/// Sendable snapshot of the Objective-C histogram.
struct HistogramData: Sendable {
    let red: [Int]
    let green: [Int]
    let blue: [Int]
    let luminance: [Int]
    let pixelCount: Int

    /// Computes off the main thread; `LIFHistogram` itself never crosses
    /// the concurrency boundary.
    static func compute(for image: UIImage) async -> HistogramData? {
        let task = Task.detached(priority: .userInitiated) { () -> HistogramData? in
            guard let histogram = LegacyHistogram.histogram(for: image) else { return nil }
            return HistogramData(
                red: histogram.red.map(\.intValue),
                green: histogram.green.map(\.intValue),
                blue: histogram.blue.map(\.intValue),
                luminance: histogram.luminance.map(\.intValue),
                pixelCount: Int(histogram.pixelCount)
            )
        }
        return await task.value
    }
}
