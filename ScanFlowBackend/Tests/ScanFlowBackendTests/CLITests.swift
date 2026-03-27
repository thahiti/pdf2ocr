import Testing

@testable import ScanFlowBackend

struct CLITests {
    @Test("단일 범위 파싱")
    func parsePageRange_singleRange() {
        let pages = ScanFlowBackendCommand.parsePageRange("1-10")
        #expect(pages == Array(1...10))
    }

    @Test("혼합 범위 파싱")
    func parsePageRange_mixedRange() {
        let pages = ScanFlowBackendCommand.parsePageRange("5,8,12-15")
        #expect(pages == [5, 8, 12, 13, 14, 15])
    }

    @Test("단일 페이지 파싱")
    func parsePageRange_singlePages() {
        let pages = ScanFlowBackendCommand.parsePageRange("3")
        #expect(pages == [3])
    }

    @Test("빈 문자열 파싱")
    func parsePageRange_emptyString() {
        let pages = ScanFlowBackendCommand.parsePageRange("")
        #expect(pages.isEmpty)
    }
}
