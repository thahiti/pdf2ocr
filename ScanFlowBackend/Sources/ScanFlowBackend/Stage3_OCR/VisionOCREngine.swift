import Foundation
import Vision
import CoreGraphics

/// OCR 결과
struct OCRResult: Sendable {
    let lines: [(text: String, confidence: Float)]
}

/// Vision .accurate OCR 래퍼
struct VisionOCREngine: Sendable {
    let languages: [String]
    let useLanguageCorrection: Bool

    init(languages: [String] = ["ko", "en"], useLanguageCorrection: Bool = true) {
        self.languages = languages
        self.useLanguageCorrection = useLanguageCorrection
    }

    /// 이미지 영역에서 텍스트를 인식한다.
    func recognize(
        image: CGImage,
        region: BoundingBox? = nil
    ) async throws -> OCRResult {
        let targetImage: CGImage
        if let region {
            let rect = CGRect(
                x: region.x, y: region.y,
                width: region.width, height: region.height
            )
            targetImage = image.cropping(to: rect) ?? image
        } else {
            targetImage = image
        }

        return try await withCheckedThrowingContinuation { continuation in
            let request = VNRecognizeTextRequest { request, error in
                if let error {
                    continuation.resume(throwing: error)
                    return
                }
                guard let results = request.results as? [VNRecognizedTextObservation]
                else {
                    continuation.resume(returning: OCRResult(lines: []))
                    return
                }

                let lines = results.compactMap { obs -> (String, Float)? in
                    guard let candidate = obs.topCandidates(1).first else {
                        return nil
                    }
                    return (candidate.string, candidate.confidence)
                }
                continuation.resume(returning: OCRResult(lines: lines))
            }
            request.recognitionLevel = .accurate
            request.recognitionLanguages = languages
            request.usesLanguageCorrection = useLanguageCorrection

            let handler = VNImageRequestHandler(cgImage: targetImage, options: [:])
            do {
                try handler.perform([request])
            } catch {
                continuation.resume(throwing: error)
            }
        }
    }
}
