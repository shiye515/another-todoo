import CoreGraphics
import Foundation
import ImageIO
import os
#if canImport(UIKit)
import UIKit
#endif

/// 管理添加图片的裁剪队列与 payload 编码。
///
/// 图片页为纯列表布局：图片经“添加 → 裁剪确认”入库（仅存 528×792 成品，
/// 原图不保留），发送由列表条目的持久化量化图编码 payload。
@MainActor
final class ImageProcessor: ObservableObject {
    /// 裁剪画布的编辑配置（缩放/偏移/旋转），随裁剪确认一并入库。
    @Published var configuration = ImageEditConfiguration.todooCard528x792
    /// 裁剪画布显示的原图预览（仅添加队列期间驻留内存，不入库）。
    @Published private(set) var originalPreview: PlatformImage?
    /// 裁剪窗口是否可见（添加队列中有待裁剪图片）。
    @Published private(set) var isCropping = false
    /// 当前批次的渲染/入库在后台进行中。
    @Published private(set) var isProcessingAdd = false
    @Published private(set) var errorMessage: String?

    private let logger = Logger(subsystem: "com.todoo.TodooCardMacApp", category: "processor")
    /// 待裁剪的图片文件队列。
    private var pendingAddURLs: [URL] = []
    private var stagedSource: CGImage?
    private var stagedDisplayName = ""
    private weak var library: ImageLibrary?

    /// DetailPlaceholderView 装配时注入库服务。
    func attach(library: ImageLibrary) {
        self.library = library
    }

    func setErrorMessage(_ message: String) {
        errorMessage = message
    }

    // MARK: - 添加队列

    /// 开始一批添加：多选的图片 URL 依次进入裁剪窗口。
    func beginAdd(urls: [URL]) {
        guard library != nil else { return }
        guard pendingAddURLs.isEmpty, !isCropping, !isProcessingAdd else {
            setErrorMessage("上一批图片还在处理中，请稍候再添加。")
            return
        }
        guard !urls.isEmpty else { return }
        pendingAddURLs = urls
        advanceAddQueue()
    }

    /// 取出下一张待裁剪图片；无法读取的跳过并继续，队列空则结束。
    private func advanceAddQueue() {
        while !pendingAddURLs.isEmpty {
            let url = pendingAddURLs.removeFirst()
            do {
                guard let source = try Self.decodeImage(at: url) else {
                    throw ImageProcessorError.invalidImage
                }
                stagedSource = source
                stagedDisplayName = url.deletingPathExtension().lastPathComponent
                configuration = .todooCard528x792
                originalPreview = PlatformImageIO.image(from: source)
                isCropping = true
                return
            } catch {
                logger.error("跳过无法读取的图片：\(url.lastPathComponent, privacy: .public)")
                setErrorMessage("无法读取图片 \(url.lastPathComponent)，已跳过")
            }
        }
        isCropping = false
    }

    /// 确认裁剪：渲染 528×792 成品并入库，随后继续队列下一张。
    func confirmCrop() {
        guard isCropping, let source = stagedSource, let library else { return }
        let config = configuration
        let name = stagedDisplayName
        isCropping = false
        isProcessingAdd = true
        Task { [weak self] in
            await self?.processStagedAdd(
                source: source,
                configuration: config,
                displayName: name,
                library: library
            )
        }
    }

    private func processStagedAdd(
        source: CGImage,
        configuration config: ImageEditConfiguration,
        displayName name: String,
        library: ImageLibrary
    ) async {
        defer { isProcessingAdd = false }
        do {
            // 成品渲染在后台执行（高分辨率源图的旋转+重采样较重，避免阻塞交互）
            let processed = try await Task.detached(priority: .userInitiated) {
                try Self.render(source, configuration: config)
            }.value
            _ = try await library.add(
                displayName: name,
                processedCGImage: processed,
                configuration: config
            )
            logger.info("已入库：\(name, privacy: .public)")
        } catch {
            logger.error("入库失败：\(error.localizedDescription, privacy: .public)")
            setErrorMessage("入库失败：\(error.localizedDescription)")
        }
        advanceAddQueue()
    }

#if canImport(UIKit)
    /// Mantis 裁剪结果入库（iOS）：重采样 528×792 后走标准入库流程。
    func confirmCrop(withCropped uiImage: UIImage) {
        guard isCropping, let library else { return }
        let name = stagedDisplayName
        isCropping = false
        isProcessingAdd = true
        Task { [weak self, library] in
            await self?.processCroppedAdd(uiImage: uiImage, displayName: name, library: library)
        }
    }

    private func processCroppedAdd(
        uiImage: UIImage,
        displayName name: String,
        library: ImageLibrary
    ) async {
        defer { isProcessingAdd = false }
        do {
            let processed = try await Task.detached(priority: .userInitiated) {
                guard let source = PlatformImageIO.cgImage(from: uiImage) else {
                    throw ImageProcessorError.renderFailed
                }
                return try Self.resample(source, toWidth: 528, toHeight: 792)
            }.value
            _ = try await library.add(
                displayName: name,
                processedCGImage: processed,
                configuration: configuration
            )
            logger.info("已入库：\(name, privacy: .public)")
        } catch {
            logger.error("入库失败：\(error.localizedDescription, privacy: .public)")
            setErrorMessage("入库失败：\(error.localizedDescription)")
        }
        advanceAddQueue()
    }
#endif

    /// 取消当前裁剪：该图片不入库，队列继续下一张。
    func cancelCrop() {
        guard isCropping else { return }
        logger.info("取消裁剪，跳过当前图片")
        stagedSource = nil
        stagedDisplayName = ""
        originalPreview = nil
        isCropping = false
        advanceAddQueue()
    }

    // MARK: - 裁剪编辑

    func updateCropConfiguration(_ configuration: ImageEditConfiguration) {
        self.configuration = configuration
    }

    func rotateRight() {
        configuration.rotationDegrees = (configuration.rotationDegrees + 90) % 360
        refreshStagedPreview()
    }

    func rotateLeft() {
        configuration.rotationDegrees = (configuration.rotationDegrees + 270) % 360
        refreshStagedPreview()
    }

    private func refreshStagedPreview() {
        guard let source = stagedSource else { return }
        do {
            let rotated = try Self.rotate(source, degrees: configuration.rotationDegrees)
            originalPreview = PlatformImageIO.image(from: rotated)
        } catch {
            setErrorMessage(error.localizedDescription)
        }
    }

    /// 按当前配置渲染裁剪成品预览（仅添加队列期间可用）。
    /// 后台渲染 528×792 成品预览（不阻塞主线程）；配置在调用时快照。
    func renderedStagedPreviewAsync() async -> PlatformImage? {
        guard let source = stagedSource else { return nil }
        let configuration = self.configuration
        return await Task.detached(priority: .userInitiated) {
            guard let rendered = try? Self.render(source, configuration: configuration) else { return nil }
            return PlatformImageIO.image(from: rendered)
        }.value
    }

    private static func decodeImage(at url: URL) throws -> CGImage? {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil) else {
            return nil
        }
        // 应用 EXIF 方向（iPhone 照片常见 orientation=6）：否则解码位图与用户
        // 预期的显示方向相差 90°/180°。带 transform 的 thumbnail API 可靠应用方向。
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: 4096
        ]
        return CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
    }

    func makeControllerPayload(for image: PlatformImage) async throws -> Data {
        // 平台位图→CGImage 转换留在主线程，逐像素编码放后台执行。
        guard let cgImage = PlatformImageIO.cgImage(from: image) else {
            throw ImageProcessorError.renderFailed
        }
        return try await Task.detached(priority: .userInitiated) {
            try Self.encodeControllerPayload(cgImage: cgImage)
        }.value
    }

    /// 控制器色码映射：按 `Palette.sixColors` 顺序给出（黑/白/黄/红/蓝/绿），
    /// 码 4 为协议保留，不映射任何调色板色（出处：参考工具链 `image_to_payload.swift` 同表）。
    nonisolated static let payloadDeviceCodes: [UInt8] = [0, 1, 2, 3, 5, 6]

    /// 控制器 payload 调色板：色值单源于 `Palette.sixColors`，色码按顺序取 `payloadDeviceCodes`。
    nonisolated static let payloadPalette: [(UInt8, UInt8, UInt8, UInt8)] =
        zip(Palette.sixColors, payloadDeviceCodes).map { ($0.0.r, $0.0.g, $0.0.b, $0.1) }

    /// 将 528×792 六色位图编码为控制器 payload（纯像素计算，可在任意线程执行）。
    nonisolated static func encodeControllerPayload(cgImage: CGImage) throws -> Data {
        guard cgImage.width == 528, cgImage.height == 792 else {
            throw ImageProcessorError.invalidTargetSize
        }

        guard let context = CGContext(
            data: nil,
            width: cgImage.width,
            height: cgImage.height,
            bitsPerComponent: 8,
            bytesPerRow: cgImage.width * 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else {
            throw ImageProcessorError.renderFailed
        }
        context.draw(cgImage, in: CGRect(x: 0, y: 0, width: cgImage.width, height: cgImage.height))
        guard let rgba = context.makeImage(),
              let provider = rgba.dataProvider,
              let cfData = provider.data,
              let bytes = CFDataGetBytePtr(cfData) else {
            throw ImageProcessorError.renderFailed
        }

        let palette = Self.payloadPalette
        // 最近色复用量化的匹配实现（.rgb 度量）：通道差为整数、平方和 < 2²⁴，
        // Float 平方距离与 Double 开方距离的 argmin 一致，平局规则同为顺序优先。
        let palettePoints = palette.map {
            ColorMath.metricPoint(r: Double($0.0), g: Double($0.1), b: Double($0.2), metric: .rgb)
        }

        var codes = [UInt8](repeating: 1, count: cgImage.width * cgImage.height)
        for y in 0..<cgImage.height {
            for x in 0..<cgImage.width {
                let offset = (y * cgImage.width + x) * 4
                let chosen = nearestPaletteIndex(
                    r: Double(bytes[offset]),
                    g: Double(bytes[offset + 1]),
                    b: Double(bytes[offset + 2]),
                    metric: .rgb,
                    palettePoints: palettePoints
                )
                codes[y * cgImage.width + x] = palette[chosen].3
            }
        }

        var panelBitmap = [UInt8](repeating: 0, count: (codes.count + 1) / 2)
        for pixelIndex in 0..<codes.count {
            let byteIndex = pixelIndex / 2
            if pixelIndex.isMultiple(of: 2) {
                panelBitmap[byteIndex] = codes[pixelIndex] << 4
            } else {
                panelBitmap[byteIndex] |= codes[pixelIndex] & 0x0f
            }
        }

        let width = cgImage.width
        let height = cgImage.height
        func code(at pixelIndex: Int) -> UInt8 {
            let byte = panelBitmap[pixelIndex / 2]
            return pixelIndex.isMultiple(of: 2) ? byte >> 4 : byte & 0x0f
        }

        var calibrated = [UInt8](repeating: 0, count: panelBitmap.count)
        func setCode(_ code: UInt8, at pixelIndex: Int) {
            let byteIndex = pixelIndex / 2
            if pixelIndex.isMultiple(of: 2) {
                calibrated[byteIndex] = (calibrated[byteIndex] & 0x0f) | (code << 4)
            } else {
                calibrated[byteIndex] = (calibrated[byteIndex] & 0xf0) | (code & 0x0f)
            }
        }

        // 方向校准：与参考工具链 `todooCardCorrect` 一致（rotated180 + flippedHorizontally，
        // 合成等价于垂直翻转）。此前仅做 180° 旋转（缺少水平翻转），导致设备画面左右镜像。
        for sourceIndex in 0..<(width * height) {
            let sourceX = sourceIndex % width
            let sourceY = sourceIndex / width
            let destinationIndex = (height - 1 - sourceY) * width + sourceX
            setCode(code(at: sourceIndex), at: destinationIndex)
        }

        var controller = [UInt8](repeating: 0, count: panelBitmap.count)
        let destinationWidth = height
        for destinationIndex in 0..<(width * height) {
            let destinationX = destinationIndex % destinationWidth
            let destinationY = destinationIndex / destinationWidth
            let sourceX = width - 1 - destinationY
            let sourceY = height - 1 - destinationX
            let sourcePixelIndex = sourceY * width + sourceX
            let byte = calibrated[sourcePixelIndex / 2]
            let color = sourcePixelIndex.isMultiple(of: 2) ? byte >> 4 : byte & 0x0f
            let destinationByteIndex = destinationIndex / 2
            if destinationIndex.isMultiple(of: 2) {
                controller[destinationByteIndex] = color << 4
            } else {
                controller[destinationByteIndex] |= color & 0x0f
            }
        }
        return Data(controller)
    }

    /// 显示色矫正：精确命中调色板色的像素映射为对应 `Palette.displayColors` 显示色，
    /// 其余像素原样保留（alpha 不动）。仅用于预览显示；持久化量化图与 payload 不经过此函数。
    /// 上下文创建失败时原图返回（宁可不矫正、不可矫正错）。
    nonisolated static func applyDisplayColorCorrection(_ image: CGImage) -> CGImage {
        let width = image.width
        let height = image.height
        guard let context = CGContext(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: width * 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else {
            return image
        }
        context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
        guard let buffer = context.data else { return image }
        let pixels = buffer.assumingMemoryBound(to: UInt8.self)
        let count = width * height

        // 调色板色 → 显示色映射（key 为 RGB 打包；精确命中才矫正）。
        var displayMap: [UInt32: (UInt8, UInt8, UInt8)] = [:]
        for (index, source) in Palette.sixColors.enumerated() {
            let target = Palette.displayColors[index]
            guard source != target else { continue }  // 黑/白恒等，无需映射
            let key = UInt32(source.r) << 16 | UInt32(source.g) << 8 | UInt32(source.b)
            displayMap[key] = (target.r, target.g, target.b)
        }

        for i in 0..<count {
            let offset = i * 4
            let key = UInt32(pixels[offset]) << 16 | UInt32(pixels[offset + 1]) << 8 | UInt32(pixels[offset + 2])
            if let target = displayMap[key] {
                pixels[offset] = target.0
                pixels[offset + 1] = target.1
                pixels[offset + 2] = target.2
                // alpha 原样保留
            }
        }
        guard let result = context.makeImage() else { return image }
        return result
    }

    /// 按当前裁剪配置渲染成品效果（跨平台；iOS 裁剪画布的实时预览使用）。
    nonisolated static func render(_ source: CGImage, configuration: ImageEditConfiguration) throws -> CGImage {
        guard configuration.targetWidth > 0, configuration.targetHeight > 0 else {
            throw ImageProcessorError.invalidTargetSize
        }

        let rotated = try rotate(source, degrees: configuration.rotationDegrees)
        let targetWidth = configuration.targetWidth
        let targetHeight = configuration.targetHeight
        let colorSpace = CGColorSpaceCreateDeviceRGB()

        guard let context = CGContext(
            data: nil,
            width: targetWidth,
            height: targetHeight,
            bitsPerComponent: 8,
            bytesPerRow: targetWidth * 4,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else {
            throw ImageProcessorError.renderFailed
        }

        context.setFillColor(red: 1, green: 1, blue: 1, alpha: 1)
        context.fill(CGRect(x: 0, y: 0, width: targetWidth, height: targetHeight))
        context.interpolationQuality = .high

        let cropRect = cropGeometry(
            sourceSize: CGSize(width: rotated.width, height: rotated.height),
            configuration: configuration
        )
        // cropGeometry 是左下原点（y 向上，与预览画布一致）；CGImage.cropping(to:) 的
        // rect 是左上原点（y 向下），必须翻转 Y（y_down = H − maxY），否则裁剪区域
        // 与预览框上下颠倒（左右不受影响）。此前 zoom=1 且裁剪窗全高时两者重合，未暴露。
        let cropRectTopLeft = CGRect(
            x: cropRect.minX,
            y: CGFloat(rotated.height) - cropRect.maxY,
            width: cropRect.width,
            height: cropRect.height
        )
        context.draw(rotated.cropping(to: cropRectTopLeft) ?? rotated, in: CGRect(
            x: 0,
            y: 0,
            width: targetWidth,
            height: targetHeight
        ))

        guard let result = context.makeImage() else {
            throw ImageProcessorError.renderFailed
        }
        return result
    }

    /// 重采样到目标像素尺寸（内容不变，仅改变画布尺寸）。
    nonisolated static func resample(_ image: CGImage, toWidth: Int, toHeight: Int) throws -> CGImage {
        guard let context = CGContext(
            data: nil,
            width: toWidth,
            height: toHeight,
            bitsPerComponent: 8,
            bytesPerRow: toWidth * 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else {
            throw ImageProcessorError.renderFailed
        }
        context.interpolationQuality = .high
        context.draw(image, in: CGRect(x: 0, y: 0, width: toWidth, height: toHeight))
        guard let result = context.makeImage() else {
            throw ImageProcessorError.renderFailed
        }
        return result
    }

    /// 裁剪矩形几何（旋转后源图坐标系）：按 2:3 取景比例、缩放与偏移计算。
    /// render() 与 iOS 裁剪画布的实时叠加层共用此几何，保证两者视觉一致。
    nonisolated static func cropGeometry(
        sourceSize: CGSize,
        configuration: ImageEditConfiguration
    ) -> CGRect {
        let cropRatio: CGFloat = 2.0 / 3.0
        var cropWidth: CGFloat
        var cropHeight: CGFloat

        let sourceWidth = sourceSize.width
        let sourceHeight = sourceSize.height
        let sourceRatio = sourceWidth / sourceHeight

        if sourceRatio > cropRatio {
            cropHeight = sourceHeight
            cropWidth = cropHeight * cropRatio
        } else {
            cropWidth = sourceWidth
            cropHeight = cropWidth / cropRatio
        }

        cropWidth /= CGFloat(configuration.zoom)
        cropHeight /= CGFloat(configuration.zoom)
        cropWidth = min(cropWidth, sourceWidth)
        cropHeight = min(cropHeight, sourceHeight)

        let centerX = CGFloat(configuration.horizontalOffset) * sourceWidth
        let centerY = (1 - CGFloat(configuration.verticalOffset)) * sourceHeight
        let cropX = max(0, min(sourceWidth - cropWidth, centerX - cropWidth / 2))
        let cropY = max(0, min(sourceHeight - cropHeight, centerY - cropHeight / 2))
        return CGRect(x: cropX, y: cropY, width: cropWidth, height: cropHeight)
    }

    /// 实时预览几何：旋转后源图尺寸 + 当前配置的裁剪矩形（供 GPU 叠加层做变换）。
    func stagedCropGeometry() -> (rotatedSize: CGSize, cropRect: CGRect)? {
        guard let original = originalPreview,
              let cgImage = PlatformImageIO.cgImage(from: original) else {
            return nil
        }
        let rotatedSize = CGSize(width: cgImage.width, height: cgImage.height)
        let cropRect = Self.cropGeometry(sourceSize: rotatedSize, configuration: configuration)
        return (rotatedSize, cropRect)
    }

    nonisolated private static func rotate(_ image: CGImage, degrees: Int) throws -> CGImage {
        switch degrees % 360 {
        case 0:
            return image
        case 90:
            return try rotateQuarter(image, clockwise: true)
        case 180:
            return try rotateHalf(image)
        case 270:
            return try rotateQuarter(image, clockwise: false)
        default:
            return image
        }
    }

    nonisolated private static func rotateQuarter(_ image: CGImage, clockwise: Bool) throws -> CGImage {
        let sourceWidth = image.width
        let sourceHeight = image.height
        let targetWidth = sourceHeight
        let targetHeight = sourceWidth
        let colorSpace = CGColorSpaceCreateDeviceRGB()

        guard let context = CGContext(
            data: nil,
            width: targetWidth,
            height: targetHeight,
            bitsPerComponent: 8,
            bytesPerRow: targetWidth * 4,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else {
            throw ImageProcessorError.renderFailed
        }

        context.interpolationQuality = .high
        context.translateBy(x: CGFloat(targetWidth) / 2, y: CGFloat(targetHeight) / 2)
        context.rotate(by: clockwise ? -.pi / 2 : .pi / 2)
        context.translateBy(x: -CGFloat(sourceWidth) / 2, y: -CGFloat(sourceHeight) / 2)
        context.draw(image, in: CGRect(x: 0, y: 0, width: sourceWidth, height: sourceHeight))

        guard let result = context.makeImage() else {
            throw ImageProcessorError.renderFailed
        }
        return result
    }

    nonisolated private static func rotateHalf(_ image: CGImage) throws -> CGImage {
        guard let context = CGContext(
            data: nil,
            width: image.width,
            height: image.height,
            bitsPerComponent: 8,
            bytesPerRow: image.width * 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else {
            throw ImageProcessorError.renderFailed
        }
        context.translateBy(x: CGFloat(image.width), y: CGFloat(image.height))
        context.rotate(by: .pi)
        context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
        guard let result = context.makeImage() else {
            throw ImageProcessorError.renderFailed
        }
        return result
    }


    /// 六色量化（可选的风格化前置 + 可选的色调映射前置 + 六色映射）。纯像素计算，可在任意线程执行。
    nonisolated static func computeQuantized(
        _ image: CGImage,
        algorithm: QuantizationAlgorithm,
        prePass: QuantizationPrePass = .identity,
        options: QuantizationOptions = .standard
    ) throws -> CGImage {
        let input: CGImage
        switch prePass {
        case .identity:
            input = image
        }
        // 色调映射前置：在风格化前置之后、量化之前逐像素施加。
        let mapped: CGImage
        if let toneMapping = options.toneMapping {
            mapped = try applyToneMapping(input, toneMapping)
        } else {
            mapped = input
        }
        let width = mapped.width
        let height = mapped.height

        guard let sourceContext = CGContext(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: width * 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else {
            throw ImageProcessorError.renderFailed
        }
        sourceContext.draw(mapped, in: CGRect(x: 0, y: 0, width: width, height: height))
        guard let sourceData = sourceContext.makeImage(),
              let dataProvider = sourceData.dataProvider,
              let cfData = dataProvider.data,
              let pixelPointer = CFDataGetBytePtr(cfData) else {
            throw ImageProcessorError.renderFailed
        }
        let rgba = [UInt8](UnsafeBufferPointer(start: pixelPointer, count: width * height * 4))

        let indices: [Int]
        if algorithm == .yliluoma {
            indices = YliluomaDither.quantize(rgba: rgba, width: width, height: height)
        } else {
            indices = quantizeWithErrorDiffusion(
                rgba: rgba,
                width: width,
                height: height,
                algorithm: algorithm,
                options: options
            )
        }

        var output = [UInt8](repeating: 255, count: width * height * 4)
        for (index, paletteIndex) in indices.enumerated() {
            let color = Palette.sixColors[paletteIndex]
            output[index * 4] = color.r
            output[index * 4 + 1] = color.g
            output[index * 4 + 2] = color.b
            output[index * 4 + 3] = 255
        }

        guard let outputContext = CGContext(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: width * 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ),
              let outputBuffer = outputContext.data else {
            throw ImageProcessorError.renderFailed
        }
        memcpy(outputBuffer, output, output.count)
        guard let result = outputContext.makeImage() else {
            throw ImageProcessorError.renderFailed
        }
        return result
    }

    /// 对整图施加色调映射前置：逐像素调用 `ColorMath.toneMap`，alpha 保持不变，返回新图。
    nonisolated static func applyToneMapping(_ image: CGImage, _ toneMapping: ToneMapping) throws -> CGImage {
        let width = image.width
        let height = image.height

        guard let sourceContext = CGContext(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: width * 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else {
            throw ImageProcessorError.renderFailed
        }
        sourceContext.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
        guard let sourceData = sourceContext.makeImage(),
              let dataProvider = sourceData.dataProvider,
              let cfData = dataProvider.data,
              let pixelPointer = CFDataGetBytePtr(cfData) else {
            throw ImageProcessorError.renderFailed
        }

        var output = [UInt8](repeating: 255, count: width * height * 4)
        for i in 0..<(width * height) {
            let mapped = ColorMath.toneMap(
                r: pixelPointer[i * 4],
                g: pixelPointer[i * 4 + 1],
                b: pixelPointer[i * 4 + 2],
                gamma: toneMapping.gamma,
                chromaMultiplier: toneMapping.chromaMultiplier
            )
            output[i * 4] = mapped.0
            output[i * 4 + 1] = mapped.1
            output[i * 4 + 2] = mapped.2
            output[i * 4 + 3] = pixelPointer[i * 4 + 3]
        }

        guard let outputContext = CGContext(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: width * 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ),
              let outputBuffer = outputContext.data else {
            throw ImageProcessorError.renderFailed
        }
        memcpy(outputBuffer, output, output.count)
        guard let result = outputContext.makeImage() else {
            throw ImageProcessorError.renderFailed
        }
        return result
    }

    /// 逐像素量化：返回每个像素的调色板下标。
    nonisolated private static func quantizeWithErrorDiffusion(
        rgba: [UInt8], width: Int, height: Int,
        algorithm: QuantizationAlgorithm, options: QuantizationOptions
    ) -> [Int] {
        let count = width * height
        let palette = Palette.sixColors
        let metric = options.metric

        // 工作缓冲（线性光或编码空间）；original 是未经误差污染的初值，供受保护像素使用
        var working = [Double](repeating: 0, count: count * 3)
        var protected = [Bool](repeating: false, count: count)
        // 精确色保护：调色板色打包成 UInt32 key 的集合，一次查找判定
        //（原实现逐像素对 6 个调色板色做闭包内元组比较）。
        let protectedKeys = options.preserveExactColors
            ? Set(palette.map { UInt32($0.r) << 16 | UInt32($0.g) << 8 | UInt32($0.b) })
            : []
        for i in 0..<count {
            for c in 0..<3 {
                let v = Double(rgba[i * 4 + c])
                working[i * 3 + c] = options.linearLight ? ColorMath.linearize(v / 255.0) : v
            }
            if options.preserveExactColors {
                let key = UInt32(rgba[i * 4]) << 16 | UInt32(rgba[i * 4 + 1]) << 8 | UInt32(rgba[i * 4 + 2])
                protected[i] = protectedKeys.contains(key)
            }
        }
        // original 只被受保护像素读取（必然开启 preserveExactColors）；选项关闭时不保留副本，
        // 省去首次扩散写入 working 触发的整缓冲写时复制。
        let original = options.preserveExactColors ? working : []

        // 调色板在工作空间里的值，以及在度量空间里的坐标（各算一次）
        let paletteWorking: [Double] = palette.flatMap { p -> [Double] in
            let values = [Double(p.r), Double(p.g), Double(p.b)]
            return options.linearLight ? values.map { ColorMath.linearize($0 / 255.0) } : values
        }
        let palettePoints = (0..<palette.count).map { i in
            ColorMath.metricPoint(r: paletteWorking[i * 3], g: paletteWorking[i * 3 + 1], b: paletteWorking[i * 3 + 2], metric: metric)
        }
        let fixedKernel = algorithm.fixedKernel
        // 扩散步进权重只依赖核：整次量化只算一次（原实现逐像素重建 taps 数组，
        // 528×792 图约 41.8 万次数组分配）。
        let diffusionTaps: [(dx: Int, dy: Int, weight: Double)] = fixedKernel.map { kernel in
            let divisor = Double(kernel.divisor)
            return kernel.taps.map { ($0.dx, $0.dy, Double($0.numerator) / divisor) }
        } ?? []

        var output = [Int](repeating: 1, count: count)
        for y in 0..<height {
            let reversed = options.serpentine && y % 2 == 1
            let direction = reversed ? -1 : 1
            for step in 0..<width {
                let x = reversed ? width - 1 - step : step
                let i = y * width + x
                let base = i * 3
                let useOriginal = protected[i]
                // 受保护像素读未经误差污染的初值，其余像素读工作值
                let r = useOriginal ? original[base] : working[base]
                let g = useOriginal ? original[base + 1] : working[base + 1]
                let b = useOriginal ? original[base + 2] : working[base + 2]

                let chosen = nearestPaletteIndex(r: r, g: g, b: b, metric: metric, palettePoints: palettePoints)
                output[i] = chosen
                if algorithm == .none || useOriginal { continue }

                let er = r - paletteWorking[chosen * 3]
                let eg = g - paletteWorking[chosen * 3 + 1]
                let eb = b - paletteWorking[chosen * 3 + 2]

                // 扩散只发生在固定核算法上（none 已在上方跳过，yliluoma 走独立路径）。
                guard !diffusionTaps.isEmpty else { continue }
                for tap in diffusionTaps {
                    let nx = x + tap.dx * direction
                    let ny = y + tap.dy
                    guard nx >= 0, nx < width, ny >= 0, ny < height else { continue }
                    let target = (ny * width + nx) * 3
                    working[target] += er * tap.weight
                    working[target + 1] += eg * tap.weight
                    working[target + 2] += eb * tap.weight
                }
            }
        }
        return output
    }

    /// 最近的调色板下标；平局取调色板顺序在前的。
    nonisolated private static func nearestPaletteIndex(
        r: Double, g: Double, b: Double, metric: ColorMetric, palettePoints: [(Double, Double, Double)]
    ) -> Int {
        let point = ColorMath.metricPoint(r: r, g: g, b: b, metric: metric)
        var best = 0
        var bestDistance = Double.greatestFiniteMagnitude
        for (i, p) in palettePoints.enumerated() {
            let distance = ColorMath.metricDistance(metric: metric, point, p)
            if distance < bestDistance {
                best = i
                bestDistance = distance
            }
        }
        return best
    }
}

enum ImageProcessorError: LocalizedError {
    case invalidImage
    case invalidTargetSize
    case renderFailed

    var errorDescription: String? {
        switch self {
        case .invalidImage:
            return "无法读取所选图片"
        case .invalidTargetSize:
            return "目标像素必须大于 0"
        case .renderFailed:
            return "图片处理失败"
        }
    }
}
