import Foundation

/// 읽기 순서를 결정
struct ReadingOrderSorter: Sendable {
    /// 블록들의 읽기 순서를 결정하여 블록 ID 배열을 반환한다.
    func sort(
        blocks: [LayoutBlock], columnInfo: ColumnInfo
    ) -> [String] {
        guard !blocks.isEmpty else { return [] }

        if columnInfo.columnCount == 1 {
            return blocks
                .sorted { $0.boundingBox.y < $1.boundingBox.y }
                .map(\.id)
        }

        guard let boundary = columnInfo.columnBoundaryX else {
            return blocks.sorted { $0.boundingBox.y < $1.boundingBox.y }.map(\.id)
        }

        // 전체폭 블록: 양쪽 컬럼에 걸치는 블록
        let pageWidth = blocks.map(\.boundingBox.maxX).max() ?? boundary * 2
        let fullWidthThreshold = pageWidth * 0.6

        var fullWidth: [LayoutBlock] = []
        var leftColumn: [LayoutBlock] = []
        var rightColumn: [LayoutBlock] = []

        for block in blocks {
            if block.boundingBox.width > fullWidthThreshold {
                fullWidth.append(block)
            } else if block.boundingBox.midX < boundary {
                leftColumn.append(block)
            } else {
                rightColumn.append(block)
            }
        }

        // 전체폭(상단) → 좌측(Y순) → 우측(Y순) → 전체폭(하단)
        let topFullWidth = fullWidth
            .filter { $0.boundingBox.y < (leftColumn.first?.boundingBox.y ?? .infinity) }
            .sorted { $0.boundingBox.y < $1.boundingBox.y }

        let bottomFullWidth = fullWidth
            .filter { !topFullWidth.map(\.id).contains($0.id) }
            .sorted { $0.boundingBox.y < $1.boundingBox.y }

        let sortedLeft = leftColumn.sorted { $0.boundingBox.y < $1.boundingBox.y }
        let sortedRight = rightColumn.sorted { $0.boundingBox.y < $1.boundingBox.y }

        return (topFullWidth + sortedLeft + sortedRight + bottomFullWidth).map(\.id)
    }
}
