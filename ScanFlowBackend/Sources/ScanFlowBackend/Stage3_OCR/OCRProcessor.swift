import Foundation
import CoreGraphics

/// OCR 처리 에러
enum OCRError: Error, Sendable {
    case invalidImage
    case recognitionFailed(underlying: Error)
}

/// Stage 3: OCR 처리 & Markdown 생성 진입점
struct OCRProcessor: Sendable {
    private let engine: VisionOCREngine
    private let postProcessor: TextPostProcessor
    private let assembler = MarkdownAssembler()

    init(settings: JobSettings = .default) {
        self.engine = VisionOCREngine(languages: settings.languages)
        self.postProcessor = TextPostProcessor(
            primaryLanguage: settings.languages.first ?? "ko"
        )
    }

    /// 페이지 이미지에서 OCR 후 Markdown을 생성한다.
    func process(
        image: CGImage,
        classifiedBlocks: [ClassifiedBlock],
        layoutBlocks: [LayoutBlock],
        readingOrder: [String]
    ) async throws -> String {
        var ocrTexts: [String: String] = [:]

        for classified in classifiedBlocks {
            guard classified.action == .ocr else { continue }
            guard let layout = layoutBlocks.first(where: { $0.id == classified.id })
            else { continue }

            do {
                let result = try await engine.recognize(
                    image: image,
                    region: layout.boundingBox
                )
                let lines = result.lines.map(\.text)
                let processed = postProcessor.process(lines: lines)
                ocrTexts[classified.id] = processed
            } catch {
                ocrTexts[classified.id] = ""
            }
        }

        return assembler.assemble(
            classifiedBlocks: classifiedBlocks,
            ocrTexts: ocrTexts,
            readingOrder: readingOrder
        )
    }
}
