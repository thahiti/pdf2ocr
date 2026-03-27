import Testing

@testable import ScanFlowBackend

struct BlockClustererTests {
    let clusterer = BlockClusterer()
    let pageWidth: Double = 2480
    let pageHeight: Double = 3508

    private func makeObservation(
        x: Double, y: Double, width: Double, height: Double,
        text: String = "test", confidence: Float = 0.9
    ) -> TextObservation {
        TextObservation(
            boundingBox: NormalizedBox(x: x, y: y, width: width, height: height),
            text: text,
            confidence: confidence,
            lineCount: 1
        )
    }

    @Test("단일 관측 → 단일 블록")
    func cluster_singleObservation_returnsSingleBlock() {
        let obs = [makeObservation(x: 0.1, y: 0.5, width: 0.8, height: 0.02)]
        let blocks = clusterer.cluster(
            observations: obs, pageWidth: pageWidth, pageHeight: pageHeight)
        #expect(blocks.count == 1)
    }

    @Test("인접 관측 → 병합")
    func cluster_twoCloseObservations_mergesIntoOne() {
        let obs = [
            makeObservation(x: 0.1, y: 0.50, width: 0.8, height: 0.01),
            makeObservation(x: 0.1, y: 0.515, width: 0.8, height: 0.01),
        ]
        let blocks = clusterer.cluster(
            observations: obs, pageWidth: pageWidth, pageHeight: pageHeight)
        #expect(blocks.count == 1)
        #expect(blocks[0].textLineCount == 2)
    }

    @Test("먼 관측 → 분리 유지")
    func cluster_twoFarObservations_keepsSeparate() {
        let obs = [
            makeObservation(x: 0.1, y: 0.1, width: 0.8, height: 0.01),
            makeObservation(x: 0.1, y: 0.9, width: 0.8, height: 0.01),
        ]
        let blocks = clusterer.cluster(
            observations: obs, pageWidth: pageWidth, pageHeight: pageHeight)
        #expect(blocks.count == 2)
    }

    @Test("수평 비겹침 → 분리")
    func cluster_horizontallyNonOverlapping_keepsSeparate() {
        let obs = [
            makeObservation(x: 0.0, y: 0.5, width: 0.3, height: 0.01),
            makeObservation(x: 0.6, y: 0.505, width: 0.3, height: 0.01),
        ]
        let blocks = clusterer.cluster(
            observations: obs, pageWidth: pageWidth, pageHeight: pageHeight)
        #expect(blocks.count == 2)
    }

    @Test("상단 8% 영역 → header zone")
    func cluster_positionZone_topArea_isHeader() {
        let obs = [makeObservation(x: 0.1, y: 0.95, width: 0.8, height: 0.02)]
        let blocks = clusterer.cluster(
            observations: obs, pageWidth: pageWidth, pageHeight: pageHeight)
        #expect(blocks.count == 1)
        #expect(blocks[0].positionZone == .header)
    }

    @Test("하단 6% 영역 → footer zone")
    func cluster_positionZone_bottomArea_isFooter() {
        let obs = [makeObservation(x: 0.1, y: 0.01, width: 0.8, height: 0.02)]
        let blocks = clusterer.cluster(
            observations: obs, pageWidth: pageWidth, pageHeight: pageHeight)
        #expect(blocks.count == 1)
        #expect(blocks[0].positionZone == .footer)
    }

    @Test("중간 영역 → body zone")
    func cluster_positionZone_middleArea_isBody() {
        let obs = [makeObservation(x: 0.1, y: 0.5, width: 0.8, height: 0.02)]
        let blocks = clusterer.cluster(
            observations: obs, pageWidth: pageWidth, pageHeight: pageHeight)
        #expect(blocks.count == 1)
        #expect(blocks[0].positionZone == .body)
    }

    @Test("빈 입력 → 빈 결과")
    func cluster_emptyObservations_returnsEmpty() {
        let blocks = clusterer.cluster(
            observations: [], pageWidth: pageWidth, pageHeight: pageHeight)
        #expect(blocks.isEmpty)
    }
}
