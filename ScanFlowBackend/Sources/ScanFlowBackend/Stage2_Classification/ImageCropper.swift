import Foundation
import CoreGraphics

/// 이미지 영역 크롭 및 저장
struct ImageCropper: Sendable {
    /// 블록 영역을 크롭하여 PNG로 저장한다.
    func crop(
        image: CGImage,
        block: LayoutBlock,
        blockType: BlockType,
        outputDir: URL,
        padding: Int = 10
    ) throws -> String {
        let rect = CGRect(
            x: block.boundingBox.x,
            y: block.boundingBox.y,
            width: block.boundingBox.width,
            height: block.boundingBox.height
        )

        guard let cropped = ImageUtils.crop(image, to: rect, padding: padding)
        else {
            throw ImageError.cropFailed
        }

        let filename = "\(block.id)_\(blockType.rawValue).png"
        let imagesDir = outputDir.appending(path: "images")
        try FileManager.default.createDirectory(
            at: imagesDir, withIntermediateDirectories: true)

        let filePath = imagesDir.appending(path: filename)
        try ImageUtils.savePNG(cropped, to: filePath)

        return "images/\(filename)"
    }
}
