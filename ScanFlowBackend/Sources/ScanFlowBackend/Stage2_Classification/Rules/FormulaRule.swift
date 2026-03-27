import Foundation

/// 수식 판별 규칙
struct FormulaRule: ClassificationRule {
    private static let mathSymbols = CharacterSet(
        charactersIn: "∫∑√≤≥∞∂αβγδεζηθικλμνξπρστυφχψω∆∇∈∉∀∃±×÷≈≠≡∝∧∨¬⊂⊃∩∪"
    )

    func classify(
        block: LayoutBlock, context: PageContext
    ) -> ClassificationOutput? {
        let text = context.blockTexts[block.id] ?? ""
        guard !text.isEmpty else { return nil }

        let confidence = Double(block.detectionConfidence)
        let specialCharRatio = computeSpecialCharRatio(text)

        let isLowConfidence = confidence < context.confidenceThreshold
        let isHighSpecialChar = specialCharRatio > 0.3

        guard isLowConfidence || isHighSpecialChar else { return nil }

        return ClassificationOutput(
            type: .formula,
            headingLevel: nil,
            action: .image,
            reason: "confidence=\(String(format: "%.2f", confidence)), special_char_ratio=\(String(format: "%.2f", specialCharRatio))",
            confidence: confidence
        )
    }

    private func computeSpecialCharRatio(_ text: String) -> Double {
        guard !text.isEmpty else { return 0 }
        let specialCount = text.unicodeScalars.filter {
            Self.mathSymbols.contains($0)
        }.count
        return Double(specialCount) / Double(text.count)
    }
}
