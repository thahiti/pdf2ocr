import Foundation

/// 인접 바운딩 박스를 클러스터링하여 LayoutBlock으로 병합
struct BlockClusterer: Sendable {
    let headerMarginRatio: Double
    let footerMarginRatio: Double

    init(
        headerMarginRatio: Double = 0.08,
        footerMarginRatio: Double = 0.06
    ) {
        self.headerMarginRatio = headerMarginRatio
        self.footerMarginRatio = footerMarginRatio
    }

    /// 텍스트 관측값을 블록으로 클러스터링한다.
    func cluster(
        observations: [TextObservation],
        pageWidth: Double,
        pageHeight: Double
    ) -> [LayoutBlock] {
        guard !observations.isEmpty else { return [] }

        // 픽셀 좌표로 변환 후 Y순 정렬
        let sorted = observations
            .map { obs in
                (obs: obs, pixel: obs.boundingBox.toPixelBox(
                    imageWidth: pageWidth, imageHeight: pageHeight))
            }
            .sorted { $0.pixel.y < $1.pixel.y }

        // 높이 중앙값으로 threshold 계산
        let heights = sorted.map(\.pixel.height)
        let threshold = median(heights) * 1.5

        var clusters: [(box: BoundingBox, observations: [TextObservation])] = []

        for item in sorted {
            var merged = false
            for i in clusters.indices {
                let cluster = clusters[i]
                let verticalGap = item.pixel.y - cluster.box.maxY
                let horizontalOverlap = computeHorizontalOverlap(
                    cluster.box, item.pixel)

                if verticalGap >= 0 && verticalGap < threshold
                    && horizontalOverlap > 0.5
                {
                    clusters[i].box = mergeBoundingBoxes(
                        cluster.box, item.pixel)
                    clusters[i].observations.append(item.obs)
                    merged = true
                    break
                }
            }
            if !merged {
                clusters.append((box: item.pixel, observations: [item.obs]))
            }
        }

        return clusters.enumerated().map { index, cluster in
            let avgConfidence = cluster.observations
                .map { Double($0.confidence) }
                .reduce(0, +) / Double(cluster.observations.count)
            let avgHeight = cluster.observations
                .map { $0.boundingBox.height * pageHeight }
                .reduce(0, +) / Double(cluster.observations.count)
            let zone = determineZone(
                normalizedY: cluster.box.y / pageHeight,
                normalizedMaxY: cluster.box.maxY / pageHeight
            )

            return LayoutBlock(
                id: String(format: "block_%03d", index + 1),
                boundingBox: cluster.box,
                normalizedBox: NormalizedBox.fromPixelBox(
                    cluster.box, imageWidth: pageWidth, imageHeight: pageHeight),
                detectionConfidence: avgConfidence,
                estimatedFontHeight: avgHeight,
                textLineCount: cluster.observations.count,
                positionZone: zone
            )
        }
    }

    private func computeHorizontalOverlap(
        _ a: BoundingBox, _ b: BoundingBox
    ) -> Double {
        let overlapStart = max(a.x, b.x)
        let overlapEnd = min(a.maxX, b.maxX)
        let overlap = max(0, overlapEnd - overlapStart)
        let minWidth = min(a.width, b.width)
        guard minWidth > 0 else { return 0 }
        return overlap / minWidth
    }

    private func mergeBoundingBoxes(
        _ a: BoundingBox, _ b: BoundingBox
    ) -> BoundingBox {
        let minX = min(a.x, b.x)
        let minY = min(a.y, b.y)
        let maxX = max(a.maxX, b.maxX)
        let maxY = max(a.maxY, b.maxY)
        return BoundingBox(
            x: minX, y: minY, width: maxX - minX, height: maxY - minY)
    }

    private func determineZone(
        normalizedY: Double, normalizedMaxY: Double
    ) -> PositionZone {
        if normalizedY < headerMarginRatio {
            return .header
        } else if normalizedMaxY > (1.0 - footerMarginRatio) {
            return .footer
        } else {
            return .body
        }
    }
}
