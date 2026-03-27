import Testing

@testable import ScanFlowBackend

// MARK: - BlockClassifier Tests

struct BlockClassifierTests {
    @Test("규칙 체인 순서 적용 — 첫 매칭 승")
    func classify_appliesRulesInOrder_firstMatchWins() {
        let block = LayoutBlock(
            id: "b1",
            boundingBox: BoundingBox(x: 100, y: 10, width: 800, height: 30),
            normalizedBox: NormalizedBox(x: 0.04, y: 0.95, width: 0.3, height: 0.01),
            detectionConfidence: 0.9,
            estimatedFontHeight: 28,
            textLineCount: 1,
            positionZone: .header
        )
        let classifier = BlockClassifier()
        let result = classifier.classify(block: block, context: .default)
        #expect(result.type == .header)
        #expect(result.action == .skip)
    }

    @Test("미매칭 → paragraph 기본값")
    func classify_noRuleMatches_defaultsToParagraph() {
        let block = LayoutBlock(
            id: "b1",
            boundingBox: BoundingBox(x: 100, y: 500, width: 800, height: 30),
            normalizedBox: NormalizedBox(x: 0.04, y: 0.5, width: 0.3, height: 0.01),
            detectionConfidence: 0.9,
            estimatedFontHeight: 28,
            textLineCount: 3,
            positionZone: .body
        )
        let classifier = BlockClassifier()
        let result = classifier.classify(block: block, context: .default)
        #expect(result.type == .paragraph)
        #expect(result.action == .ocr)
    }
}

// MARK: - HeaderFooterRule Tests

struct HeaderFooterRuleTests {
    let rule = HeaderFooterRule()

    @Test("상단 영역 → header")
    func classify_blockInHeaderZone_returnsHeader() {
        let block = LayoutBlock(
            id: "b1",
            boundingBox: BoundingBox(x: 100, y: 10, width: 800, height: 30),
            normalizedBox: NormalizedBox(x: 0.04, y: 0.97, width: 0.3, height: 0.01),
            detectionConfidence: 0.9,
            estimatedFontHeight: 20,
            textLineCount: 1,
            positionZone: .header
        )
        let result = rule.classify(block: block, context: .default)
        #expect(result?.type == .header)
        #expect(result?.action == .skip)
    }

    @Test("하단 영역 → footer")
    func classify_blockInFooterZone_returnsFooter() {
        let block = LayoutBlock(
            id: "b1",
            boundingBox: BoundingBox(x: 100, y: 3400, width: 800, height: 30),
            normalizedBox: NormalizedBox(x: 0.04, y: 0.01, width: 0.3, height: 0.04),
            detectionConfidence: 0.9,
            estimatedFontHeight: 20,
            textLineCount: 1,
            positionZone: .footer
        )
        // maxY = 0.01 + 0.04 = 0.05 → > (1 - 0.06) is false, but positionZone == .footer triggers
        let result = rule.classify(block: block, context: .default)
        #expect(result?.type == .footer)
        #expect(result?.action == .skip)
    }

    @Test("body 영역 → nil")
    func classify_blockInBodyZone_returnsNil() {
        let block = LayoutBlock(
            id: "b1",
            boundingBox: BoundingBox(x: 100, y: 500, width: 800, height: 30),
            normalizedBox: NormalizedBox(x: 0.04, y: 0.5, width: 0.3, height: 0.01),
            detectionConfidence: 0.9,
            estimatedFontHeight: 28,
            textLineCount: 1,
            positionZone: .body
        )
        let result = rule.classify(block: block, context: .default)
        #expect(result == nil)
    }
}

// MARK: - PageNumberRule Tests

struct PageNumberRuleTests {
    let rule = PageNumberRule()

    @Test("footer 영역 숫자 → page_number")
    func classify_footerSingleDigit_returnsPageNumber() {
        let block = LayoutBlock(
            id: "b1",
            boundingBox: BoundingBox(x: 1200, y: 3400, width: 80, height: 20),
            normalizedBox: NormalizedBox(x: 0.48, y: 0.01, width: 0.03, height: 0.006),
            detectionConfidence: 0.95,
            estimatedFontHeight: 18,
            textLineCount: 1,
            positionZone: .footer
        )
        let context = PageContext(
            medianFontHeight: 28, pageWidth: 2480, pageHeight: 3508,
            headerMarginRatio: 0.08, footerMarginRatio: 0.06,
            confidenceThreshold: 0.6,
            blockTexts: ["b1": "42"]
        )
        let result = rule.classify(block: block, context: context)
        #expect(result?.type == .pageNumber)
        #expect(result?.action == .skip)
    }

    @Test("5자리 숫자 → nil")
    func classify_footerFiveDigits_returnsNil() {
        let block = LayoutBlock(
            id: "b1",
            boundingBox: BoundingBox(x: 1200, y: 3400, width: 80, height: 20),
            normalizedBox: NormalizedBox(x: 0.48, y: 0.01, width: 0.03, height: 0.006),
            detectionConfidence: 0.95,
            estimatedFontHeight: 18,
            textLineCount: 1,
            positionZone: .footer
        )
        let context = PageContext(
            medianFontHeight: 28, pageWidth: 2480, pageHeight: 3508,
            headerMarginRatio: 0.08, footerMarginRatio: 0.06,
            confidenceThreshold: 0.6,
            blockTexts: ["b1": "12345"]
        )
        let result = rule.classify(block: block, context: context)
        #expect(result == nil)
    }

    @Test("body 영역 숫자 → nil")
    func classify_bodyZoneNumber_returnsNil() {
        let block = LayoutBlock(
            id: "b1",
            boundingBox: BoundingBox(x: 100, y: 500, width: 80, height: 20),
            normalizedBox: NormalizedBox(x: 0.04, y: 0.5, width: 0.03, height: 0.006),
            detectionConfidence: 0.95,
            estimatedFontHeight: 18,
            textLineCount: 1,
            positionZone: .body
        )
        let context = PageContext(
            medianFontHeight: 28, pageWidth: 2480, pageHeight: 3508,
            headerMarginRatio: 0.08, footerMarginRatio: 0.06,
            confidenceThreshold: 0.6,
            blockTexts: ["b1": "42"]
        )
        let result = rule.classify(block: block, context: context)
        #expect(result == nil)
    }
}

// MARK: - HeadingRule Tests

struct HeadingRuleTests {
    let rule = HeadingRule()
    let defaultContext = PageContext.default

    private func makeBlock(fontHeight: Double, lines: Int = 1) -> LayoutBlock {
        LayoutBlock(
            id: "b1",
            boundingBox: BoundingBox(x: 100, y: 200, width: 800, height: fontHeight),
            normalizedBox: NormalizedBox(x: 0.04, y: 0.5, width: 0.3, height: 0.01),
            detectionConfidence: 0.9,
            estimatedFontHeight: fontHeight,
            textLineCount: lines,
            positionZone: .body
        )
    }

    @Test("2배 폰트 → H1")
    func classify_fontHeight2xMedian_returnsHeadingLevel1() {
        let block = makeBlock(fontHeight: 58)  // 28 * 2.07
        let result = rule.classify(block: block, context: defaultContext)
        #expect(result?.type == .heading)
        #expect(result?.headingLevel == 1)
    }

    @Test("1.6배 폰트 → H2")
    func classify_fontHeight1_6xMedian_returnsHeadingLevel2() {
        let block = makeBlock(fontHeight: 45)  // 28 * 1.6
        let result = rule.classify(block: block, context: defaultContext)
        #expect(result?.type == .heading)
        #expect(result?.headingLevel == 2)
    }

    @Test("1.4배 폰트 → H3")
    func classify_fontHeight1_4xMedian_returnsHeadingLevel3() {
        let block = makeBlock(fontHeight: 39)  // 28 * 1.39
        let result = rule.classify(block: block, context: defaultContext)
        #expect(result?.type == .heading)
        #expect(result?.headingLevel == 3)
    }

    @Test("동일 크기 → nil")
    func classify_fontHeightEqualMedian_returnsNil() {
        let block = makeBlock(fontHeight: 28)
        let result = rule.classify(block: block, context: defaultContext)
        #expect(result == nil)
    }

    @Test("heading action은 ocr")
    func classify_heading_actionIsOcr() {
        let block = makeBlock(fontHeight: 58)
        let result = rule.classify(block: block, context: defaultContext)
        #expect(result?.action == .ocr)
    }
}

// MARK: - DividerRule Tests

struct DividerRuleTests {
    let rule = DividerRule()

    @Test("반복 대시 → divider")
    func classify_repeatedDashes_returnsDivider() {
        let block = LayoutBlock(
            id: "b1",
            boundingBox: BoundingBox(x: 100, y: 500, width: 2000, height: 5),
            normalizedBox: NormalizedBox(x: 0.04, y: 0.5, width: 0.8, height: 0.001),
            detectionConfidence: 0.9,
            estimatedFontHeight: 5,
            textLineCount: 1,
            positionZone: .body
        )
        let context = PageContext(
            medianFontHeight: 28, pageWidth: 2480, pageHeight: 3508,
            headerMarginRatio: 0.08, footerMarginRatio: 0.06,
            confidenceThreshold: 0.6,
            blockTexts: ["b1": "---"]
        )
        let result = rule.classify(block: block, context: context)
        #expect(result?.type == .divider)
    }

    @Test("일반 텍스트 → nil")
    func classify_normalTextBlock_returnsNil() {
        let block = LayoutBlock(
            id: "b1",
            boundingBox: BoundingBox(x: 100, y: 500, width: 800, height: 30),
            normalizedBox: NormalizedBox(x: 0.04, y: 0.5, width: 0.3, height: 0.01),
            detectionConfidence: 0.9,
            estimatedFontHeight: 28,
            textLineCount: 1,
            positionZone: .body
        )
        let context = PageContext(
            medianFontHeight: 28, pageWidth: 2480, pageHeight: 3508,
            headerMarginRatio: 0.08, footerMarginRatio: 0.06,
            confidenceThreshold: 0.6,
            blockTexts: ["b1": "Hello World"]
        )
        let result = rule.classify(block: block, context: context)
        #expect(result == nil)
    }
}
