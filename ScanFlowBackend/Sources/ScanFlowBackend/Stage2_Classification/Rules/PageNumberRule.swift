import Foundation

/// 페이지 번호 판별 규칙
struct PageNumberRule: ClassificationRule {
    func classify(
        block: LayoutBlock, context: PageContext
    ) -> ClassificationOutput? {
        guard block.positionZone == .footer else { return nil }
        guard block.textLineCount == 1 else { return nil }

        let text = context.blockTexts[block.id]?.trimmingCharacters(
            in: .whitespaces) ?? ""
        guard !text.isEmpty, isPageNumber(text) else {
            return nil
        }

        return ClassificationOutput(
            type: .pageNumber,
            headingLevel: nil,
            action: .skip,
            reason: "footer_zone, numeric_text=\(text)",
            confidence: 0.95
        )
    }

    private func isPageNumber(_ text: String) -> Bool {
        let trimmed = text.trimmingCharacters(in: .whitespaces)
        guard trimmed.count >= 1, trimmed.count <= 4 else { return false }
        return trimmed.allSatisfy(\.isNumber)
    }
}
