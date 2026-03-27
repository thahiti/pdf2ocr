import Foundation
import Testing

@testable import ScanFlowBackend

struct FileOutputManagerTests {
    let testDir = URL(fileURLWithPath: NSTemporaryDirectory())
        .appending(path: "scanflow_test_\(UUID().uuidString)")

    @Test("작업 디렉토리 구조 생성")
    func createJobDirectory_validPath_createsStructure() throws {
        let manager = FileOutputManager(outputDir: testDir, jobId: "test-job")
        try manager.createDirectoryStructure(totalPages: 3)

        let fm = FileManager.default
        #expect(fm.fileExists(atPath: manager.jobDir.path()))
        #expect(fm.fileExists(atPath: manager.pagesDir.path()))
        #expect(fm.fileExists(atPath: manager.resultDir.path()))

        // cleanup
        try? fm.removeItem(at: testDir)
    }

    @Test("페이지 서브디렉토리 생성")
    func createJobDirectory_createsPageSubdirectories() throws {
        let manager = FileOutputManager(outputDir: testDir, jobId: "test-job")
        try manager.createDirectoryStructure(totalPages: 2)

        let fm = FileManager.default
        #expect(fm.fileExists(atPath: manager.pageDir(for: 1).path()))
        #expect(fm.fileExists(atPath: manager.pageDir(for: 2).path()))
        #expect(fm.fileExists(atPath: manager.pageImagesDir(for: 1).path()))

        try? fm.removeItem(at: testDir)
    }

    @Test("job.json 파일 생성 및 내용 검증")
    func createJobDirectory_writesJobJson() throws {
        let manager = FileOutputManager(outputDir: testDir, jobId: "test-job")
        try manager.createDirectoryStructure(totalPages: 1)

        let job = Job(
            jobId: "test-job",
            createdAt: "2026-03-27T10:00:00+09:00",
            pdfPath: "/tmp/test.pdf",
            totalPages: 1,
            settings: .default
        )
        try manager.writeJob(job)

        let data = try Data(
            contentsOf: manager.jobDir.appending(path: "job.json"))
        let decoded = try JSONDecoder().decode(Job.self, from: data)
        #expect(decoded.jobId == "test-job")
        #expect(decoded.totalPages == 1)

        try? FileManager.default.removeItem(at: testDir)
    }

    @Test("status.json 파일 기록 및 유효성")
    func statusUpdate_writesToFile_validJson() throws {
        let manager = FileOutputManager(outputDir: testDir, jobId: "test-job")
        try manager.createDirectoryStructure(totalPages: 1)

        let status = JobStatus.initial(totalPages: 5)
        try manager.writeStatus(status)

        let data = try Data(
            contentsOf: manager.jobDir.appending(path: "status.json"))
        let decoded = try JSONDecoder().decode(JobStatus.self, from: data)
        #expect(decoded.state == .queued)
        #expect(decoded.totalPages == 5)

        try? FileManager.default.removeItem(at: testDir)
    }
}
