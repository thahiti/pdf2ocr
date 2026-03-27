import ArgumentParser
import Foundation

struct ScanFlowBackendCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "scanflow-backend",
        abstract: "PDF를 Markdown으로 변환하는 Backend CLI"
    )

    @Argument(help: "입력 PDF 파일 경로")
    var pdfPath: String

    @Argument(help: "출력 디렉토리 경로")
    var outputDir: String

    @Option(name: .long, help: "처리할 페이지 범위 (예: \"1-10\", \"5,8,12-15\")")
    var pages: String?

    @Option(name: .long, help: "설정 JSON 파일 경로")
    var config: String?

    @Option(name: .long, help: "렌더링 DPI (기본: 300)")
    var dpi: Int = 300

    @Option(name: .long, help: "OCR 언어, 쉼표 구분 (기본: \"ko,en\")")
    var languages: String = "ko,en"

    @Option(name: .long, help: "이미지 폴백 임계값 (기본: 0.6)")
    var confidence: Double = 0.6

    @Flag(name: .long, help: "상세 로그 출력")
    var verbose: Bool = false

    func run() async throws {
        let parsedPages = pages.flatMap(Self.parsePageRange)

        var settings = JobSettings.default
        settings.dpi = dpi
        settings.languages = languages.components(separatedBy: ",")
        settings.confidenceThreshold = confidence

        // 설정 파일이 있으면 오버라이드
        if let configPath = config {
            let url = URL(fileURLWithPath: configPath)
            if let data = try? Data(contentsOf: url),
                let loaded = try? JSONDecoder().decode(
                    JobSettings.self, from: data)
            {
                settings = loaded
            }
        }

        let jobId = UUID().uuidString.lowercased()
        let fileOutputManager = FileOutputManager(
            outputDir: URL(fileURLWithPath: outputDir),
            jobId: jobId
        )

        let pipeline = Pipeline(
            settings: settings,
            fileManager: fileOutputManager,
            verbose: verbose
        )

        try await pipeline.run(
            pdfPath: pdfPath,
            pages: parsedPages
        )
    }

    /// 페이지 범위 문자열을 파싱한다.
    static func parsePageRange(_ input: String) -> [Int] {
        var pages: [Int] = []
        let parts = input.components(separatedBy: ",")

        for part in parts {
            let trimmed = part.trimmingCharacters(in: .whitespaces)
            if trimmed.contains("-") {
                let range = trimmed.components(separatedBy: "-")
                if range.count == 2,
                    let start = Int(range[0].trimmingCharacters(in: .whitespaces)),
                    let end = Int(range[1].trimmingCharacters(in: .whitespaces))
                {
                    pages.append(contentsOf: start...end)
                }
            } else if let page = Int(trimmed) {
                pages.append(page)
            }
        }

        return pages.sorted()
    }
}

ScanFlowBackendCommand.main()
