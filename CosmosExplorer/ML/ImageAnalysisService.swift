import CoreML
import UIKit
import Vision

struct ImageClassification: Sendable, Identifiable, Hashable {
    var id: String { label }
    let label: String
    let confidence: Double
}

struct ImageSimilarityResult: Sendable {
    /// 0...1 — higher is more similar.
    let similarity: Double
    /// Raw feature-print distance (lower is more similar).
    let distance: Float
    /// Categories detected in both images.
    let sharedCategories: [String]
    let leftCategories: [ImageClassification]
    let rightCategories: [ImageClassification]
}

/// On-device Core ML via Vision: `VNGenerateImageFeaturePrintRequest`
/// produces embedding vectors for similarity, `VNClassifyImageRequest`
/// runs Apple's built-in classifier for object/scene categories. Being an
/// actor keeps this CPU-heavy work off the main thread and serialized.
actor ImageAnalysisService {
    enum AnalysisError: Error, LocalizedError {
        case noImageData
        case analysisFailed

        var errorDescription: String? {
            switch self {
            case .noImageData: "The image could not be read."
            case .analysisFailed: "Image analysis failed."
            }
        }
    }

    /// Object/scene categories for a single image, most confident first.
    func classify(_ image: UIImage, limit: Int = 8) throws -> [ImageClassification] {
        guard let cgImage = image.cgImage else { throw AnalysisError.noImageData }
        let request = VNClassifyImageRequest()
        Self.preferCPUInSimulator(request)
        let handler = VNImageRequestHandler(cgImage: cgImage)
        try handler.perform([request])
        let observations = request.results ?? []
        return observations
            .filter { $0.confidence > 0.1 }
            .prefix(limit)
            .map { ImageClassification(label: Self.prettify($0.identifier),
                                       confidence: Double($0.confidence)) }
    }

    /// Feature-print similarity between two images plus their categories.
    func similarity(between left: UIImage, and right: UIImage) throws -> ImageSimilarityResult {
        guard let leftCG = left.cgImage, let rightCG = right.cgImage else {
            throw AnalysisError.noImageData
        }

        let leftPrint = try featurePrint(for: leftCG)
        let rightPrint = try featurePrint(for: rightCG)

        var distance: Float = 0
        try leftPrint.computeDistance(&distance, to: rightPrint)

        let leftCategories = (try? classify(left)) ?? []
        let rightCategories = (try? classify(right)) ?? []
        let shared = Set(leftCategories.map(\.label))
            .intersection(rightCategories.map(\.label))
            .sorted()

        // Feature-print distances land roughly in 0...2 for photographic
        // content; map onto a friendly 0...1 similarity score.
        let similarity = max(0, min(1, 1 - Double(distance) / 2))

        return ImageSimilarityResult(
            similarity: similarity,
            distance: distance,
            sharedCategories: shared,
            leftCategories: leftCategories,
            rightCategories: rightCategories
        )
    }

    private func featurePrint(for cgImage: CGImage) throws -> VNFeaturePrintObservation {
        let request = VNGenerateImageFeaturePrintRequest()
        Self.preferCPUInSimulator(request)
        let handler = VNImageRequestHandler(cgImage: cgImage)
        try handler.perform([request])
        guard let observation = request.results?.first else {
            throw AnalysisError.analysisFailed
        }
        return observation
    }

    /// The simulator often cannot create the GPU inference context Core ML
    /// prefers ("CSU exception: Failed to create espresso context"), so pin
    /// every compute stage to the CPU there. Real devices keep the default
    /// GPU/Neural Engine scheduling.
    private static func preferCPUInSimulator(_ request: VNRequest) {
        #if targetEnvironment(simulator)
        guard let devicesByStage = try? request.supportedComputeStageDevices else { return }
        for (stage, devices) in devicesByStage {
            let cpu = devices.first { device in
                if case .cpu = device { return true }
                return false
            }
            if let cpu {
                request.setComputeDevice(cpu, for: stage)
            }
        }
        #endif
    }

    private static func prettify(_ identifier: String) -> String {
        identifier
            .replacingOccurrences(of: "_", with: " ")
            .capitalized
    }
}
