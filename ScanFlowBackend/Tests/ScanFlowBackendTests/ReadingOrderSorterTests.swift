import Testing

@testable import ScanFlowBackend

struct ReadingOrderSorterTests {
    let sorter = ReadingOrderSorter()

    private func makeBlock(id: String, x: Double, y: Double, width: Double = 800) -> LayoutBlock {
        LayoutBlock(
            id: id,
            boundingBox: BoundingBox(x: x, y: y, width: width, height: 50),
            normalizedBox: NormalizedBox(x: 0.1, y: 0.5, width: 0.3, height: 0.01),
            detectionConfidence: 0.9,
            estimatedFontHeight: 28,
            textLineCount: 1,
            positionZone: .body
        )
    }

    @Test("1단 Y순 정렬")
    func sort_singleColumn_sortsByYAscending() {
        let blocks = [
            makeBlock(id: "c", x: 100, y: 300),
            makeBlock(id: "a", x: 100, y: 100),
            makeBlock(id: "b", x: 100, y: 200),
        ]
        let single = ColumnInfo(columnCount: 1, columnBoundaryX: nil)
        let order = sorter.sort(blocks: blocks, columnInfo: single)
        #expect(order == ["a", "b", "c"])
    }

    @Test("2단 좌→우 정렬")
    func sort_twoColumns_leftThenRight() {
        let blocks = [
            makeBlock(id: "r1", x: 1400, y: 100),
            makeBlock(id: "l1", x: 100, y: 100),
            makeBlock(id: "l2", x: 100, y: 200),
            makeBlock(id: "r2", x: 1400, y: 200),
        ]
        let two = ColumnInfo(columnCount: 2, columnBoundaryX: 1240)
        let order = sorter.sort(blocks: blocks, columnInfo: two)
        #expect(order == ["l1", "l2", "r1", "r2"])
    }

    @Test("2단 전체폭 블록 우선")
    func sort_twoColumns_fullWidthBlockFirst() {
        let blocks = [
            makeBlock(id: "full", x: 100, y: 50, width: 2200),
            makeBlock(id: "l1", x: 100, y: 200),
            makeBlock(id: "r1", x: 1400, y: 200),
        ]
        let two = ColumnInfo(columnCount: 2, columnBoundaryX: 1240)
        let order = sorter.sort(blocks: blocks, columnInfo: two)
        #expect(order.first == "full")
    }

    @Test("빈 블록 → 빈 결과")
    func sort_emptyBlocks_returnsEmpty() {
        let single = ColumnInfo(columnCount: 1, columnBoundaryX: nil)
        let order = sorter.sort(blocks: [], columnInfo: single)
        #expect(order.isEmpty)
    }
}
