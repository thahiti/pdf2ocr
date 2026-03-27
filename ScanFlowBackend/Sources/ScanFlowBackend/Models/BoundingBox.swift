import Foundation

/// 픽셀 좌표계 바운딩 박스 (원점: 좌상단)
struct BoundingBox: Codable, Sendable, Equatable {
    let x: Double
    let y: Double
    let width: Double
    let height: Double

    var midX: Double { x + width / 2.0 }
    var midY: Double { y + height / 2.0 }
    var maxX: Double { x + width }
    var maxY: Double { y + height }
    var area: Double { width * height }
}

/// Vision 정규화 좌표계 바운딩 박스 (0~1)
struct NormalizedBox: Codable, Sendable, Equatable {
    let x: Double
    let y: Double
    let width: Double
    let height: Double

    var maxY: Double { y + height }

    /// Vision 좌표(좌하단 원점) → 픽셀 좌표(좌상단 원점) 변환
    func toPixelBox(imageWidth: Double, imageHeight: Double) -> BoundingBox {
        BoundingBox(
            x: x * imageWidth,
            y: (1.0 - y - height) * imageHeight,
            width: width * imageWidth,
            height: height * imageHeight
        )
    }

    /// 픽셀 좌표 → Vision 정규화 좌표 변환
    static func fromPixelBox(
        _ box: BoundingBox,
        imageWidth: Double,
        imageHeight: Double
    ) -> NormalizedBox {
        NormalizedBox(
            x: box.x / imageWidth,
            y: 1.0 - (box.y + box.height) / imageHeight,
            width: box.width / imageWidth,
            height: box.height / imageHeight
        )
    }
}
