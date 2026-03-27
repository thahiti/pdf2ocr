import Foundation

/// 그림 영역 판별 규칙
struct FigureRule: ClassificationRule {
    func classify(
        block: LayoutBlock, context: PageContext
    ) -> ClassificationOutput? {
        let pageArea = context.pageWidth * context.pageHeight
        guard pageArea > 0 else { return nil }

        let blockArea = block.boundingBox.area
        let areaRatio = blockArea / pageArea

        // 면적 5% 이상이고 텍스트가 거의 없는 블록
        guard areaRatio > 0.05 else { return nil }

        let text = context.blockTexts[block.id] ?? ""
        let textCoverage = Double(text.count) / max(1, blockArea / 1000)

        guard textCoverage < 0.1 else { return nil }

        return ClassificationOutput(
            type: .figure,
            headingLevel: nil,
            action: .image,
            reason: "area_ratio=\(String(format: "%.3f", areaRatio)), text_coverage=\(String(format: "%.3f", textCoverage))",
            confidence: 0.85
        )
    }
}
