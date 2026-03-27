import Foundation
import Testing

@testable import ScanFlowBackend

struct JobTests {
    @Test("JobSettings 기본값이 PRD 값과 일치")
    func jobSettings_defaults_matchPRDValues() {
        let defaults = JobSettings.default
        #expect(defaults.dpi == 300)
        #expect(defaults.languages == ["ko", "en"])
        #expect(defaults.recognitionLevel == .accurate)
        #expect(defaults.imageFormat == "png")
        #expect(defaults.confidenceThreshold == 0.6)
        #expect(defaults.excludeHeaderFooter == true)
        #expect(defaults.headerMarginRatio == 0.08)
        #expect(defaults.footerMarginRatio == 0.06)
    }

    @Test("JobSettings JSON 왕복")
    func jobSettings_codable_roundTrip() throws {
        let settings = JobSettings.default
        let data = try JSONEncoder().encode(settings)
        let decoded = try JSONDecoder().decode(JobSettings.self, from: data)
        #expect(decoded.dpi == settings.dpi)
        #expect(decoded.languages == settings.languages)
        #expect(decoded.confidenceThreshold == settings.confidenceThreshold)
    }

    @Test("JobStatus JSON 왕복")
    func jobStatus_codable_roundTrip() throws {
        let status = JobStatus.initial(totalPages: 10)
        let data = try JSONEncoder().encode(status)
        let decoded = try JSONDecoder().decode(JobStatus.self, from: data)
        #expect(decoded.state == .queued)
        #expect(decoded.totalPages == 10)
        #expect(decoded.pagesCompleted.isEmpty)
    }

    @Test("Job JSON 왕복")
    func job_codable_roundTrip() throws {
        let job = Job(
            jobId: "test-id",
            createdAt: "2026-03-27T10:00:00+09:00",
            pdfPath: "/tmp/test.pdf",
            totalPages: 5,
            settings: .default
        )
        let data = try JSONEncoder().encode(job)
        let decoded = try JSONDecoder().decode(Job.self, from: data)
        #expect(decoded.jobId == "test-id")
        #expect(decoded.totalPages == 5)
    }
}
