import Testing

@testable import ScanFlowBackend

struct TextPostProcessorTests {
    @Test("여러 줄 공백으로 병합")
    func process_multipleLines_joinsWithSpace() {
        let processor = TextPostProcessor(primaryLanguage: "ko")
        let result = processor.process(lines: ["Hello", "World"])
        #expect(result == "Hello World")
    }

    @Test("영어 하이픈 줄바꿈 병합")
    func process_hyphenatedEnglish_mergesWord() {
        let processor = TextPostProcessor(primaryLanguage: "en")
        let result = processor.process(lines: ["micro-", "scope"])
        #expect(result == "microscope")
    }

    @Test("한국어 하이픈 유지")
    func process_hyphenatedKorean_doesNotMerge() {
        let processor = TextPostProcessor(primaryLanguage: "ko")
        let result = processor.process(lines: ["마이크로-", "스코프"])
        #expect(result == "마이크로- 스코프")
    }

    @Test("리거처 정규화")
    func process_ligatures_normalized() {
        let processor = TextPostProcessor()
        let result = processor.process(lines: ["\u{FB01}nd \u{FB02}ow"])
        #expect(result == "find flow")
    }

    @Test("스마트 인용부호 통일")
    func process_smartQuotes_unified() {
        let processor = TextPostProcessor()
        let result = processor.process(lines: ["\u{201C}hello\u{201D}"])
        #expect(result == "\"hello\"")
    }

    @Test("여분 공백 제거")
    func process_extraSpaces_trimmed() {
        let processor = TextPostProcessor()
        let result = processor.process(lines: ["hello   world"])
        #expect(result == "hello world")
    }

    @Test("빈 입력 → 빈 결과")
    func process_emptyInput_returnsEmpty() {
        let processor = TextPostProcessor()
        let result = processor.process(lines: [])
        #expect(result == "")
    }
}
