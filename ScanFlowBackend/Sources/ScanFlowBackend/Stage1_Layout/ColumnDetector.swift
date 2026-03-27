import Foundation

/// 컬럼 감지 결과
struct ColumnInfo: Sendable, Equatable {
    let columnCount: Int
    let columnBoundaryX: Double?
}

/// 단/다단 조판을 감지
struct ColumnDetector: Sendable {
    /// 블록들의 X 중심점을 분석하여 컬럼 수를 감지한다.
    func detect(blocks: [LayoutBlock], pageWidth: Double) -> ColumnInfo {
        let bodyBlocks = blocks.filter { $0.positionZone == .body }
        guard bodyBlocks.count >= 4 else {
            return ColumnInfo(columnCount: 1, columnBoundaryX: nil)
        }

        let centerXs = bodyBlocks.map(\.boundingBox.midX)

        // K-means k=2
        let (cluster1, cluster2) = kMeans2(centerXs)
        guard !cluster1.isEmpty, !cluster2.isEmpty else {
            return ColumnInfo(columnCount: 1, columnBoundaryX: nil)
        }

        let mean1 = cluster1.reduce(0, +) / Double(cluster1.count)
        let mean2 = cluster2.reduce(0, +) / Double(cluster2.count)
        let gap = abs(mean1 - mean2)

        let minClusterSize = min(cluster1.count, cluster2.count)
        let totalBlocks = bodyBlocks.count

        if gap > pageWidth * 0.25
            && Double(minClusterSize) > Double(totalBlocks) * 0.2
        {
            let boundary = (mean1 + mean2) / 2.0
            return ColumnInfo(columnCount: 2, columnBoundaryX: boundary)
        }

        return ColumnInfo(columnCount: 1, columnBoundaryX: nil)
    }

    private func kMeans2(_ values: [Double]) -> ([Double], [Double]) {
        guard values.count >= 2 else { return (values, []) }

        let sorted = values.sorted()
        var center1 = sorted[sorted.count / 4]
        var center2 = sorted[sorted.count * 3 / 4]

        for _ in 0..<10 {
            var group1: [Double] = []
            var group2: [Double] = []

            for v in values {
                if abs(v - center1) <= abs(v - center2) {
                    group1.append(v)
                } else {
                    group2.append(v)
                }
            }

            guard !group1.isEmpty, !group2.isEmpty else { break }

            let newCenter1 = group1.reduce(0, +) / Double(group1.count)
            let newCenter2 = group2.reduce(0, +) / Double(group2.count)

            if abs(newCenter1 - center1) < 1.0
                && abs(newCenter2 - center2) < 1.0
            {
                return (group1, group2)
            }

            center1 = newCenter1
            center2 = newCenter2
        }

        var group1: [Double] = []
        var group2: [Double] = []
        for v in values {
            if abs(v - center1) <= abs(v - center2) {
                group1.append(v)
            } else {
                group2.append(v)
            }
        }
        return (group1, group2)
    }
}
