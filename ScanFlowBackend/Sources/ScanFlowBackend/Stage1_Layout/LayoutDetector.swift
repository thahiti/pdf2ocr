import Foundation
import CoreGraphics

/// 레이아웃 감지 에러
enum LayoutError: Error, Sendable {
    case invalidImage
    case detectionFailed(underlying: Error)
    case noBlocksDetected
}

/// Stage 1: 레이아웃 감지 진입점
struct LayoutDetector: Sendable {
    private let textDetector = VisionTextDetector()
    private let clusterer: BlockClusterer
    private let columnDetector = ColumnDetector()
    private let readingOrderSorter = ReadingOrderSorter()

    init(settings: JobSettings = .default) {
        self.clusterer = BlockClusterer(
            headerMarginRatio: settings.headerMarginRatio,
            footerMarginRatio: settings.footerMarginRatio
        )
    }

    /// 이미지에서 레이아웃을 감지한다.
    func detect(
        image: CGImage,
        pageNumber: Int
    ) async throws -> LayoutResult {
        let pageWidth = Double(image.width)
        let pageHeight = Double(image.height)

        let observations: [TextObservation]
        do {
            observations = try await textDetector.detect(in: image)
        } catch {
            throw LayoutError.detectionFailed(underlying: error)
        }

        let blocks = clusterer.cluster(
            observations: observations,
            pageWidth: pageWidth,
            pageHeight: pageHeight
        )

        let columnInfo = columnDetector.detect(
            blocks: blocks, pageWidth: pageWidth)
        let readingOrder = readingOrderSorter.sort(
            blocks: blocks, columnInfo: columnInfo)
        let medianHeight = median(blocks.map(\.estimatedFontHeight))

        return LayoutResult(
            pageNumber: pageNumber,
            pageSize: LayoutResult.PageSize(
                width: pageWidth, height: pageHeight),
            blocks: blocks,
            readingOrder: readingOrder,
            detectedColumns: columnInfo.columnCount,
            medianFontHeight: medianHeight,
            processedAt: ISO8601DateFormatter().string(from: Date())
        )
    }
}
