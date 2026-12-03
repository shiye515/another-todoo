import CoreGraphics
import XCTest

@testable import TodooCardMacApp

/// 裁剪渲染几何回归：render() 的裁剪区域必须与预览画布一致（cropGeometry 为 y 向上
/// 坐标，cropping(to:) 为 y 向下——此前缺一次 Y 翻转，缩放 + 垂直拖拽后输出区域
/// 与预览框上下颠倒，左右正常）。
final class ImageProcessorRenderTests: XCTestCase {

    /// 上半红色、下半蓝色的 2:3 源图（视觉上下，边界严格在中线）。
    private func makeTopRedBottomBlueSource(width: Int = 300, height: Int = 450) throws -> CGImage {
        let context = try XCTUnwrap(CGContext(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: width * 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ))
        // CGContext 绘制是 y 向上：y ∈ [height/2, height) 为视觉上半。
        context.setFillColor(red: 1, green: 0, blue: 0, alpha: 1)
        context.fill(CGRect(x: 0, y: height / 2, width: width, height: height / 2))
        context.setFillColor(red: 0, green: 0, blue: 1, alpha: 1)
        context.fill(CGRect(x: 0, y: 0, width: width, height: height / 2))
        return try XCTUnwrap(context.makeImage())
    }

    private func assertOutputColor(
        _ image: CGImage,
        red: UInt8, green: UInt8, blue: UInt8,
        file: StaticString = #filePath, line: UInt = #line
    ) throws {
        let context = try XCTUnwrap(CGContext(
            data: nil,
            width: image.width,
            height: image.height,
            bitsPerComponent: 8,
            bytesPerRow: image.width * 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ))
        context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
        let data = try XCTUnwrap(context.data)
        let bytes = Array(
            UnsafeBufferPointer(start: data.assumingMemoryBound(to: UInt8.self), count: image.width * image.height * 4)
        )
        for index in 0..<(image.width * image.height) {
            let offset = index * 4
            XCTAssertEqual(bytes[offset], red, "像素 \(index % image.width),\(index / image.width) R", file: file, line: line)
            XCTAssertEqual(bytes[offset + 1], green, "像素 \(index % image.width),\(index / image.width) G", file: file, line: line)
            XCTAssertEqual(bytes[offset + 2], blue, "像素 \(index % image.width),\(index / image.width) B", file: file, line: line)
        }
    }

    func testRenderVerticalOffsetMatchesPreview() throws {
        let source = try makeTopRedBottomBlueSource()

        // zoom=2、偏移在顶部：裁剪窗（y 向上）为源图上半 → 输出应全红。
        // 旧实现（缺 Y 翻转）实际取的是视觉下半 → 全蓝，正是用户报告的上下颠倒。
        let top = try ImageProcessor.render(
            source,
            configuration: ImageEditConfiguration(
                targetWidth: 60, targetHeight: 90, rotationDegrees: 0,
                cropMode: .target, zoom: 2, horizontalOffset: 0.5, verticalOffset: 0,
                ditheringEnabled: true
            )
        )
        try assertOutputColor(top, red: 255, green: 0, blue: 0)

        // zoom=2、偏移在底部：裁剪窗为源图下半 → 输出应全蓝。
        let bottom = try ImageProcessor.render(
            source,
            configuration: ImageEditConfiguration(
                targetWidth: 60, targetHeight: 90, rotationDegrees: 0,
                cropMode: .target, zoom: 2, horizontalOffset: 0.5, verticalOffset: 1,
                ditheringEnabled: true
            )
        )
        try assertOutputColor(bottom, red: 0, green: 0, blue: 255)
    }
}
