import Foundation

/// layout.json 직렬화 모델
struct LayoutResult: Codable, Sendable {
    let pageNumber: Int
    let pageSize: PageSize
    let blocks: [LayoutBlock]
    let readingOrder: [String]
    let detectedColumns: Int
    let medianFontHeight: Double
    let processedAt: String

    enum CodingKeys: String, CodingKey {
        case pageNumber = "page_number"
        case pageSize = "page_size"
        case blocks
        case readingOrder = "reading_order"
        case detectedColumns = "detected_columns"
        case medianFontHeight = "median_font_height"
        case processedAt = "processed_at"
    }

    struct PageSize: Codable, Sendable {
        let width: Double
        let height: Double
    }
}

/// classification.json 직렬화 모델
struct ClassificationResult: Codable, Sendable {
    let pageNumber: Int
    let blocks: [ClassifiedBlock]
    let processedAt: String

    enum CodingKeys: String, CodingKey {
        case pageNumber = "page_number"
        case blocks
        case processedAt = "processed_at"
    }
}

/// 중앙값 계산 유틸리티
func median(_ values: [Double]) -> Double {
    guard !values.isEmpty else { return 0 }
    let sorted = values.sorted()
    let count = sorted.count
    if count % 2 == 0 {
        return (sorted[count / 2 - 1] + sorted[count / 2]) / 2.0
    } else {
        return sorted[count / 2]
    }
}
