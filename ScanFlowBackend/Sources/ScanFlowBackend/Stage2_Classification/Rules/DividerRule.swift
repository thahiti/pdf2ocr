import Foundation

/// 구분선 판별 규칙
struct DividerRule: ClassificationRule {
    private static let repeatedPatterns = [
        "---", "===", "___", "···", "***", "- - -", "= = =",
    ]

    func classify(
        block: LayoutBlock, context: PageContext
    ) -> ClassificationOutput? {
        let text = context.blockTexts[block.id] ?? ""

        // 반복 문자 패턴 확인
        let isRepeatedPattern = Self.repeatedPatterns.contains { pattern in
            text.trimmingCharacters(in: .whitespaces).hasPrefix(pattern)
        }

        let heightRatio = block.estimatedFontHeight / max(context.medianFontHeight, 1)
        let widthRatio = block.boundingBox.width / max(context.pageWidth, 1)
        let aspectRatio = block.boundingBox.width / max(block.boundingBox.height, 1)

        let isThinWide = heightRatio < 0.3
            && widthRatio > 0.3
            && aspectRatio > 15

        guard isThinWide || isRepeatedPattern else { return nil }

        // Markdown HR로 대체 가능한지 판단
        let action: BlockAction = isRepeatedPattern ? .markdownHr : .image

        return ClassificationOutput(
            type: .divider,
            headingLevel: nil,
            action: action,
            reason: isRepeatedPattern
                ? "repeated_pattern=\(text.prefix(10))"
                : "thin_horizontal_block, aspect_ratio=\(String(format: "%.1f", aspectRatio))",
            confidence: 0.88
        )
    }
}
