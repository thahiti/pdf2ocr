import Foundation
import PDFKit
import CoreGraphics

/// PDF 렌더링 에러
enum RenderError: Error, Sendable {
    case invalidPage
    case renderFailed
    case documentLoadFailed
}

/// PDF 페이지를 CGImage로 렌더링
struct PDFRenderer: Sendable {
    /// PDF 문서를 로드한다.
    static func loadDocument(at path: String) throws -> PDFDocument {
        guard let document = PDFDocument(url: URL(fileURLWithPath: path)) else {
            throw RenderError.documentLoadFailed
        }
        return document
    }

    /// PDF 페이지를 지정된 DPI로 CGImage 렌더링한다.
    static func render(page: PDFPage, dpi: Int = 300) throws -> CGImage {
        let scale = Double(dpi) / 72.0
        let pageRect = page.bounds(for: .mediaBox)
        let width = Int(pageRect.width * scale)
        let height = Int(pageRect.height * scale)

        let colorSpace = CGColorSpaceCreateDeviceRGB()
        guard let context = CGContext(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else {
            throw RenderError.renderFailed
        }

        context.setFillColor(CGColor.white)
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        context.scaleBy(x: scale, y: scale)

        page.draw(with: .mediaBox, to: context)

        guard let cgImage = context.makeImage() else {
            throw RenderError.renderFailed
        }
        return cgImage
    }
}
