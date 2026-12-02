import XCTest

@testable import TodooCardMacApp

/// 量化变体注册表测试：变体↔文件名/量化算法映射，planned 变体不进计算与持久化路径。
final class QuantizedVariantTests: XCTestCase {

    func testVariantFileAndAlgorithmMapping() {
        let plain = QuantizedVariant.implementedVariant(withID: "plain")
        XCTAssertEqual(plain?.fileName, "quantized.png")
        XCTAssertEqual(plain?.algorithm, QuantizationAlgorithm.none)

        let floyd = QuantizedVariant.implementedVariant(withID: "floyd")
        XCTAssertEqual(floyd?.fileName, "dithered.png")
        XCTAssertEqual(floyd?.algorithm, .floydSteinberg)

        let atkinson = QuantizedVariant.implementedVariant(withID: "atkinson")
        XCTAssertEqual(atkinson?.fileName, "atkinson.png")
        XCTAssertEqual(atkinson?.algorithm, .atkinson)

        let ostromoukhov = QuantizedVariant.implementedVariant(withID: "ostromoukhov")
        XCTAssertEqual(ostromoukhov?.fileName, "ostromoukhov.png")
        XCTAssertEqual(ostromoukhov?.algorithm, .ostromoukhov)

        let lineart = QuantizedVariant.implementedVariant(withID: "lineart")
        XCTAssertEqual(lineart?.fileName, "lineart.png")
        XCTAssertEqual(lineart?.algorithm, QuantizationAlgorithm.none)
        XCTAssertEqual(lineart?.prePass, .lineArt)

        // 既有误差扩散算法的前置为恒等（管线分层回归）
        XCTAssertEqual(plain?.prePass, .identity)
        XCTAssertEqual(floyd?.prePass, .identity)
        XCTAssertEqual(atkinson?.prePass, .identity)
        XCTAssertEqual(ostromoukhov?.prePass, .identity)
    }

    func testImplementedExcludesPlannedVariants() {
        XCTAssertEqual(QuantizedVariant.implemented, QuantizedVariant.registry.filter { !$0.isPlanned })
        XCTAssertFalse(QuantizedVariant.implemented.contains { $0.isPlanned }, "planned 变体不得进入已实现清单")
    }

    func testPlannedVariantNotInComputeOrPersistencePath() {
        // 未知 id 查不到已实现映射：不产出文件、不可选中
        XCTAssertNil(QuantizedVariant.implementedVariant(withID: "unknown"))
        // 已实现变体的文件名互不相同且均不为空
        let fileNames = QuantizedVariant.implemented.map(\.fileName)
        XCTAssertEqual(Set(fileNames).count, fileNames.count)
        XCTAssertTrue(fileNames.allSatisfy { !$0.isEmpty })
    }

    func testNewVariantsAreRegistered() {
        let newIDs = [
            "jjn", "stucki", "burkes", "sierra", "yliluoma",
            "tonemap-floyd", "lab-floyd", "oklab-floyd", "linear-floyd", "preserve-floyd",
        ]
        for id in newIDs {
            let variant = QuantizedVariant.implementedVariant(withID: id)
            XCTAssertNotNil(variant, "\(id) 应为已实现变体")
            XCTAssertFalse(variant?.isPlanned ?? true, "\(id) 不得是规划中变体")
            XCTAssertEqual(variant?.fileName, "\(id).png", "\(id) 的文件名应为 <id>.png")
        }
        XCTAssertEqual(QuantizedVariant.implemented.count, 15, "已实现变体共 15 个")
        let fileNames = QuantizedVariant.implemented.map(\.fileName)
        XCTAssertEqual(Set(fileNames).count, fileNames.count, "文件名互不相同")
    }

    func testRevisions() {
        let newIDs = [
            "jjn", "stucki", "burkes", "sierra", "yliluoma",
            "tonemap-floyd", "lab-floyd", "oklab-floyd", "linear-floyd", "preserve-floyd",
        ]
        for id in ["floyd", "atkinson", "ostromoukhov"] + newIDs {
            XCTAssertEqual(
                QuantizedVariant.implementedVariant(withID: id)?.revision, 2,
                "\(id) 的 revision 应为 2"
            )
        }
        XCTAssertEqual(QuantizedVariant.implementedVariant(withID: "plain")?.revision, 1)
        XCTAssertEqual(QuantizedVariant.implementedVariant(withID: "lineart")?.revision, 1)
        XCTAssertEqual(QuantizedVariant.quantizerRevision, 2)
    }
}
