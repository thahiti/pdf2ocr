import Foundation
import Testing

@testable import ScanFlowBackend

struct BoundingBoxTests {
    // A4 300DPI: 2480 x 3508
    let a4Width: Double = 2480
    let a4Height: Double = 3508

    @Test("Vision 정규화 좌표를 픽셀 좌표로 변환")
    func normalizedToPixel_standardA4_convertsCorrectly() {
        let normalized = NormalizedBox(x: 0.1, y: 0.2, width: 0.5, height: 0.1)
        let pixel = normalized.toPixelBox(
            imageWidth: a4Width, imageHeight: a4Height)

        #expect(abs(pixel.x - 248.0) < 1.0)
        #expect(abs(pixel.width - 1240.0) < 1.0)
        #expect(abs(pixel.height - 350.8) < 1.0)
    }

    @Test("원점(0,0) 정규화 좌표 변환")
    func normalizedToPixel_zeroOrigin_returnsCorrectPixels() {
        let normalized = NormalizedBox(x: 0, y: 0, width: 0.1, height: 0.1)
        let pixel = normalized.toPixelBox(
            imageWidth: a4Width, imageHeight: a4Height)

        #expect(pixel.x == 0)
        // Vision 좌표계에서 y=0은 하단이므로 pixel.y는 상단 기준 (1-0-0.1)*height
        #expect(abs(pixel.y - a4Height * 0.9) < 1.0)
    }

    @Test("전체 페이지 정규화 좌표 → 전체 페이지 크기")
    func normalizedToPixel_fullPage_matchesPageSize() {
        let normalized = NormalizedBox(x: 0, y: 0, width: 1, height: 1)
        let pixel = normalized.toPixelBox(
            imageWidth: a4Width, imageHeight: a4Height)

        #expect(abs(pixel.x) < 0.01)
        #expect(abs(pixel.y) < 0.01)
        #expect(abs(pixel.width - a4Width) < 0.01)
        #expect(abs(pixel.height - a4Height) < 0.01)
    }

    @Test("픽셀 → 정규화 → 픽셀 왕복 정밀도")
    func pixelToNormalized_roundTrip_preservesValues() {
        let original = BoundingBox(x: 248, y: 2455.6, width: 1240, height: 350.8)
        let normalized = NormalizedBox.fromPixelBox(
            original, imageWidth: a4Width, imageHeight: a4Height)
        let roundTrip = normalized.toPixelBox(
            imageWidth: a4Width, imageHeight: a4Height)

        #expect(abs(roundTrip.x - original.x) < 0.1)
        #expect(abs(roundTrip.y - original.y) < 0.1)
        #expect(abs(roundTrip.width - original.width) < 0.1)
        #expect(abs(roundTrip.height - original.height) < 0.1)
    }

    @Test("BoundingBox JSON 직렬화/역직렬화")
    func boundingBox_codable_encodesAndDecodes() throws {
        let box = BoundingBox(x: 100, y: 200, width: 300, height: 400)
        let data = try JSONEncoder().encode(box)
        let decoded = try JSONDecoder().decode(BoundingBox.self, from: data)
        #expect(decoded == box)
    }

    @Test("NormalizedBox JSON 직렬화/역직렬화")
    func normalizedBox_codable_encodesAndDecodes() throws {
        let box = NormalizedBox(x: 0.1, y: 0.2, width: 0.3, height: 0.4)
        let data = try JSONEncoder().encode(box)
        let decoded = try JSONDecoder().decode(NormalizedBox.self, from: data)
        #expect(decoded == box)
    }
}
