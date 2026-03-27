import Foundation
import Vision
import CoreGraphics

/// Vision 텍스트 감지 결과
struct TextObservation: Sendable {
    let boundingBox: NormalizedBox
    let text: String
    let confidence: Float
    let lineCount: Int
}

/// Vision VNRecognizeTextRequest를 사용한 텍스트 영역 감지
struct VisionTextDetector: Sendable {
    /// 이미지에서 텍스트 영역을 감지한다.
    func detect(in image: CGImage) async throws -> [TextObservation] {
        try await withCheckedThrowingContinuation { continuation in
            let request = VNRecognizeTextRequest { request, error in
                if let error {
                    continuation.resume(throwing: error)
                    return
                }
                guard let results = request.results as? [VNRecognizedTextObservation]
                else {
                    continuation.resume(returning: [])
                    return
                }
                let observations = results.compactMap { obs -> TextObservation? in
                    guard let candidate = obs.topCandidates(1).first else {
                        return nil
                    }
                    let box = obs.boundingBox
                    return TextObservation(
                        boundingBox: NormalizedBox(
                            x: box.origin.x,
                            y: box.origin.y,
                            width: box.width,
                            height: box.height
                        ),
                        text: candidate.string,
                        confidence: candidate.confidence,
                        lineCount: 1
                    )
                }
                continuation.resume(returning: observations)
            }
            request.recognitionLevel = .fast
            request.usesLanguageCorrection = false

            let handler = VNImageRequestHandler(cgImage: image, options: [:])
            do {
                try handler.perform([request])
            } catch {
                continuation.resume(throwing: error)
            }
        }
    }
}
