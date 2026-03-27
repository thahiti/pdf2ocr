import Foundation

/// Job 상태
enum JobState: String, Codable, Sendable {
    case queued
    case processing
    case completed
    case failed
}

/// 현재 처리 단계
enum ProcessingStep: String, Codable, Sendable {
    case layout
    case classification
    case ocr
    case assembly
}

/// 처리 진행 상황
struct JobStatus: Codable, Sendable {
    var state: JobState
    var currentPage: Int
    var totalPages: Int
    var currentStep: ProcessingStep?
    var pagesCompleted: [Int]
    var pagesFailed: [Int]
    var error: String?
    var updatedAt: String

    enum CodingKeys: String, CodingKey {
        case state
        case currentPage = "current_page"
        case totalPages = "total_pages"
        case currentStep = "current_step"
        case pagesCompleted = "pages_completed"
        case pagesFailed = "pages_failed"
        case error
        case updatedAt = "updated_at"
    }

    static func initial(totalPages: Int) -> JobStatus {
        JobStatus(
            state: .queued,
            currentPage: 0,
            totalPages: totalPages,
            currentStep: nil,
            pagesCompleted: [],
            pagesFailed: [],
            error: nil,
            updatedAt: ISO8601DateFormatter().string(from: Date())
        )
    }

    mutating func startPage(_ page: Int, step: ProcessingStep) {
        state = .processing
        currentPage = page
        currentStep = step
        updatedAt = ISO8601DateFormatter().string(from: Date())
    }

    mutating func updateStep(_ step: ProcessingStep) {
        currentStep = step
        updatedAt = ISO8601DateFormatter().string(from: Date())
    }

    mutating func completePage(_ page: Int) {
        if !pagesCompleted.contains(page) {
            pagesCompleted.append(page)
        }
        updatedAt = ISO8601DateFormatter().string(from: Date())
    }

    mutating func failPage(_ page: Int, error: String) {
        if !pagesFailed.contains(page) {
            pagesFailed.append(page)
        }
        self.error = error
        updatedAt = ISO8601DateFormatter().string(from: Date())
    }

    mutating func complete() {
        state = .completed
        currentStep = nil
        updatedAt = ISO8601DateFormatter().string(from: Date())
    }

    mutating func fail(_ error: String) {
        state = .failed
        self.error = error
        updatedAt = ISO8601DateFormatter().string(from: Date())
    }
}
