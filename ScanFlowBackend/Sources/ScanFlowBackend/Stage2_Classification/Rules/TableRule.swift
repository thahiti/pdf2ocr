import Foundation

/// 표 판별 규칙
struct TableRule: ClassificationRule {
    func classify(
        block: LayoutBlock, context: PageContext
    ) -> ClassificationOutput? {
        let text = context.blockTexts[block.id] ?? ""
        guard !text.isEmpty else { return nil }

        // 탭이나 다수의 공백으로 구분된 패턴 감지
        let lines = text.components(separatedBy: "\n")
        guard lines.count >= 3 else { return nil }

        // 파이프(|)나 탭으로 구분된 패턴
        let hasPipes = lines.filter { $0.contains("|") }.count >= 2
        let hasTabs = lines.filter { $0.contains("\t") }.count >= 2

        guard hasPipes || hasTabs else { return nil }

        return ClassificationOutput(
            type: .table,
            headingLevel: nil,
            action: .ocr,
            reason: "grid_pattern_detected, lines=\(lines.count)",
            confidence: 0.8
        )
    }
}
