import Foundation

/// Header/Footer 판별 규칙
///
/// positionZone은 BlockClusterer가 픽셀 좌표 기준으로 이미 결정한 값이므로
/// normalizedBox(Vision 좌표)보다 positionZone을 우선 확인한다.
struct HeaderFooterRule: ClassificationRule {
    func classify(
        block: LayoutBlock, context: PageContext
    ) -> ClassificationOutput? {
        // positionZone 우선 확인 (픽셀 좌표 기반, 이미 계산됨)
        if block.positionZone == .header {
            return ClassificationOutput(
                type: .header,
                headingLevel: nil,
                action: .skip,
                reason: "position_zone=header",
                confidence: 0.9
            )
        }

        if block.positionZone == .footer {
            return ClassificationOutput(
                type: .footer,
                headingLevel: nil,
                action: .skip,
                reason: "position_zone=footer",
                confidence: 0.9
            )
        }

        return nil
    }
}
