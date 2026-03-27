import Foundation

/// OCR 텍스트 후처리
struct TextPostProcessor: Sendable {
    let primaryLanguage: String

    init(primaryLanguage: String = "ko") {
        self.primaryLanguage = primaryLanguage
    }

    /// OCR 결과 라인들을 후처리한다.
    func process(lines: [String]) -> String {
        guard !lines.isEmpty else { return "" }

        var result = lines
        result = mergeHyphens(result)
        result = result.map(normalizeLigatures)
        result = result.map(unifyQuotes)
        result = result.map(cleanWhitespace)

        return result.joined(separator: " ")
    }

    /// 하이픈 줄바꿈 처리 (영어만)
    private func mergeHyphens(_ lines: [String]) -> [String] {
        guard primaryLanguage != "ko" else { return lines }

        var merged: [String] = []
        var i = 0
        while i < lines.count {
            var line = lines[i]
            if line.hasSuffix("-") && i + 1 < lines.count {
                line = String(line.dropLast()) + lines[i + 1]
                i += 1
            }
            merged.append(line)
            i += 1
        }
        return merged
    }

    /// 리거처 정규화
    private func normalizeLigatures(_ text: String) -> String {
        text.replacingOccurrences(of: "\u{FB01}", with: "fi")
            .replacingOccurrences(of: "\u{FB02}", with: "fl")
            .replacingOccurrences(of: "\u{FB03}", with: "ffi")
            .replacingOccurrences(of: "\u{FB04}", with: "ffl")
    }

    /// 인용부호 통일
    private func unifyQuotes(_ text: String) -> String {
        text.replacingOccurrences(of: "\u{201C}", with: "\"")
            .replacingOccurrences(of: "\u{201D}", with: "\"")
            .replacingOccurrences(of: "\u{2018}", with: "'")
            .replacingOccurrences(of: "\u{2019}", with: "'")
    }

    /// 불필요한 공백 정리
    private func cleanWhitespace(_ text: String) -> String {
        text.replacingOccurrences(
            of: "\\s+",
            with: " ",
            options: .regularExpression
        ).trimmingCharacters(in: .whitespaces)
    }
}
