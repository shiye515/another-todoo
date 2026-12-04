import CoreGraphics
import Foundation
import ImageIO
import os

/// 图片库：条目元数据与处理成果（裁剪成品 + 各量化变体图）的持久化与内存缓存。
///
/// 存储布局：
/// `<libraryDirectory>/manifest.json`             条目元数据（原子写入）
/// `<libraryDirectory>/<UUID>/processed.png`      528×792 裁剪成品
/// `<libraryDirectory>/<UUID>/text-base.png`      照片加字的原始底图快照（首次文字编辑后存在）
/// `<libraryDirectory>/<UUID>/<变体文件名>`        各量化变体图（文件名由 QuantizedVariant 注册表给出）
@MainActor
final class ImageLibrary: NSObject, ObservableObject {
    /// 条目目录内的持久化图片：裁剪成品图、文字编辑底图快照与量化变体图。
    enum ImageFile: Hashable {
        case processed
        /// 照片加字的原始底图（首次文字编辑确认时从成品图快照，之后恒以此渲染）。
        case textBase
        case variant(QuantizedVariant)

        var fileName: String {
            switch self {
            case .processed: return "processed.png"
            case .textBase: return "text-base.png"
            case .variant(let variant): return variant.fileName
            }
        }
    }

    /// 重新量化进行中状态：条目 × 变体粒度。
    struct RequantizingKey: Hashable {
        let entryID: UUID
        let variantID: String
    }

    @Published private(set) var entries: [LibraryImage] = []
    /// 正在重新量化的（条目, 变体）组合。
    @Published private(set) var requantizingKeys: Set<RequantizingKey> = []
    @Published private(set) var lastError: String?

    /// 文字图条目保留的唯一变体 id（标准量化）。
    static let textImageVariantID = "plain"

    private let logger = Logger(subsystem: "com.todoo.TodooCardMacApp", category: "library")
    /// 图片库根目录（内部可见，供 UI 测试接缝重置数据）。
    let directory: URL
    private let manifestURL: URL
    private var imageCache: [Key: PlatformImage] = [:]
    /// 预览专用缓存（显示色矫正后的量化变体图）。发送/持久化路径继续用 imageCache，
    /// 两者必须同步失效，绝不混存。
    private var previewCache: [Key: PlatformImage] = [:]
    private var loadCompleted = false

    private struct Key: Hashable {
        let id: UUID
        let file: ImageFile
    }

    /// directory 传入自定义目录（单元测试）；默认使用 Application Support。
    init(directory: URL? = nil) {
        let base = directory ?? FileManager.default
            .urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("TodooCardMacApp/ImageLibrary", isDirectory: true)
        self.directory = base
        self.manifestURL = base.appendingPathComponent("manifest.json")
        super.init()
        try? FileManager.default.createDirectory(at: base, withIntermediateDirectories: true)
    }

    // MARK: - 加载

    /// 启动加载：读取 manifest，剔除成品缺失的条目并清理元数据；随后后台补建缺失的量化图。
    func loadOnLaunch() {
        guard !loadCompleted else { return }
        loadCompleted = true
        loadFromDisk()
        removeOrphanVariantImages()
        normalizeTextImageVariants()
        invalidateOutdatedVariantImages()
        Task { await regenerateMissingVariantImages() }
    }

    func loadFromDisk() {
        imageCache.removeAll()
        previewCache.removeAll()
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        guard let data = try? Data(contentsOf: manifestURL) else {
            logger.info("启动加载：manifest 不存在（首次运行）")
            entries = []
            return
        }
        guard let loaded = try? decoder.decode([LibraryImage].self, from: data) else {
            logger.error("启动加载：manifest 解码失败")
            entries = []
            return
        }
        var selectionNormalized = false
        let valid = loaded.compactMap { entry -> LibraryImage? in
            guard FileManager.default.fileExists(atPath: processedURL(for: entry).path) else { return nil }
            var entry = entry
            // 未知或规划中的变体 id 视为未选中（旧数据 / 未来变体降级）。
            if let id = entry.selectedVariantID, QuantizedVariant.implementedVariant(withID: id) == nil {
                entry.selectedVariantID = nil
                selectionNormalized = true
            }
            return entry
        }
        entries = valid
        if valid.count != loaded.count || selectionNormalized {
            logger.info("启动清理：移除 \(loaded.count - valid.count) 个成品缺失的条目")
            saveManifest()
        }
        logger.info("图片库加载完成：\(valid.count) 个条目")
    }

    /// 库目录下记录"已应用的量化器修订号"的边车文件。
    private var quantizerRevisionURL: URL {
        directory.appendingPathComponent("quantizer-revision.txt")
    }

    /// 量化器修订号升高后，删除修订号高于已应用值的变体量化图（成品图、清单、选中状态不动），
    /// 随后由缺失补建机制按当前算法重算。
    func invalidateOutdatedVariantImages() {
        let current = QuantizedVariant.quantizerRevision
        let stored = (try? String(contentsOf: quantizerRevisionURL, encoding: .utf8))?
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard stored != String(current) else { return }
        // 没有边车文件或内容无法解析：库里的量化图都出自修订号 1 的量化器。
        let applied = Int(stored ?? "") ?? 1
        for entry in entries {
            for variant in QuantizedVariant.implemented where variant.revision > applied {
                try? FileManager.default.removeItem(at: fileURL(for: entry, file: .variant(variant)))
            }
        }
        imageCache = imageCache.filter { entry in
            if case .variant = entry.key.file { return false }
            return true
        }
        previewCache = previewCache.filter { entry in
            if case .variant = entry.key.file { return false }
            return true
        }
        try? String(current).write(to: quantizerRevisionURL, atomically: true, encoding: .utf8)
        logger.info("量化器修订号 \(applied, privacy: .public) -> \(current, privacy: .public)：已清除受影响变体的旧量化图")
    }

    /// 清理已下线变体遗留的量化图（不在注册表中的 PNG，如历史版本的线稿填充）。
    /// 成品图、文字编辑底图快照与在册变体图不动；与修订号无关，每次启动加载后执行。
    func removeOrphanVariantImages() {
        let currentFileNames = Set(QuantizedVariant.implemented.map(\.fileName))
        let keepNames: Set<String> = [ImageFile.processed.fileName, ImageFile.textBase.fileName]
        for entry in entries {
            let dir = entryDirectory(for: entry)
            let contents = (try? FileManager.default.contentsOfDirectory(atPath: dir.path)) ?? []
            for name in contents
            where name.hasSuffix(".png") && !keepNames.contains(name) && !currentFileNames.contains(name) {
                try? FileManager.default.removeItem(at: dir.appendingPathComponent(name))
                logger.info("清理下线变体残留：\(name, privacy: .public)")
            }
        }
    }

    /// 文字图条目仅保留标准量化变体（纯两色图对抖动等算法无收益）：
    /// 启动时删除其余已实现变体的量化图，并把选中状态归一到标准量化。
    func normalizeTextImageVariants() {
        guard let plain = QuantizedVariant.implementedVariant(withID: Self.textImageVariantID) else { return }
        for entry in entries where isTextImage(entry) {
            removeNonPlainVariants(of: entry)
            if entry.selectedVariantID != plain.id {
                selectVariant(plain, for: entry)
            }
        }
    }

    /// 文字图条目删除其余已实现变体的量化图（保留标准量化）并失效缓存。
    private func removeNonPlainVariants(of entry: LibraryImage) {
        for variant in QuantizedVariant.implemented where variant.id != Self.textImageVariantID {
            let url = fileURL(for: entry, file: .variant(variant))
            guard FileManager.default.fileExists(atPath: url.path) else { continue }
            try? FileManager.default.removeItem(at: url)
            imageCache[Key(id: entry.id, file: .variant(variant))] = nil
            previewCache[Key(id: entry.id, file: .variant(variant))] = nil
        }
    }

    /// 文字图条目：有文字来源且背景为纯色（照片加字条目按照片处理，保留全部变体）。
    func isTextImage(_ entry: LibraryImage) -> Bool {
        guard let source = textSource(for: entry) else { return false }
        if case .own = source.background { return false }
        return true
    }

    /// 补建缺失的变体量化图（启动自愈，后台执行）。
    func regenerateMissingVariantImages() async {
        for entry in entries where variantFilesMissing(entry) {
            logger.info("补建量化图：\(entry.displayName, privacy: .public)")
            await generateVariants(for: entry)
        }
    }

    /// 缺失任一已实现变体的量化图。
    func variantFilesMissing(_ entry: LibraryImage) -> Bool {
        let required = isTextImage(entry)
            ? QuantizedVariant.implemented.filter { $0.id == Self.textImageVariantID }
            : QuantizedVariant.implemented
        return required.contains { variant in
            !FileManager.default.fileExists(atPath: fileURL(for: entry, file: .variant(variant)).path)
        }
    }

    // MARK: - 增删

    /// 入库：写成品 PNG，即时生成并持久化全部已实现变体量化图，追加条目。
    @discardableResult
    func add(
        displayName: String,
        processedCGImage: CGImage,
        configuration: ImageEditConfiguration
    ) async throws -> LibraryImage {
        let entry = LibraryImage(
            id: UUID(),
            displayName: displayName,
            addedAt: Date(),
            configuration: configuration
        )
        let entryDirectory = entryDirectory(for: entry)
        try FileManager.default.createDirectory(at: entryDirectory, withIntermediateDirectories: true)
        try writePNG(processedCGImage, to: entryDirectory.appendingPathComponent(ImageFile.processed.fileName))

        // 成品先行入库（占位）：条目立即出现在列表，变体量化在后台异步生成，
        // 不阻塞主线程（逐像素量化每变体数百毫秒，5 个变体同步执行会冻结界面）。
        entries.append(entry)
        saveManifest()
        imageCache[Key(id: entry.id, file: .processed)] = PlatformImageIO.image(from: processedCGImage)
        logger.info("入库：\(displayName, privacy: .public)（成品已写，变体后台生成）")
        Task { await generateVariants(for: entry) }
        return entry
    }

    /// 后台逐个生成缺失的变体量化图（新入库条目与缺失自愈共用）。
    /// 计算在 detached 任务执行；进度经 requantizingKeys 反映到界面（占位/转圈）。
    func generateVariants(for entry: LibraryImage) async {
        guard let processed = try? processedCGImage(for: entry) else {
            logger.error("变体生成失败：成品图解码失败")
            return
        }
        // 文字图条目仅生成标准量化（其余算法对纯两色图无收益）。
        let variants = isTextImage(entry)
            ? QuantizedVariant.implemented.filter { $0.id == Self.textImageVariantID }
            : QuantizedVariant.implemented
        for variant in variants {
            let fileURL = fileURL(for: entry, file: .variant(variant))
            guard !FileManager.default.fileExists(atPath: fileURL.path) else { continue }
            let key = RequantizingKey(entryID: entry.id, variantID: variant.id)
            requantizingKeys.insert(key)
            defer { requantizingKeys.remove(key) }
            do {
                let quantized = try await computeVariant(processed, variant)
                try writePNG(quantized, to: fileURL)
                imageCache[Key(id: entry.id, file: .variant(variant))] = PlatformImageIO.image(from: quantized)
                previewCache[Key(id: entry.id, file: .variant(variant))] = nil  // 预览缓存失效，下次显示重建
            } catch {
                logger.error(
                    "变体生成失败：\(variant.name, privacy: .public) \(error.localizedDescription, privacy: .public)"
                )
                lastError = "量化图生成失败：\(variant.name)"
            }
        }
        // 文字图条目默认选中标准量化（唯一变体，发送即用）。
        if isTextImage(entry), entry.selectedVariantID == nil,
           let plain = QuantizedVariant.implementedVariant(withID: Self.textImageVariantID) {
            selectVariant(plain, for: entry)
        }
        logger.info("变体生成完成：\(entry.displayName, privacy: .public)")
    }

    /// 单个变体的量化计算（detached 执行，规格约束：不阻塞主线程）。
    private func computeVariant(
        _ processed: CGImage,
        _ variant: QuantizedVariant
    ) async throws -> CGImage {
        try await Task.detached(priority: .userInitiated) {
            try ImageProcessor.computeQuantized(
                processed,
                algorithm: variant.algorithm,
                prePass: variant.prePass,
                options: variant.options
            )
        }.value
    }

    /// 删除条目：移除条目目录（成品 + 各变体量化图）与元数据。
    func remove(_ entry: LibraryImage) {
        try? FileManager.default.removeItem(at: entryDirectory(for: entry))
        entries.removeAll { $0.id == entry.id }
        imageCache = imageCache.filter { $0.key.id != entry.id }
        previewCache = previewCache.filter { $0.key.id != entry.id }
        saveManifest()
        logger.info("删除条目：\(entry.displayName, privacy: .public)")
    }

    // MARK: - 变体选中

    /// 设置条目当前选中的量化变体（底部统一发送的版本）并持久化到 manifest。
    /// 仅接受已实现变体（规划中变体不可选中）；传 nil 清除选中。
    func selectVariant(_ variant: QuantizedVariant?, for entry: LibraryImage) {
        guard let index = entries.firstIndex(where: { $0.id == entry.id }) else { return }
        let variantID = variant.flatMap { $0.isPlanned ? nil : $0.id }
        guard entries[index].selectedVariantID != variantID else { return }
        entries[index].selectedVariantID = variantID
        saveManifest()
    }

    // MARK: - 重新量化

    /// 从成品图重新生成指定变体的量化图并覆盖持久化副本与内存缓存。
    /// 同一（条目, 变体）的重新量化不可重复触发；规划中变体不参与重算。
    func requantize(_ entry: LibraryImage, variant: QuantizedVariant) async throws {
        let key = RequantizingKey(entryID: entry.id, variantID: variant.id)
        guard !variant.isPlanned, !requantizingKeys.contains(key) else { return }
        if isTextImage(entry), variant.id != Self.textImageVariantID { return }
        requantizingKeys.insert(key)
        defer { requantizingKeys.remove(key) }
        do {
            let processed = try processedCGImage(for: entry)
            let quantized = try await computeVariant(processed, variant)
            try writePNG(quantized, to: entryDirectory(for: entry).appendingPathComponent(variant.fileName))
            imageCache[Key(id: entry.id, file: .variant(variant))] = PlatformImageIO.image(from: quantized)
            previewCache[Key(id: entry.id, file: .variant(variant))] = nil  // 预览缓存失效，下次显示重建
            logger.info("重新量化完成：\(entry.displayName, privacy: .public) / \(variant.name, privacy: .public)")
        } catch {
            lastError = "重新量化失败：\(error.localizedDescription)"
            logger.error("重新量化失败：\(error.localizedDescription, privacy: .public)")
            throw error
        }
    }

    /// 从成品图依次重算全部已实现变体并覆盖持久化副本（「重新量化全部」）。
    func requantizeAll(_ entry: LibraryImage) async throws {
        // 文字图条目仅重算标准量化（其余算法不适用）。
        let variants = isTextImage(entry)
            ? QuantizedVariant.implemented.filter { $0.id == Self.textImageVariantID }
            : QuantizedVariant.implemented
        for variant in variants {
            try await requantize(entry, variant: variant)
        }
    }

    // MARK: - 图片访问

    /// 条目图片（缓存优先，未命中时同步解码并缓存）。
    func image(for entry: LibraryImage, file: ImageFile) -> PlatformImage? {
        let key = Key(id: entry.id, file: file)
        if let cached = imageCache[key] { return cached }
        guard let image = PlatformImageIO.image(contentsOf: fileURL(for: entry, file: file)) else { return nil }
        imageCache[key] = image
        return image
    }

    /// 预览专用：显示色矫正后的量化变体图（独立缓存）。
    /// 发送/持久化路径继续用 image(for:file:)；成品图（.processed）不矫正。
    func previewImage(for entry: LibraryImage, file: ImageFile) -> PlatformImage? {
        guard case .variant = file else {
            return image(for: entry, file: file)
        }
        let key = Key(id: entry.id, file: file)
        if let cached = previewCache[key] { return cached }
        guard let source = image(for: entry, file: file),
              let cgImage = PlatformImageIO.cgImage(from: source) else { return nil }
        let corrected = PlatformImageIO.image(from: ImageProcessor.applyDisplayColorCorrection(cgImage))
        previewCache[key] = corrected
        return corrected
    }

    /// 变体量化图的文件大小与修改时间（详情区底部操作栏的选中信息）。
    func variantFileInfo(for entry: LibraryImage, variant: QuantizedVariant) -> (size: Int, modified: Date)? {
        let url = fileURL(for: entry, file: .variant(variant))
        guard let attributes = try? FileManager.default.attributesOfItem(atPath: url.path),
              let size = attributes[.size] as? Int,
              let modified = attributes[.modificationDate] as? Date else { return nil }
        return (size, modified)
    }

    // MARK: - 文字图来源

    /// 条目目录内的文字图来源 sidecar（不改 manifest.json 格式）。
    private func textSourceURL(for entry: LibraryImage) -> URL {
        entryDirectory(for: entry).appendingPathComponent("text-source.json")
    }

    /// 条目的文字图来源（缺失或损坏返回 nil；照片条目恒为 nil）。
    func textSource(for entry: LibraryImage) -> TextImageSource? {
        guard let data = try? Data(contentsOf: textSourceURL(for: entry)) else { return nil }
        return try? JSONDecoder().decode(TextImageSource.self, from: data)
    }

    /// 原子写入文字图来源 sidecar。
    func saveTextSource(_ source: TextImageSource, for entry: LibraryImage) {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        do {
            let data = try encoder.encode(source)
            try data.write(to: textSourceURL(for: entry), options: .atomic)
        } catch {
            logger.error("文字图来源写入失败：\(error.localizedDescription, privacy: .public)")
        }
    }

    /// 该条目是否为文字图（详情区「编辑文字」入口的显示依据）。
    func hasTextSource(_ entry: LibraryImage) -> Bool {
        FileManager.default.fileExists(atPath: textSourceURL(for: entry).path)
    }

    /// 二次编辑确认：覆盖成品图、更新来源 sidecar、重算全部量化变体。
    /// 条目名称、持久化位置、选中变体与发送能力保持不变。
    /// 照片加字（`.own` 底图）：首次确认前先快照当时成品图为 `text-base.png`，
    /// 之后再次编辑恒以该快照渲染，避免文字叠加在已合成成品上。
    func replaceProcessed(
        _ image: CGImage,
        textSource: TextImageSource,
        for entry: LibraryImage
    ) async throws {
        if case .own = textSource.background,
           !FileManager.default.fileExists(atPath: fileURL(for: entry, file: .textBase).path) {
            let base = try processedCGImage(for: entry)
            try writePNG(base, to: fileURL(for: entry, file: .textBase))
            imageCache[Key(id: entry.id, file: .textBase)] = nil
        }
        try writePNG(image, to: processedURL(for: entry))
        saveTextSource(textSource, for: entry)
        imageCache[Key(id: entry.id, file: .processed)] = PlatformImageIO.image(from: image)
        try await requantizeAll(entry)
        // 收敛为文字图（纯色来源）时清理其余变体并把选中归一到标准量化。
        if isTextImage(entry) {
            removeNonPlainVariants(of: entry)
            if entry.selectedVariantID != Self.textImageVariantID,
               let plain = QuantizedVariant.implementedVariant(withID: Self.textImageVariantID) {
                selectVariant(plain, for: entry)
            }
        }
        logger.info("文字图重生成完成：\(entry.displayName, privacy: .public)")
    }

    // MARK: - 私有工具

    private func entryDirectory(for entry: LibraryImage) -> URL {
        directory.appendingPathComponent(entry.id.uuidString, isDirectory: true)
    }

    private func fileURL(for entry: LibraryImage, file: ImageFile) -> URL {
        entryDirectory(for: entry).appendingPathComponent(file.fileName)
    }

    private func processedURL(for entry: LibraryImage) -> URL {
        fileURL(for: entry, file: .processed)
    }

    private func processedCGImage(for entry: LibraryImage) throws -> CGImage {
        guard let cgImage = PlatformImageIO.cgImage(contentsOf: processedURL(for: entry)) else {
            throw ImageProcessorError.renderFailed
        }
        return cgImage
    }

    private func writePNG(_ cgImage: CGImage, to url: URL) throws {
        try PlatformImageIO.writePNG(cgImage, to: url)
    }

    private func saveManifest() {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        do {
            let data = try encoder.encode(entries)
            try data.write(to: manifestURL, options: .atomic)
        } catch {
            logger.error("manifest 写入失败：\(error.localizedDescription, privacy: .public)")
        }
    }
}
