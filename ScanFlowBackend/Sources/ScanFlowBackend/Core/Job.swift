import Foundation

/// Job 설정
struct JobSettings: Codable, Sendable {
    var dpi: Int
    var languages: [String]
    var recognitionLevel: RecognitionLevel
    var imageFormat: String
    var confidenceThreshold: Double
    var excludeHeaderFooter: Bool
    var headerMarginRatio: Double
    var footerMarginRatio: Double

    enum RecognitionLevel: String, Codable, Sendable {
        case fast
        case accurate
    }

    enum CodingKeys: String, CodingKey {
        case dpi, languages
        case recognitionLevel = "recognition_level"
        case imageFormat = "image_format"
        case confidenceThreshold = "confidence_threshold"
        case excludeHeaderFooter = "exclude_header_footer"
        case headerMarginRatio = "header_margin_ratio"
        case footerMarginRatio = "footer_margin_ratio"
    }

    static let `default` = JobSettings(
        dpi: 300,
        languages: ["ko", "en"],
        recognitionLevel: .accurate,
        imageFormat: "png",
        confidenceThreshold: 0.6,
        excludeHeaderFooter: true,
        headerMarginRatio: 0.08,
        footerMarginRatio: 0.06
    )
}

/// Job 메타데이터
struct Job: Codable, Sendable {
    let jobId: String
    let createdAt: String
    let pdfPath: String
    let totalPages: Int
    let settings: JobSettings

    enum CodingKeys: String, CodingKey {
        case jobId = "job_id"
        case createdAt = "created_at"
        case pdfPath = "pdf_path"
        case totalPages = "total_pages"
        case settings
    }
}
