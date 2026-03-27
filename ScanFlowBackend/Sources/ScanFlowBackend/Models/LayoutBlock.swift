import Foundation

/// 레이아웃 감지 단계에서 생성되는 블록
struct LayoutBlock: Codable, Sendable, Identifiable, Equatable {
    let id: String
    let boundingBox: BoundingBox
    let normalizedBox: NormalizedBox
    let detectionConfidence: Double
    let estimatedFontHeight: Double
    let textLineCount: Int
    let positionZone: PositionZone

    enum CodingKeys: String, CodingKey {
        case id
        case boundingBox = "bounding_box"
        case normalizedBox = "normalized_box"
        case detectionConfidence = "detection_confidence"
        case estimatedFontHeight = "estimated_font_height"
        case textLineCount = "text_line_count"
        case positionZone = "position_zone"
    }
}
