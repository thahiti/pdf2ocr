import Foundation

/// 작업 디렉토리 생성 및 파일 I/O 관리
struct FileOutputManager: Sendable {
    let outputDir: URL
    let jobId: String

    var jobDir: URL { outputDir.appending(path: jobId) }
    var pagesDir: URL { jobDir.appending(path: "pages") }
    var resultDir: URL { jobDir.appending(path: "result") }
    var resultImagesDir: URL { resultDir.appending(path: "images") }

    func pageDir(for pageNumber: Int) -> URL {
        pagesDir.appending(path: String(format: "page_%03d", pageNumber))
    }

    func pageImagesDir(for pageNumber: Int) -> URL {
        pageDir(for: pageNumber).appending(path: "images")
    }

    /// 작업 디렉토리 구조를 생성한다.
    func createDirectoryStructure(totalPages: Int) throws {
        let fm = FileManager.default
        try fm.createDirectory(at: jobDir, withIntermediateDirectories: true)
        try fm.createDirectory(at: resultDir, withIntermediateDirectories: true)
        try fm.createDirectory(at: resultImagesDir, withIntermediateDirectories: true)

        for page in 1...totalPages {
            try fm.createDirectory(
                at: pageImagesDir(for: page),
                withIntermediateDirectories: true
            )
        }
    }

    /// job.json을 저장한다.
    func writeJob(_ job: Job) throws {
        let data = try JSONEncoder.pretty.encode(job)
        try data.write(to: jobDir.appending(path: "job.json"))
    }

    /// status.json을 저장한다.
    func writeStatus(_ status: JobStatus) throws {
        let data = try JSONEncoder.pretty.encode(status)
        try data.write(to: jobDir.appending(path: "status.json"))
    }

    /// layout.json을 저장한다.
    func writeLayout(_ result: LayoutResult, pageNumber: Int) throws {
        let data = try JSONEncoder.pretty.encode(result)
        let path = pageDir(for: pageNumber).appending(path: "layout.json")
        try data.write(to: path)
    }

    /// classification.json을 저장한다.
    func writeClassification(
        _ result: ClassificationResult,
        pageNumber: Int
    ) throws {
        let data = try JSONEncoder.pretty.encode(result)
        let path = pageDir(for: pageNumber).appending(path: "classification.json")
        try data.write(to: path)
    }

    /// page.md를 저장한다.
    func writePageMarkdown(_ markdown: String, pageNumber: Int) throws {
        let path = pageDir(for: pageNumber).appending(path: "page.md")
        try markdown.write(to: path, atomically: true, encoding: .utf8)
    }

    /// full_document.md를 저장한다.
    func writeFullDocument(_ markdown: String) throws {
        let path = resultDir.appending(path: "full_document.md")
        try markdown.write(to: path, atomically: true, encoding: .utf8)
    }
}

extension JSONEncoder {
    static let pretty: JSONEncoder = {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return encoder
    }()
}
