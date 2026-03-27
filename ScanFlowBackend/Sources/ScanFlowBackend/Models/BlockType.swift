import Foundation

/// 문서 블록의 유형
enum BlockType: String, Codable, Sendable, CaseIterable {
    case heading
    case paragraph
    case listItem = "list_item"
    case table
    case formula
    case figure
    case caption
    case divider
    case header
    case footer
    case pageNumber = "page_number"
    case code
    case footnote
    case unknown
}

/// 블록에 대한 처리 방식
enum BlockAction: String, Codable, Sendable {
    case ocr
    case image
    case skip
    case markdownHr = "markdown_hr"
}

/// 블록의 페이지 내 위치 영역
enum PositionZone: String, Codable, Sendable {
    case header
    case body
    case footer
    case margin
}
