import Testing

@testable import ScanFlowBackend

struct ColumnDetectorTests {
    let detector = ColumnDetector()
    let pageWidth: Double = 2480

    private func makeBlock(
        id: String, midX: Double, y: Double = 500
    ) -> LayoutBlock {
        LayoutBlock(
            id: id,
            boundingBox: BoundingBox(
                x: midX - 400, y: y, width: 800, height: 50),
            normalizedBox: NormalizedBox(x: 0.1, y: 0.5, width: 0.3, height: 0.01),
            detectionConfidence: 0.9,
            estimatedFontHeight: 28,
            textLineCount: 1,
            positionZone: .body
        )
    }

    @Test("중앙 정렬 블록 → 1단")
    func detect_allBlocksCentered_returnsSingleColumn() {
        let blocks = (0..<6).map {
            makeBlock(id: "b\($0)", midX: 1240 + Double.random(in: -50...50))
        }
        let result = detector.detect(blocks: blocks, pageWidth: pageWidth)
        #expect(result.columnCount == 1)
        #expect(result.columnBoundaryX == nil)
    }

    @Test("좌/우 분리 블록 → 2단")
    func detect_twoDistinctGroups_returnsTwoColumns() {
        let left = (0..<4).map { makeBlock(id: "l\($0)", midX: 600, y: Double($0) * 100) }
        let right = (0..<4).map { makeBlock(id: "r\($0)", midX: 1880, y: Double($0) * 100) }
        let result = detector.detect(
            blocks: left + right, pageWidth: pageWidth)
        #expect(result.columnCount == 2)
        #expect(result.columnBoundaryX != nil)
    }

    @Test("소수 클러스터 < 20% → 1단")
    func detect_smallMinorCluster_returnsSingleColumn() {
        var blocks = (0..<8).map { makeBlock(id: "c\($0)", midX: 1240) }
        blocks.append(makeBlock(id: "outlier", midX: 200))
        let result = detector.detect(blocks: blocks, pageWidth: pageWidth)
        #expect(result.columnCount == 1)
    }

    @Test("빈 블록 → 1단")
    func detect_emptyBlocks_returnsSingleColumn() {
        let result = detector.detect(blocks: [], pageWidth: pageWidth)
        #expect(result.columnCount == 1)
    }
}
