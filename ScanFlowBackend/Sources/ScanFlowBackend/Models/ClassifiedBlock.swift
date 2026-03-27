import Foundation

/// 분류 단계에서 생성되는 블록
struct ClassifiedBlock: Codable, Sendable, Identifiable, Equatable {
    let id: String
    let type: BlockType
    let headingLevel: Int?
    let action: BlockAction
    let reason: String
    let imagePath: String?
    let confidence: Double

    enum CodingKeys: String, CodingKey {
        case id
        case type
        case headingLevel = "heading_level"
        case action
        case reason
        case imagePath = "image_path"
        case confidence
    }
}
