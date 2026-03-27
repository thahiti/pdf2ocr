import Testing

@testable import ScanFlowBackend

struct MarkdownAssemblerTests {
    let assembler = MarkdownAssembler()

    private func makeBlock(
        id: String, type: BlockType, action: BlockAction,
        headingLevel: Int? = nil, imagePath: String? = nil
    ) -> ClassifiedBlock {
        ClassifiedBlock(
            id: id, type: type, headingLevel: headingLevel,
            action: action, reason: "test", imagePath: imagePath,
            confidence: 0.9
        )
    }

    @Test("heading level 1 → # text")
    func assemble_heading1_producesH1Markdown() {
        let blocks = [makeBlock(id: "b1", type: .heading, action: .ocr, headingLevel: 1)]
        let result = assembler.assemble(
            classifiedBlocks: blocks,
            ocrTexts: ["b1": "Title"],
            readingOrder: ["b1"]
        )
        #expect(result.contains("# Title"))
    }

    @Test("heading level 2 → ## text")
    func assemble_heading2_producesH2Markdown() {
        let blocks = [makeBlock(id: "b1", type: .heading, action: .ocr, headingLevel: 2)]
        let result = assembler.assemble(
            classifiedBlocks: blocks,
            ocrTexts: ["b1": "Subtitle"],
            readingOrder: ["b1"]
        )
        #expect(result.contains("## Subtitle"))
    }

    @Test("paragraph → 텍스트 + 빈 줄")
    func assemble_paragraph_producesText() {
        let blocks = [makeBlock(id: "b1", type: .paragraph, action: .ocr)]
        let result = assembler.assemble(
            classifiedBlocks: blocks,
            ocrTexts: ["b1": "Hello world"],
            readingOrder: ["b1"]
        )
        #expect(result.contains("Hello world\n\n"))
    }

    @Test("list_item → - text")
    func assemble_listItem_producesBullet() {
        let blocks = [makeBlock(id: "b1", type: .listItem, action: .ocr)]
        let result = assembler.assemble(
            classifiedBlocks: blocks,
            ocrTexts: ["b1": "Item one"],
            readingOrder: ["b1"]
        )
        #expect(result.contains("- Item one"))
    }

    @Test("formula → ![수식](path)")
    func assemble_formula_producesImageLink() {
        let blocks = [
            makeBlock(
                id: "b1", type: .formula, action: .image,
                imagePath: "images/block_001_formula.png")
        ]
        let result = assembler.assemble(
            classifiedBlocks: blocks, ocrTexts: [:], readingOrder: ["b1"])
        #expect(result.contains("![수식](images/block_001_formula.png)"))
    }

    @Test("figure → ![그림](path)")
    func assemble_figure_producesImageLink() {
        let blocks = [
            makeBlock(
                id: "b1", type: .figure, action: .image,
                imagePath: "images/block_001_figure.png")
        ]
        let result = assembler.assemble(
            classifiedBlocks: blocks, ocrTexts: [:], readingOrder: ["b1"])
        #expect(result.contains("![그림](images/block_001_figure.png)"))
    }

    @Test("divider → ---")
    func assemble_divider_producesHorizontalRule() {
        let blocks = [makeBlock(id: "b1", type: .divider, action: .markdownHr)]
        let result = assembler.assemble(
            classifiedBlocks: blocks, ocrTexts: [:], readingOrder: ["b1"])
        #expect(result.contains("---"))
    }

    @Test("skip 블록은 제외")
    func assemble_skipBlocks_excluded() {
        let blocks = [
            makeBlock(id: "b1", type: .header, action: .skip),
            makeBlock(id: "b2", type: .paragraph, action: .ocr),
        ]
        let result = assembler.assemble(
            classifiedBlocks: blocks,
            ocrTexts: ["b1": "Header Text", "b2": "Body"],
            readingOrder: ["b1", "b2"]
        )
        #expect(!result.contains("Header Text"))
        #expect(result.contains("Body"))
    }

    @Test("reading order 순서 준수")
    func assemble_readingOrder_respectsBlockOrder() {
        let blocks = [
            makeBlock(id: "b1", type: .paragraph, action: .ocr),
            makeBlock(id: "b2", type: .paragraph, action: .ocr),
        ]
        let result = assembler.assemble(
            classifiedBlocks: blocks,
            ocrTexts: ["b1": "First", "b2": "Second"],
            readingOrder: ["b2", "b1"]
        )
        let firstIndex = result.range(of: "Second")!.lowerBound
        let secondIndex = result.range(of: "First")!.lowerBound
        #expect(firstIndex < secondIndex)
    }

    @Test("각주 페이지 끝 추가")
    func assemble_footnotes_appendedAtEnd() {
        let blocks = [
            makeBlock(id: "b1", type: .paragraph, action: .ocr),
            makeBlock(id: "b2", type: .footnote, action: .ocr),
        ]
        let result = assembler.assemble(
            classifiedBlocks: blocks,
            ocrTexts: ["b1": "Main text", "b2": "Footnote text"],
            readingOrder: ["b1", "b2"]
        )
        #expect(result.contains("[^1]"))
        #expect(result.contains("[^1]: Footnote text"))
    }
}
