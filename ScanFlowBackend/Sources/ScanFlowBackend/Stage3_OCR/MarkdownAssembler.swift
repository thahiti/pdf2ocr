import Foundation

/// 최종 Markdown 조립
struct MarkdownAssembler: Sendable {
    /// 분류된 블록과 OCR 결과를 Markdown으로 조립한다.
    func assemble(
        classifiedBlocks: [ClassifiedBlock],
        ocrTexts: [String: String],
        readingOrder: [String]
    ) -> String {
        var output = ""
        var footnotes: [(index: Int, text: String)] = []
        var footnoteIndex = 1

        for blockId in readingOrder {
            guard let block = classifiedBlocks.first(where: { $0.id == blockId })
            else { continue }

            switch (block.type, block.action) {
            case (.heading, .ocr):
                let prefix = String(
                    repeating: "#", count: block.headingLevel ?? 1)
                let text = ocrTexts[block.id] ?? ""
                output += "\(prefix) \(text)\n\n"

            case (.paragraph, .ocr):
                let text = ocrTexts[block.id] ?? ""
                output += "\(text)\n\n"

            case (.listItem, .ocr):
                let text = ocrTexts[block.id] ?? ""
                output += "- \(text)\n"

            case (.table, .ocr):
                let text = ocrTexts[block.id] ?? ""
                output += buildMarkdownTable(text)
                output += "\n"

            case (.formula, .image):
                if let path = block.imagePath {
                    output += "![수식](\(path))\n\n"
                }

            case (.figure, .image):
                if let path = block.imagePath {
                    output += "![그림](\(path))\n\n"
                }

            case (.divider, _):
                output += "---\n\n"

            case (.caption, .ocr):
                let text = ocrTexts[block.id] ?? ""
                output += "*\(text)*\n\n"

            case (.footnote, .ocr):
                let text = ocrTexts[block.id] ?? ""
                footnotes.append((index: footnoteIndex, text: text))
                output += "[^\(footnoteIndex)]"
                footnoteIndex += 1

            case (.unknown, .image):
                if let path = block.imagePath {
                    output += "![영역](\(path))\n\n"
                }

            case (_, .skip):
                continue

            default:
                let text = ocrTexts[block.id] ?? ""
                if !text.isEmpty {
                    output += "\(text)\n\n"
                } else if let path = block.imagePath {
                    output += "![영역](\(path))\n\n"
                }
            }
        }

        if !footnotes.isEmpty {
            output += "\n---\n"
            for note in footnotes {
                output += "[^\(note.index)]: \(note.text)\n"
            }
        }

        return output
    }

    /// 텍스트를 Markdown 표로 변환한다.
    private func buildMarkdownTable(_ text: String) -> String {
        let lines = text.components(separatedBy: "\n")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }

        guard lines.count >= 2 else { return text + "\n" }

        // 파이프 구분 또는 탭/다중 공백 구분 시도
        let separator: String
        if lines.first?.contains("|") == true {
            separator = "|"
        } else if lines.first?.contains("\t") == true {
            separator = "\t"
        } else {
            separator = "  "
        }

        let rows = lines.map { line in
            line.components(separatedBy: separator)
                .map { $0.trimmingCharacters(in: .whitespaces) }
                .filter { !$0.isEmpty }
        }

        guard let columnCount = rows.first?.count, columnCount > 0 else {
            return text + "\n"
        }

        var result = ""
        for (i, row) in rows.enumerated() {
            let cells = row + Array(
                repeating: "", count: max(0, columnCount - row.count))
            result += "| " + cells.prefix(columnCount).joined(separator: " | ")
                + " |\n"
            if i == 0 {
                result +=
                    "|"
                    + Array(repeating: "---", count: columnCount).joined(
                        separator: "|") + "|\n"
            }
        }

        return result
    }
}
