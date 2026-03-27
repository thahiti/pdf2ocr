import Foundation

/// 제목 판별 규칙
struct HeadingRule: ClassificationRule {
    func classify(
        block: LayoutBlock, context: PageContext
    ) -> ClassificationOutput? {
        guard context.medianFontHeight > 0 else { return nil }

        let ratio = block.estimatedFontHeight / context.medianFontHeight
        guard ratio > 1.3 else { return nil }
        guard block.textLineCount <= 2 else { return nil }

        let level: Int
        if ratio > 2.0 {
            level = 1
        } else if ratio > 1.5 {
            level = 2
        } else {
            level = 3
        }

        return ClassificationOutput(
            type: .heading,
            headingLevel: level,
            action: .ocr,
            reason: "font_height_ratio=\(String(format: "%.2f", ratio)), lines=\(block.textLineCount)",
            confidence: min(0.95, 0.7 + ratio * 0.1)
        )
    }
}
