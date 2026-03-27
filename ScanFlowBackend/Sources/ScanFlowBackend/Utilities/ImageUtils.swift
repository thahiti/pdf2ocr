import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

/// 이미지 유틸리티
struct ImageUtils: Sendable {
    /// CGImage를 PNG로 저장한다.
    static func savePNG(_ image: CGImage, to url: URL) throws {
        guard let dest = CGImageDestinationCreateWithURL(
            url as CFURL,
            UTType.png.identifier as CFString,
            1,
            nil
        ) else {
            throw ImageError.saveFailed
        }
        CGImageDestinationAddImage(dest, image, nil)
        guard CGImageDestinationFinalize(dest) else {
            throw ImageError.saveFailed
        }
    }

    /// CGImage에서 지정 영역을 크롭한다.
    static func crop(
        _ image: CGImage,
        to rect: CGRect,
        padding: Int = 10
    ) -> CGImage? {
        let paddedRect = CGRect(
            x: max(0, rect.origin.x - CGFloat(padding)),
            y: max(0, rect.origin.y - CGFloat(padding)),
            width: min(
                CGFloat(image.width) - max(0, rect.origin.x - CGFloat(padding)),
                rect.width + CGFloat(padding * 2)
            ),
            height: min(
                CGFloat(image.height) - max(0, rect.origin.y - CGFloat(padding)),
                rect.height + CGFloat(padding * 2)
            )
        )
        return image.cropping(to: paddedRect)
    }
}

enum ImageError: Error, Sendable {
    case saveFailed
    case cropFailed
}
