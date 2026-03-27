import Foundation
import CoreGraphics
import Logging
import PDFKit

/// 3단계 파이프라인 오케스트레이터
struct Pipeline: Sendable {
    private let settings: JobSettings
    private let fileManager: FileOutputManager
    private let emitter = EventEmitter()
    private let logger: Logger

    init(
        settings: JobSettings,
        fileManager: FileOutputManager,
        verbose: Bool = false
    ) {
        self.settings = settings
        self.fileManager = fileManager
        self.logger = AppLogger.make(label: "pipeline", verbose: verbose)
    }

    /// 파이프라인을 실행한다.
    func run(
        pdfPath: String,
        pages: [Int]? = nil
    ) async throws {
        let document = try PDFRenderer.loadDocument(at: pdfPath)
        let totalPages = document.pageCount
        let targetPages = pages ?? Array(1...totalPages)

        // 디렉토리 구조 생성
        try fileManager.createDirectoryStructure(totalPages: totalPages)

        // job.json 저장
        let job = Job(
            jobId: fileManager.jobId,
            createdAt: ISO8601DateFormatter().string(from: Date()),
            pdfPath: pdfPath,
            totalPages: totalPages,
            settings: settings
        )
        try fileManager.writeJob(job)

        // status 초기화
        var status = JobStatus.initial(totalPages: totalPages)
        try fileManager.writeStatus(status)

        let layoutDetector = LayoutDetector(settings: settings)
        let classifier = BlockClassifier()
        let imageCropper = ImageCropper()
        let ocrProcessor = OCRProcessor(settings: settings)

        for pageNumber in targetPages {
            guard pageNumber >= 1, pageNumber <= totalPages else { continue }
            guard let pdfPage = document.page(at: pageNumber - 1) else { continue }

            emitter.emit(event: "page_start", page: pageNumber)
            logger.info("Processing page \(pageNumber)/\(totalPages)")

            do {
                // Stage 1: Layout Detection
                status.startPage(pageNumber, step: .layout)
                try fileManager.writeStatus(status)

                let image = try PDFRenderer.render(
                    page: pdfPage, dpi: settings.dpi)
                let layoutResult = try await layoutDetector.detect(
                    image: image, pageNumber: pageNumber)
                try fileManager.writeLayout(layoutResult, pageNumber: pageNumber)
                emitter.emit(
                    event: "stage_complete", page: pageNumber, stage: "layout")

                // Stage 2: Classification
                status.updateStep(.classification)
                try fileManager.writeStatus(status)

                // 빠른 텍스트 인식으로 블록 텍스트 수집
                let blockTexts = await collectBlockTexts(
                    image: image, blocks: layoutResult.blocks)

                let pageContext = PageContext(
                    medianFontHeight: layoutResult.medianFontHeight,
                    pageWidth: layoutResult.pageSize.width,
                    pageHeight: layoutResult.pageSize.height,
                    headerMarginRatio: settings.headerMarginRatio,
                    footerMarginRatio: settings.footerMarginRatio,
                    confidenceThreshold: settings.confidenceThreshold,
                    blockTexts: blockTexts
                )

                var classifiedBlocks = classifier.classifyAll(
                    blocks: layoutResult.blocks, context: pageContext)

                // 이미지 블록 크롭
                let pageDir = fileManager.pageDir(for: pageNumber)
                for i in classifiedBlocks.indices {
                    if classifiedBlocks[i].action == .image {
                        guard let layout = layoutResult.blocks.first(
                            where: { $0.id == classifiedBlocks[i].id })
                        else { continue }
                        do {
                            let path = try imageCropper.crop(
                                image: image,
                                block: layout,
                                blockType: classifiedBlocks[i].type,
                                outputDir: pageDir
                            )
                            classifiedBlocks[i] = ClassifiedBlock(
                                id: classifiedBlocks[i].id,
                                type: classifiedBlocks[i].type,
                                headingLevel: classifiedBlocks[i].headingLevel,
                                action: classifiedBlocks[i].action,
                                reason: classifiedBlocks[i].reason,
                                imagePath: path,
                                confidence: classifiedBlocks[i].confidence
                            )
                        } catch {
                            logger.warning(
                                "Failed to crop image for block \(classifiedBlocks[i].id): \(error)"
                            )
                        }
                    }
                }

                let classificationResult = ClassificationResult(
                    pageNumber: pageNumber,
                    blocks: classifiedBlocks,
                    processedAt: ISO8601DateFormatter().string(from: Date())
                )
                try fileManager.writeClassification(
                    classificationResult, pageNumber: pageNumber)
                emitter.emit(
                    event: "stage_complete", page: pageNumber,
                    stage: "classification")

                // Stage 3: OCR & Markdown
                status.updateStep(.ocr)
                try fileManager.writeStatus(status)

                let markdown = try await ocrProcessor.process(
                    image: image,
                    classifiedBlocks: classifiedBlocks,
                    layoutBlocks: layoutResult.blocks,
                    readingOrder: layoutResult.readingOrder
                )
                try fileManager.writePageMarkdown(markdown, pageNumber: pageNumber)
                emitter.emit(
                    event: "stage_complete", page: pageNumber, stage: "ocr")

                status.completePage(pageNumber)
                try fileManager.writeStatus(status)
                emitter.emit(event: "page_complete", page: pageNumber)

            } catch {
                logger.error("Page \(pageNumber) failed: \(error)")
                status.failPage(pageNumber, error: "\(error)")
                try? fileManager.writeStatus(status)
            }
        }

        // 전체 문서 병합
        try mergeFullDocument(targetPages: targetPages)

        if status.pagesFailed.isEmpty {
            status.complete()
        } else if status.pagesCompleted.isEmpty {
            status.fail("All pages failed")
        } else {
            status.complete()
        }
        try fileManager.writeStatus(status)
    }

    /// 블록별 빠른 텍스트 인식
    private func collectBlockTexts(
        image: CGImage, blocks: [LayoutBlock]
    ) async -> [String: String] {
        let detector = VisionTextDetector()
        var texts: [String: String] = [:]

        for block in blocks {
            let rect = CGRect(
                x: block.boundingBox.x, y: block.boundingBox.y,
                width: block.boundingBox.width, height: block.boundingBox.height
            )
            guard let cropped = image.cropping(to: rect) else { continue }
            if let observations = try? await detector.detect(in: cropped) {
                texts[block.id] = observations.map(\.text).joined(separator: "\n")
            }
        }

        return texts
    }

    /// 모든 page.md를 full_document.md로 병합
    private func mergeFullDocument(targetPages: [Int]) throws {
        var fullMarkdown = ""

        for pageNumber in targetPages.sorted() {
            let pageMdPath = fileManager.pageDir(for: pageNumber)
                .appending(path: "page.md")
            guard let content = try? String(contentsOf: pageMdPath, encoding: .utf8)
            else { continue }

            // 이미지 경로 보정: images/... → ../pages/page_NNN/images/...
            let rewritten = content.replacingOccurrences(
                of: "images/",
                with: "../pages/\(String(format: "page_%03d", pageNumber))/images/"
            )
            fullMarkdown += rewritten
            fullMarkdown += "\n\n---\n\n"
        }

        try fileManager.writeFullDocument(fullMarkdown)
    }
}
