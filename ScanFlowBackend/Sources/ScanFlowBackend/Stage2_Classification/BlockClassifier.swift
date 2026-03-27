import Foundation

/// 영역 분류 진입점 — 규칙 체인을 순서대로 적용
struct BlockClassifier: Sendable {
    let rules: [any ClassificationRule]

    /// PRD 기준 기본 규칙 체인 (우선순위 순)
    static let defaultRules: [any ClassificationRule] = [
        HeaderFooterRule(),
        PageNumberRule(),
        DividerRule(),
        HeadingRule(),
        FormulaRule(),
        FigureRule(),
        TableRule(),
    ]

    init(rules: [any ClassificationRule]? = nil) {
        self.rules = rules ?? Self.defaultRules
    }

    /// 블록을 분류한다. 첫 매칭 규칙 승.
    func classify(
        block: LayoutBlock, context: PageContext
    ) -> ClassifiedBlock {
        for rule in rules {
            if let output = rule.classify(block: block, context: context) {
                return ClassifiedBlock(
                    id: block.id,
                    type: output.type,
                    headingLevel: output.headingLevel,
                    action: output.action,
                    reason: output.reason,
                    imagePath: nil,
                    confidence: output.confidence
                )
            }
        }

        // 기본값: paragraph + OCR
        return ClassifiedBlock(
            id: block.id,
            type: .paragraph,
            headingLevel: nil,
            action: .ocr,
            reason: "default_paragraph",
            imagePath: nil,
            confidence: block.detectionConfidence
        )
    }

    /// 페이지 전체 블록을 분류한다.
    func classifyAll(
        blocks: [LayoutBlock], context: PageContext
    ) -> [ClassifiedBlock] {
        blocks.map { classify(block: $0, context: context) }
    }
}
