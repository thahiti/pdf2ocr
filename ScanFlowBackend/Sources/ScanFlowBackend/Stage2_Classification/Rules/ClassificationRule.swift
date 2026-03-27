import Foundation

/// 페이지 컨텍스트 (분류 규칙에 전달)
struct PageContext: Sendable {
    let medianFontHeight: Double
    let pageWidth: Double
    let pageHeight: Double
    let headerMarginRatio: Double
    let footerMarginRatio: Double
    let confidenceThreshold: Double
    let blockTexts: [String: String]

    static let `default` = PageContext(
        medianFontHeight: 28,
        pageWidth: 2480,
        pageHeight: 3508,
        headerMarginRatio: 0.08,
        footerMarginRatio: 0.06,
        confidenceThreshold: 0.6,
        blockTexts: [:]
    )
}

/// 분류 규칙의 결과
struct ClassificationOutput: Sendable {
    let type: BlockType
    let headingLevel: Int?
    let action: BlockAction
    let reason: String
    let confidence: Double
}

/// 분류 규칙 프로토콜
protocol ClassificationRule: Sendable {
    func classify(
        block: LayoutBlock, context: PageContext
    ) -> ClassificationOutput?
}
