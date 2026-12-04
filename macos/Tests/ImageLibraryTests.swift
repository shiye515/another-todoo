import CoreGraphics
import Foundation
import XCTest

@testable import TodooCardMacApp

/// 图片库服务测试：使用临时目录注入，覆盖添加/删除/持久化/自愈。
@MainActor
final class ImageLibraryTests: XCTestCase {
    private var directory: URL!

    override func setUpWithError() throws {
        directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("ImageLibraryTests-\(UUID().uuidString)", isDirectory: true)
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: directory)
    }

    private func makeLibrary() -> ImageLibrary {
        ImageLibrary(directory: directory)
    }

    private func sampleCGImage(red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0) throws -> CGImage {
        let context = try XCTUnwrap(CGContext(
            data: nil,
            width: 64,
            height: 64,
            bitsPerComponent: 8,
            bytesPerRow: 64 * 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ))
        context.setFillColor(CGColor(red: red, green: green, blue: blue, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: 64, height: 64))
        return try XCTUnwrap(context.makeImage())
    }

    private func entryDirectory(_ entry: LibraryImage) -> URL {
        directory.appendingPathComponent(entry.id.uuidString, isDirectory: true)
    }

    func testAddMultipleEntriesNoOverwrite() async throws {
        let library = makeLibrary()
        let first = try await library.add(
            displayName: "A",
            processedCGImage: sampleCGImage(),
            configuration: .todooCard528x792
        )
        await library.generateVariants(for: first)
        let second = try await library.add(
            displayName: "B",
            processedCGImage: sampleCGImage(red: 1, green: 1, blue: 1),
            configuration: .todooCard528x792
        )
        await library.generateVariants(for: first)
        await library.generateVariants(for: second)
        XCTAssertNotEqual(first.id, second.id)
        XCTAssertEqual(library.entries.count, 2)
        XCTAssertEqual(library.entries.map(\.displayName), ["A", "B"])

        // 每个条目目录包含成品 + 全部已实现变体量化图
        for entry in [first, second] {
            let fileNames = [ImageLibrary.ImageFile.processed.fileName]
                + QuantizedVariant.implemented.map(\.fileName)
            for fileName in fileNames {
                XCTAssertTrue(
                    FileManager.default.fileExists(atPath: entryDirectory(entry).appendingPathComponent(fileName).path),
                    "缺少 \(fileName)"
                )
        await library.generateVariants(for: second)
            }
        }
    }

    func testRemoveOnlyTargetEntry() async throws {
        let library = makeLibrary()
        let first = try await library.add(displayName: "A", processedCGImage: sampleCGImage(), configuration: .todooCard528x792)
        await library.generateVariants(for: first)
        await library.generateVariants(for: first)
        let second = try await library.add(
            displayName: "B",
            processedCGImage: sampleCGImage(red: 1, green: 1, blue: 1),
            configuration: .todooCard528x792
        )
        await library.generateVariants(for: second)

        library.remove(first)

        XCTAssertEqual(library.entries.map(\.id), [second.id])
        // 目标条目目录被清理，其他条目不受影响
        XCTAssertFalse(FileManager.default.fileExists(atPath: entryDirectory(first).path))
        XCTAssertTrue(FileManager.default.fileExists(atPath: entryDirectory(second).path))
    }

    func testReloadPersistsEntries() async throws {
        let library = makeLibrary()
        let added = try await library.add(displayName: "A", processedCGImage: sampleCGImage(), configuration: .todooCard528x792)
        await library.generateVariants(for: added)
        await library.generateVariants(for: added)

        // 模拟重启：同目录的新实例
        let reloaded = makeLibrary()
        reloaded.loadFromDisk()

        XCTAssertEqual(reloaded.entries.count, 1)
        XCTAssertEqual(reloaded.entries.first?.id, added.id)
        XCTAssertEqual(reloaded.entries.first?.displayName, "A")
        XCTAssertEqual(reloaded.entries.first?.configuration, .todooCard528x792)
    }

    func testMissingProcessedDropsEntryAndCleansManifest() async throws {
        let library = makeLibrary()
        let entry = try await library.add(displayName: "A", processedCGImage: sampleCGImage(), configuration: .todooCard528x792)
        await library.generateVariants(for: entry)
        await library.generateVariants(for: entry)

        // 手动删除成品文件
        try FileManager.default.removeItem(at: entryDirectory(entry).appendingPathComponent("processed.png"))

        let reloaded = makeLibrary()
        reloaded.loadFromDisk()
        XCTAssertEqual(reloaded.entries.count, 0, "成品缺失的条目不应恢复")

        // manifest 已清理：再次加载仍为空
        let again = makeLibrary()
        again.loadFromDisk()
        XCTAssertEqual(again.entries.count, 0)
    }

    func testMissingQuantizedRegenerated() async throws {
        let library = makeLibrary()
        let entry = try await library.add(displayName: "A", processedCGImage: sampleCGImage(), configuration: .todooCard528x792)
        await library.generateVariants(for: entry)
        await library.generateVariants(for: entry)

        // 删除两个量化图
        try FileManager.default.removeItem(at: entryDirectory(entry).appendingPathComponent("quantized.png"))
        try FileManager.default.removeItem(at: entryDirectory(entry).appendingPathComponent("dithered.png"))
        XCTAssertTrue(library.variantFilesMissing(entry))

        // 自愈补建
        let reloaded = makeLibrary()
        reloaded.loadFromDisk()
        await reloaded.regenerateMissingVariantImages()

        XCTAssertTrue(FileManager.default.fileExists(atPath: entryDirectory(entry).appendingPathComponent("quantized.png").path))
        XCTAssertTrue(FileManager.default.fileExists(atPath: entryDirectory(entry).appendingPathComponent("dithered.png").path))
        XCTAssertFalse(reloaded.variantFilesMissing(reloaded.entries[0]))
    }

    func testRemovedVariantFilesAreCleanedUp() async throws {
        let library = makeLibrary()
        let entry = try await library.add(displayName: "A", processedCGImage: sampleCGImage(), configuration: .todooCard528x792)
        await library.generateVariants(for: entry)
        await library.generateVariants(for: entry)

        // 模拟历史版本（线稿填充）留下的下线变体残留
        let orphanURL = entryDirectory(entry).appendingPathComponent("lineart.png")
        try Data("orphan".utf8).write(to: orphanURL)

        library.removeOrphanVariantImages()

        XCTAssertFalse(FileManager.default.fileExists(atPath: orphanURL.path), "下线变体的残留文件应被清理")
        XCTAssertTrue(
            FileManager.default.fileExists(atPath: entryDirectory(entry).appendingPathComponent("processed.png").path),
            "成品图不应被清理"
        )
        XCTAssertTrue(
            FileManager.default.fileExists(atPath: entryDirectory(entry).appendingPathComponent("quantized.png").path),
            "在册变体不应被清理"
        )
    }

    func testRequantizeOverwritesPersistedCopies() async throws {
        let library = makeLibrary()
        let entry = try await library.add(displayName: "A", processedCGImage: sampleCGImage(), configuration: .todooCard528x792)
        await library.generateVariants(for: entry)
        await library.generateVariants(for: entry)
        let quantizedURL = entryDirectory(entry).appendingPathComponent("quantized.png")

        let before = try Data(contentsOf: quantizedURL)
        try await library.requantizeAll(entry)
        let after = try Data(contentsOf: quantizedURL)

        XCTAssertEqual(before, after, "同输入重算应产生相同字节（确定性输出）")
        XCTAssertTrue(library.requantizingKeys.isEmpty)
    }

    func testRequantizeVariantOnlyOverwritesThatVariant() async throws {
        let library = makeLibrary()
        let entry = try await library.add(displayName: "A", processedCGImage: sampleCGImage(), configuration: .todooCard528x792)
        await library.generateVariants(for: entry)
        await library.generateVariants(for: entry)
        let quantizedURL = entryDirectory(entry).appendingPathComponent("quantized.png")
        let ditheredURL = entryDirectory(entry).appendingPathComponent("dithered.png")
        let junk = Data("junk".utf8)
        try junk.write(to: quantizedURL)
        try junk.write(to: ditheredURL)

        let plain = try XCTUnwrap(QuantizedVariant.implementedVariant(withID: "plain"))
        try await library.requantize(entry, variant: plain)

        XCTAssertNotEqual(try Data(contentsOf: quantizedURL), junk, "目标变体应被重算覆盖")
        XCTAssertEqual(try Data(contentsOf: ditheredURL), junk, "其余变体不应被改动")
        XCTAssertTrue(library.requantizingKeys.isEmpty)
    }

    func testRequantizeAllOverwritesAllVariants() async throws {
        let library = makeLibrary()
        let entry = try await library.add(displayName: "A", processedCGImage: sampleCGImage(), configuration: .todooCard528x792)
        await library.generateVariants(for: entry)
        await library.generateVariants(for: entry)
        let junk = Data("junk".utf8)
        for variant in QuantizedVariant.implemented {
            try junk.write(to: entryDirectory(entry).appendingPathComponent(variant.fileName))
        }

        try await library.requantizeAll(entry)

        for variant in QuantizedVariant.implemented {
            XCTAssertNotEqual(
                try Data(contentsOf: entryDirectory(entry).appendingPathComponent(variant.fileName)),
                junk,
                "\(variant.name) 应被重算覆盖"
            )
        }
    }

    func testMissingSingleVariantFileRegenerated() async throws {
        let library = makeLibrary()
        let entry = try await library.add(displayName: "A", processedCGImage: sampleCGImage(), configuration: .todooCard528x792)
        await library.generateVariants(for: entry)
        await library.generateVariants(for: entry)
        let quantizedURL = entryDirectory(entry).appendingPathComponent("quantized.png")
        let before = try Data(contentsOf: quantizedURL)
        try FileManager.default.removeItem(at: entryDirectory(entry).appendingPathComponent("dithered.png"))
        XCTAssertTrue(library.variantFilesMissing(entry))

        let reloaded = makeLibrary()
        reloaded.loadFromDisk()
        await reloaded.regenerateMissingVariantImages()

        XCTAssertFalse(reloaded.variantFilesMissing(reloaded.entries[0]))
        XCTAssertEqual(try Data(contentsOf: quantizedURL), before, "未缺失的变体不应被重算")
        XCTAssertTrue(
            FileManager.default.fileExists(atPath: entryDirectory(entry).appendingPathComponent("dithered.png").path),
            "缺失的变体应被补建"
        )
    }

    // MARK: - 量化器修订号失效

    private var quantizerRevisionURL: URL { directory.appendingPathComponent("quantizer-revision.txt") }

    func testQuantizerRevisionInvalidatesOnlyChangedVariants() async throws {
        let library = makeLibrary()
        let entry = try await library.add(displayName: "A", processedCGImage: sampleCGImage(), configuration: .todooCard528x792)
        await library.generateVariants(for: entry)
        await library.generateVariants(for: entry)

        // 升级后首次启动的状态：边车文件尚不存在；dithered/quantized 写入垃圾数据便于区分。
        let junk = Data("junk".utf8)
        let ditheredURL = entryDirectory(entry).appendingPathComponent("dithered.png")
        let quantizedURL = entryDirectory(entry).appendingPathComponent("quantized.png")
        try junk.write(to: ditheredURL)
        try junk.write(to: quantizedURL)
        let floyd = try XCTUnwrap(QuantizedVariant.implementedVariant(withID: "floyd"))
        library.selectVariant(floyd, for: library.entries[0])
        XCTAssertFalse(FileManager.default.fileExists(atPath: quantizerRevisionURL.path))

        // 第一次调用：没有边车文件 → 按修订号 1 处理，删除修订号 2 的变体，修订号 1 的变体与成品图保留。
        library.invalidateOutdatedVariantImages()
        XCTAssertFalse(FileManager.default.fileExists(atPath: ditheredURL.path), "dithered.png 应被删除待补建")
        XCTAssertEqual(try Data(contentsOf: quantizedURL), junk, "quantized.png（修订号 1）不应被删除")
        XCTAssertTrue(
            FileManager.default.fileExists(atPath: entryDirectory(entry).appendingPathComponent("processed.png").path),
            "成品图不应被删除"
        )
        XCTAssertEqual(library.entries.first?.selectedVariantID, "floyd", "选中状态不应被改动")
        XCTAssertEqual(try String(contentsOf: quantizerRevisionURL, encoding: .utf8), "2", "边车文件应记录当前修订号")

        // 补建后 dithered.png 回来且不再是垃圾数据。
        await library.regenerateMissingVariantImages()
        XCTAssertTrue(FileManager.default.fileExists(atPath: ditheredURL.path))
        XCTAssertNotEqual(try Data(contentsOf: ditheredURL), junk)

        // 边车已是当前修订号：再次调用是无操作。
        library.invalidateOutdatedVariantImages()
        XCTAssertTrue(FileManager.default.fileExists(atPath: ditheredURL.path), "不应重复删除")

        // 模拟后续再升级（边车 = 1）：只删修订号 2 的变体，quantized.png 的字节不动。
        try "1".write(to: quantizerRevisionURL, atomically: true, encoding: .utf8)
        library.invalidateOutdatedVariantImages()
        XCTAssertFalse(FileManager.default.fileExists(atPath: ditheredURL.path))
        XCTAssertEqual(try Data(contentsOf: quantizedURL), junk, "修订号未变化的 quantized.png 不应被重算")
        XCTAssertEqual(try String(contentsOf: quantizerRevisionURL, encoding: .utf8), "2")
    }

    // MARK: - 变体选中持久化

    private var manifestURL: URL { directory.appendingPathComponent("manifest.json") }

    private func writeManifestJSON(_ json: String) throws {
        try Data(json.utf8).write(to: manifestURL)
    }

    func testLegacyManifestWithoutSelectionDecodesUnselected() async throws {
        let library = makeLibrary()
        let entry = try await library.add(displayName: "A", processedCGImage: sampleCGImage(), configuration: .todooCard528x792)
        await library.generateVariants(for: entry)
        await library.generateVariants(for: entry)

        // 重写为旧格式 manifest（无 selectedVariantID 字段）
        try writeManifestJSON("""
        [{"id":"\(entry.id.uuidString)","displayName":"A","addedAt":"2026-11-25T10:00:00Z","configuration":{"targetWidth":528,"targetHeight":792,"rotationDegrees":0,"cropMode":"按目标比例","zoom":1,"horizontalOffset":0.5,"verticalOffset":0.5,"ditheringEnabled":true}}]
        """)

        let reloaded = makeLibrary()
        reloaded.loadFromDisk()

        XCTAssertEqual(reloaded.entries.count, 1, "旧格式 manifest 应正常解码")
        XCTAssertEqual(reloaded.entries.first?.displayName, "A")
        XCTAssertNil(reloaded.entries.first?.selectedVariantID, "缺省字段应视为未选中")
    }

    func testUnknownOrPlannedVariantSelectionClearedOnLoad() async throws {
        let library = makeLibrary()
        let entry = try await library.add(displayName: "A", processedCGImage: sampleCGImage(), configuration: .todooCard528x792)
        await library.generateVariants(for: entry)
        await library.generateVariants(for: entry)
        let base = """
        [{"id":"\(entry.id.uuidString)","displayName":"A","addedAt":"2026-11-25T10:00:00Z","selectedVariantID":"%@","configuration":{"targetWidth":528,"targetHeight":792,"rotationDegrees":0,"cropMode":"按目标比例","zoom":1,"horizontalOffset":0.5,"verticalOffset":0.5,"ditheringEnabled":true}}]
        """

        for invalidID in ["future-algo", "nope"] {
            try writeManifestJSON(base.replacingOccurrences(of: "%@", with: invalidID))
            let reloaded = makeLibrary()
            reloaded.loadFromDisk()
            XCTAssertEqual(reloaded.entries.count, 1)
            XCTAssertNil(reloaded.entries.first?.selectedVariantID, "\(invalidID) 不可选中，应视为未选中")
        }
    }

    func testVariantSelectionPersistsAcrossReload() async throws {
        let library = makeLibrary()
        let entry = try await library.add(displayName: "A", processedCGImage: sampleCGImage(), configuration: .todooCard528x792)
        await library.generateVariants(for: entry)
        await library.generateVariants(for: entry)
        let floyd = try XCTUnwrap(QuantizedVariant.implementedVariant(withID: "floyd"))
        // 规划中变体（自造样例）不可选中
        let planned = QuantizedVariant(
            id: "future-algo",
            name: "Future",
            subtitle: "",
            summary: "",
            isPlanned: true,
            fileName: "future.png",
            algorithm: .atkinson,
            prePass: .identity
        )

        library.selectVariant(planned, for: entry)
        XCTAssertNil(library.entries.first?.selectedVariantID)

        library.selectVariant(floyd, for: entry)
        XCTAssertEqual(library.entries.first?.selectedVariantID, "floyd")

        let reloaded = makeLibrary()
        reloaded.loadFromDisk()
        XCTAssertEqual(reloaded.entries.first?.selectedVariantID, "floyd", "重启后应恢复选中状态")

        // 清除选中同样持久化
        reloaded.selectVariant(nil, for: try XCTUnwrap(reloaded.entries.first))
        let again = makeLibrary()
        again.loadFromDisk()
        XCTAssertNil(again.entries.first?.selectedVariantID)
    }

    // MARK: - 文字图来源 sidecar

    private func sidecarURL(_ entry: LibraryImage) -> URL {
        entryDirectory(entry).appendingPathComponent("text-source.json")
    }

    private func sampleTextSource(
        background: TextImageSource.Background = .color(RGB(r: 255, g: 255, b: 255)),
        fontSize: Int? = nil
    ) -> TextImageSource {
        TextImageSource(
            text: "你好\n世界",
            foreground: RGB(r: 0, g: 0, b: 0),
            background: background,
            fontSize: fontSize
        )
    }

    func testTextSourceRoundTripBothBackgroundStates() async throws {
        let library = makeLibrary()
        let backgroundEntry = try await library.add(
            displayName: "底图",
            processedCGImage: sampleCGImage(red: 1, green: 1, blue: 1),
            configuration: .todooCard528x792
        )
        let entry = try await library.add(
            displayName: "文字图",
            processedCGImage: sampleCGImage(),
            configuration: .todooCard528x792
        )
        XCTAssertFalse(library.hasTextSource(entry), "照片条目无来源 sidecar")

        // 纯色背景 + 自动字号（fontSize = null）
        let colorSource = sampleTextSource()
        library.saveTextSource(colorSource, for: entry)
        XCTAssertTrue(library.hasTextSource(entry))
        XCTAssertEqual(try XCTUnwrap(library.textSource(for: entry)), colorSource)

        // 图片背景 + 手动字号
        let entrySource = sampleTextSource(background: .entry(id: backgroundEntry.id), fontSize: 100)
        library.saveTextSource(entrySource, for: entry)
        XCTAssertEqual(try XCTUnwrap(library.textSource(for: entry)), entrySource)

        // 照片加字底图（own）
        let ownSource = sampleTextSource(background: .own, fontSize: 100)
        library.saveTextSource(ownSource, for: entry)
        XCTAssertEqual(try XCTUnwrap(library.textSource(for: entry)), ownSource)
    }

    func testCorruptTextSourceReturnsNilWithoutCrash() async throws {
        let library = makeLibrary()
        let entry = try await library.add(displayName: "A", processedCGImage: sampleCGImage(), configuration: .todooCard528x792)
        try Data("not-json".utf8).write(to: sidecarURL(entry))

        XCTAssertNil(library.textSource(for: entry), "损坏的 sidecar 应返回 nil（面板回退纯色可再编辑）")
    }

    func testPhotoTextEditingSnapshotsBaseAndAvoidsStacking() async throws {
        let library = makeLibrary()
        let entry = try await library.add(displayName: "照片", processedCGImage: sampleCGImage(), configuration: .todooCard528x792)
        await library.generateVariants(for: entry)
        XCTAssertFalse(library.hasTextSource(entry))
        XCTAssertNil(library.image(for: entry, file: .textBase), "照片条目初始无底图快照")

        let baseURL = entryDirectory(entry).appendingPathComponent("text-base.png")
        let processedURL = entryDirectory(entry).appendingPathComponent("processed.png")
        let source = TextImageSource(
            text: "字",
            foreground: RGB(r: 255, g: 0, b: 0),
            background: .own,
            fontSize: 100
        )
        try await library.replaceProcessed(sampleCGImage(red: 1, green: 1, blue: 1), textSource: source, for: entry)

        // 首次确认：当时成品图被快照为底图，成品被覆盖，来源持久化
        XCTAssertTrue(FileManager.default.fileExists(atPath: baseURL.path))
        XCTAssertNotEqual(try Data(contentsOf: baseURL), try Data(contentsOf: processedURL), "底图快照应为加字前的原始成品")
        XCTAssertEqual(try XCTUnwrap(library.textSource(for: entry)), source)

        // 再次编辑：底图快照不变（不叠加旧文字），成品与来源更新
        let textBaseBefore = try Data(contentsOf: baseURL)
        let processedBefore = try Data(contentsOf: processedURL)
        let secondSource = TextImageSource(
            text: "字二",
            foreground: RGB(r: 0, g: 0, b: 0),
            background: .own,
            fontSize: 100
        )
        try await library.replaceProcessed(sampleCGImage(red: 0, green: 1, blue: 0), textSource: secondSource, for: entry)
        XCTAssertEqual(try Data(contentsOf: baseURL), textBaseBefore, "再次编辑不得重新快照（避免文字叠加）")
        XCTAssertNotEqual(try Data(contentsOf: processedURL), processedBefore)
        XCTAssertEqual(try XCTUnwrap(library.textSource(for: entry)), secondSource)
    }

    func testOrphanCleanupKeepsTextBase() async throws {
        let library = makeLibrary()
        let entry = try await library.add(displayName: "照片", processedCGImage: sampleCGImage(), configuration: .todooCard528x792)
        let source = TextImageSource(
            text: "字",
            foreground: RGB(r: 255, g: 0, b: 0),
            background: .own,
            fontSize: 100
        )
        try await library.replaceProcessed(sampleCGImage(red: 1, green: 1, blue: 1), textSource: source, for: entry)
        // 伪造一个历史版本残留
        let orphanURL = entryDirectory(entry).appendingPathComponent("lineart.png")
        try Data("orphan".utf8).write(to: orphanURL)

        library.removeOrphanVariantImages()

        XCTAssertTrue(
            FileManager.default.fileExists(atPath: entryDirectory(entry).appendingPathComponent("text-base.png").path),
            "照片加字底图快照不应被孤儿清理删除"
        )
        XCTAssertFalse(FileManager.default.fileExists(atPath: orphanURL.path))
    }

    // MARK: - 文字图仅标准量化

    private func makeTextImageEntry(_ library: ImageLibrary, name: String) async throws -> LibraryImage {
        let entry = try await library.add(displayName: name, processedCGImage: sampleCGImage(), configuration: .todooCard528x792)
        library.saveTextSource(
            TextImageSource(
                text: "你好",
                foreground: RGB(r: 0, g: 0, b: 0),
                background: .color(RGB(r: 255, g: 255, b: 255)),
                fontSize: 100
            ),
            for: entry
        )
        return entry
    }

    func testTextImageEntryKeepsOnlyPlainVariant() async throws {
        let library = makeLibrary()
        let entry = try await makeTextImageEntry(library, name: "文字图")
        XCTAssertTrue(library.isTextImage(entry))

        await library.generateVariants(for: entry)

        let quantizedURL = entryDirectory(entry).appendingPathComponent("quantized.png")
        XCTAssertTrue(FileManager.default.fileExists(atPath: quantizedURL.path), "标准量化应生成")
        for variant in QuantizedVariant.implemented where variant.id != ImageLibrary.textImageVariantID {
            XCTAssertFalse(
                FileManager.default.fileExists(atPath: entryDirectory(entry).appendingPathComponent(variant.fileName).path),
                "\(variant.name) 不应为文字图生成"
            )
        }

        // 重新量化全部只算标准量化，其余变体不会被补建
        let junk = Data("junk".utf8)
        try junk.write(to: quantizedURL)
        try await library.requantizeAll(entry)
        XCTAssertNotEqual(try Data(contentsOf: quantizedURL), junk)
        for variant in QuantizedVariant.implemented where variant.id != ImageLibrary.textImageVariantID {
            XCTAssertFalse(
                FileManager.default.fileExists(atPath: entryDirectory(entry).appendingPathComponent(variant.fileName).path)
            )
        }
        XCTAssertEqual(library.entries.first?.selectedVariantID, ImageLibrary.textImageVariantID, "应默认选中标准量化")

        // 二次编辑确认（纯色来源）后同样收敛：陈旧的非标准量化变体被清理
        let floyd = try XCTUnwrap(QuantizedVariant.implementedVariant(withID: "floyd"))
        try Data("stale".utf8).write(to: entryDirectory(entry).appendingPathComponent(floyd.fileName))
        try await library.replaceProcessed(
            sampleCGImage(red: 1, green: 1, blue: 1),
            textSource: TextImageSource(
                text: "改",
                foreground: RGB(r: 0, g: 0, b: 0),
                background: .color(RGB(r: 255, g: 255, b: 255)),
                fontSize: 100
            ),
            for: entry
        )
        XCTAssertFalse(
            FileManager.default.fileExists(atPath: entryDirectory(entry).appendingPathComponent(floyd.fileName).path),
            "收敛为文字图后陈旧变体应被清理"
        )
        XCTAssertEqual(library.entries.first?.selectedVariantID, ImageLibrary.textImageVariantID)
    }

    func testTextImageLoadNormalizationCleansVariantsAndSelection() async throws {
        let library = makeLibrary()
        let entry = try await makeTextImageEntry(library, name: "文字图")
        await library.generateVariants(for: entry)
        // 模拟旧数据：非标准量化变体图存在 + 选中 floyd
        let floyd = try XCTUnwrap(QuantizedVariant.implementedVariant(withID: "floyd"))
        try Data("old".utf8).write(to: entryDirectory(entry).appendingPathComponent(floyd.fileName))
        library.selectVariant(floyd, for: entry)

        let reloaded = makeLibrary()
        reloaded.loadFromDisk()
        reloaded.normalizeTextImageVariants()

        XCTAssertEqual(reloaded.entries.first?.selectedVariantID, ImageLibrary.textImageVariantID, "选中应归一到标准量化")
        XCTAssertFalse(
            FileManager.default.fileExists(atPath: entryDirectory(entry).appendingPathComponent(floyd.fileName).path),
            "非标准量化变体图应被清理"
        )
        XCTAssertTrue(
            FileManager.default.fileExists(atPath: entryDirectory(entry).appendingPathComponent("quantized.png").path),
            "标准量化图保留"
        )
    }

    func testReplaceProcessedOverwritesAndRequantizes() async throws {
        let library = makeLibrary()
        let entry = try await library.add(displayName: "A", processedCGImage: sampleCGImage(), configuration: .todooCard528x792)
        await library.generateVariants(for: entry)
        let junk = Data("junk".utf8)
        for variant in QuantizedVariant.implemented {
            try junk.write(to: entryDirectory(entry).appendingPathComponent(variant.fileName))
        }

        // 照片路径（.own）：保留全部变体并全部重算
        let source = sampleTextSource(background: .own, fontSize: 100)
        try await library.replaceProcessed(sampleCGImage(red: 1, green: 1, blue: 1), textSource: source, for: entry)

        XCTAssertNotEqual(
            try Data(contentsOf: entryDirectory(entry).appendingPathComponent("processed.png")),
            junk,
            "成品图应被覆盖"
        )
        XCTAssertEqual(try XCTUnwrap(library.textSource(for: entry)), source, "来源 sidecar 应更新")
        XCTAssertEqual(library.entries.first?.displayName, "A", "条目名称不变")
        XCTAssertEqual(library.entries.first?.id, entry.id, "条目身份不变")
        for variant in QuantizedVariant.implemented {
            XCTAssertNotEqual(
                try Data(contentsOf: entryDirectory(entry).appendingPathComponent(variant.fileName)),
                junk,
                "\(variant.name) 应从新成品图重算"
            )
        }
    }
}
