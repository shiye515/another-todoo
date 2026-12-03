import CoreGraphics
import XCTest

@testable import TodooCardMacApp

/// 量化算法测试：四种抖动算法的输出约束（调色板、确定性、抖动行为、系数表不变量）。
final class QuantizationAlgorithmTests: XCTestCase {

    private let palette: [(UInt8, UInt8, UInt8)] = [
        (0, 0, 0), (255, 255, 255), (255, 255, 0), (255, 0, 0), (0, 0, 255), (0, 255, 0),
    ]

    private func makeCGImage(width: Int = 32, height: Int = 32, fill: (CGFloat, CGFloat, CGFloat)) throws -> CGImage {
        let context = try XCTUnwrap(CGContext(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: width * 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ))
        context.setFillColor(CGColor(red: fill.0, green: fill.1, blue: fill.2, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        return try XCTUnwrap(context.makeImage())
    }

    private func pixelBytes(_ image: CGImage) throws -> [UInt8] {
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
        return Array(UnsafeBufferPointer(start: data.assumingMemoryBound(to: UInt8.self), count: image.width * image.height * 4))
    }

    /// 用逐像素的 RGB 构造 8-bit RGBA 图；pixels 按行优先排列，长度必须等于 width × height。
    private func makeCGImage(width: Int, height: Int, pixels: [(UInt8, UInt8, UInt8)]) throws -> CGImage {
        XCTAssertEqual(pixels.count, width * height)
        let context = try XCTUnwrap(CGContext(
            data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ))
        var bytes = [UInt8]()
        bytes.reserveCapacity(pixels.count * 4)
        for p in pixels { bytes += [p.0, p.1, p.2, 255] }
        bytes.withUnsafeBytes { buffer in
            _ = context.data?.copyMemory(from: buffer.baseAddress!, byteCount: buffer.count)
        }
        return try XCTUnwrap(context.makeImage())
    }

    /// 调色板色对应的字母（B 黑、W 白、Y 黄、R 红、U 蓝、G 绿）；不是这六种颜色时返回 nil。
    private func paletteLetter(_ r: UInt8, _ g: UInt8, _ b: UInt8) -> Character? {
        switch (r, g, b) {
        case (0, 0, 0): return "B"
        case (255, 255, 255): return "W"
        case (255, 255, 0): return "Y"
        case (255, 0, 0): return "R"
        case (0, 0, 255): return "U"
        case (0, 255, 0): return "G"
        default: return nil
        }
    }

    /// 把量化图读成若干行字母（B 黑、W 白、Y 黄、R 红、U 蓝、G 绿）。
    private func letters(_ image: CGImage) throws -> [String] {
        let bytes = try pixelBytes(image)
        var rows: [String] = []
        for y in 0..<image.height {
            var row = ""
            for x in 0..<image.width {
                let o = (y * image.width + x) * 4
                let color = (bytes[o], bytes[o + 1], bytes[o + 2])
                let letter = try XCTUnwrap(
                    paletteLetter(color.0, color.1, color.2), "像素 (\(x), \(y)) 不是调色板色 \(color)"
                )
                row.append(letter)
            }
            rows.append(row)
        }
        return rows
    }

    func testOutputUsesOnlyPaletteColors() throws {
        let source = try makeCGImage(fill: (0.42, 0.37, 0.61))
        for algorithm in QuantizationAlgorithm.allCases {
            let output = try ImageProcessor.computeQuantized(source, algorithm: algorithm)
            let bytes = try pixelBytes(output)
            for index in 0..<(bytes.count / 4) {
                let color = (bytes[index * 4], bytes[index * 4 + 1], bytes[index * 4 + 2])
                XCTAssertTrue(palette.contains { $0 == color }, "\(algorithm) 输出含非调色板颜色 \(color)")
            }
        }
    }

    func testSolidBlackAndWhiteAreUnchangedForAllAlgorithms() throws {
        for algorithm in QuantizationAlgorithm.allCases {
            for fill in [(1.0, 1.0, 1.0), (0.0, 0.0, 0.0)] {
                let source = try makeCGImage(fill: (fill.0, fill.1, fill.2))
                let output = try ImageProcessor.computeQuantized(source, algorithm: algorithm)
                let bytes = try pixelBytes(output)
                let expected: UInt8 = fill.0 == 1.0 ? 255 : 0
                for index in 0..<(bytes.count / 4) {
                    XCTAssertEqual(bytes[index * 4], expected, "\(algorithm) 纯色图应保持纯色")
                }
            }
        }
    }

    func testMidGrayDithersToBlackAndWhiteMix() throws {
        let source = try makeCGImage(fill: (0.5, 0.5, 0.5))
        for algorithm: QuantizationAlgorithm in [
            .floydSteinberg, .atkinson,
            .stucki, .sierraTwoRow, .sierraLite, .yliluoma,
        ] {
            let bytes = try pixelBytes(try ImageProcessor.computeQuantized(source, algorithm: algorithm))
            var hasBlack = false
            var hasWhite = false
            for index in 0..<(bytes.count / 4) {
                if bytes[index * 4] == 0 { hasBlack = true }
                if bytes[index * 4] == 255 { hasWhite = true }
            }
            XCTAssertTrue(hasBlack && hasWhite, "\(algorithm) 中灰应抖动出黑白混合")
        }
    }

    func testErrorDiffusionMidGrayGrids() throws {
        // design.md 附录 A.5：8×4 纯灰 (128,128,128)，默认选项（蛇形），逐核的确定输出网格。
        let gray = [(UInt8, UInt8, UInt8)](repeating: (128, 128, 128), count: 8 * 4)
        let source = try makeCGImage(width: 8, height: 4, pixels: gray)
        let expected: [QuantizationAlgorithm: [String]] = [
            .floydSteinberg: [
                "WBWBWBWB",
                "BWBWBWBW",
                "WBWBWBWB",
                "BWBWBWBW",
            ],
            .atkinson: [
                "WBBWWBBW",
                "BBWWBBWW",
                "WWBBWWBB",
                "WBBWWBBW",
            ],
            .stucki: [
                "WBWBWBWB",
                "BWBWBWBW",
                "WBWBWBWB",
                "BWBWBWBW",
            ],
        ]
        for (algorithm, grid) in expected {
            let output = try ImageProcessor.computeQuantized(source, algorithm: algorithm)
            XCTAssertEqual(try letters(output), grid, "\(algorithm) 中灰网格应与附录 A.5 一致")
        }
    }

    func testSerpentineScanMirrorsKernel() throws {
        // design.md 附录 A.5 判别图：8×3，第 1 行左 4 个 (64,64,64)、右 4 个 (192,192,192)，其余 (128,128,128)。
        var pixels: [(UInt8, UInt8, UInt8)] = []
        for y in 0..<3 {
            for x in 0..<8 {
                pixels.append(y == 1 ? (x < 4 ? (64, 64, 64) : (192, 192, 192)) : (128, 128, 128))
            }
        }
        let source = try makeCGImage(width: 8, height: 3, pixels: pixels)

        let serpentine = try ImageProcessor.computeQuantized(source, algorithm: .floydSteinberg)
        XCTAssertEqual(try letters(serpentine)[2], "WWBWBBBW", "蛇形扫描下第 2 行应与附录 A.5 一致")

        let raster = try ImageProcessor.computeQuantized(
            source, algorithm: .floydSteinberg, options: QuantizationOptions(serpentine: false)
        )
        XCTAssertEqual(try letters(raster)[2], "WBWWBBWB", "关闭蛇形扫描后第 2 行应回到逐行结果")
    }

    // MARK: - 量化选项

    func testNearestColourPerMetric() throws {
        // design.md 附录 A.3：五种度量下的纯最近邻（.none 算法，1×1 图）。
        let cases: [(input: (UInt8, UInt8, UInt8), rgb: Character, oklab: Character, lab76: Character, lch2000: Character, oklch2000: Character)] = [
            ((128, 128, 128), "W", "R", "W", "R", "W"),
            ((64, 64, 64), "B", "U", "B", "B", "B"),
            ((200, 200, 200), "W", "W", "W", "W", "W"),
            ((128, 64, 32), "R", "R", "B", "R", "R"),
            ((224, 172, 105), "Y", "Y", "W", "Y", "W"),
            ((40, 40, 160), "U", "U", "U", "U", "U"),
            ((0, 128, 0), "G", "G", "G", "G", "G"),
        ]
        for (input, expectedRGB, expectedOklab, expectedLab76, expectedLch2000, expectedOklch2000) in cases {
            let source = try makeCGImage(width: 1, height: 1, pixels: [input])
            func letter(_ metric: ColorMetric) throws -> Character {
                let output = try ImageProcessor.computeQuantized(
                    source, algorithm: .none, options: QuantizationOptions(metric: metric)
                )
                return Array(try letters(output)[0])[0]
            }
            XCTAssertEqual(try letter(.rgb), expectedRGB, "rgb 最近色 of \(input)")
            XCTAssertEqual(try letter(.oklab), expectedOklab, "oklab 最近色 of \(input)")
            XCTAssertEqual(try letter(.lab76), expectedLab76, "lab76 最近色 of \(input)")
            XCTAssertEqual(try letter(.lch2000), expectedLch2000, "lch2000 最近色 of \(input)")
            XCTAssertEqual(try letter(.oklch2000), expectedOklch2000, "oklch2000 最近色 of \(input)")
        }
    }

    func testCiede2000PaletteDistances() {
        // design.md 附录 A.5：lch2000 度量下，输入色到六调色板色的 CIEDE2000 距离。
        // 调色板顺序 B / W / Y / R / U / G。CIEDE2000 只对小色差有效（design 决策 4），
        // 这里 (0,128,0) 到绿 34.50 最小、中灰判红——锁定为对照实验行为。
        let expected: [((UInt8, UInt8, UInt8), [Double])] = [
            ((128, 128, 128), [39.9345, 33.2390, 43.9585, 31.1966, 38.6632, 41.6890]),
            ((64, 64, 64), [17.5620, 61.1141, 67.1537, 38.7882, 33.6026, 64.1611]),
            ((200, 200, 200), [71.1987, 12.1161, 32.2197, 38.1556, 55.8163, 32.7615]),
            ((128, 64, 32), [32.3525, 56.7209, 62.5984, 24.1486, 46.5325, 71.8141]),
            ((224, 172, 105), [66.0123, 27.8085, 27.6815, 32.6146, 70.4412, 41.5108]),
            ((40, 40, 160), [32.4523, 69.3386, 99.4965, 52.1292, 11.1497, 85.0425]),
            ((0, 128, 0), [43.0494, 48.6718, 43.8637, 72.1823, 62.6561, 34.5046]),
            ((0, 119, 68), [39.2432, 49.0868, 49.4922, 67.7606, 52.3632, 40.0747]),
        ]
        let palettePoints = palette.map {
            ColorMath.metricPoint(r: Double($0.0), g: Double($0.1), b: Double($0.2), metric: .lch2000)
        }
        for (input, distances) in expected {
            let point = ColorMath.metricPoint(
                r: Double(input.0), g: Double(input.1), b: Double(input.2), metric: .lch2000)
            for (i, d) in distances.enumerated() {
                XCTAssertEqual(
                    ColorMath.ciede2000(point, palettePoints[i]), d, accuracy: 1e-4,
                    "lch2000 距离 of \(input) to palette[\(i)]")
            }
        }
    }

    func testCiede2000HueWrapDiscriminant() throws {
        // design.md 附录 A.6：深青 (0, 119, 68) 在 lch2000 度量下最近色为黑（ΔE00 黑 39.24 最小）。
        // CIEDE2000 的色相回绕项与 R_T 旋转项主导结果，锁定其行为。
        let source = try makeCGImage(width: 1, height: 1, pixels: [(0, 119, 68)])
        let output = try ImageProcessor.computeQuantized(
            source, algorithm: .none, options: QuantizationOptions(metric: .lch2000))
        XCTAssertEqual(Array(try letters(output)[0])[0], "B", "CIEDE2000 应把深青判为黑")
    }

    func testMetricChangesErrorDiffusionOutput() throws {
        // design.md 附录 A.5：8×4 纯色 (128,64,32) 的 Floyd–Steinberg 在三种度量下的输出网格。
        let gray = [(UInt8, UInt8, UInt8)](repeating: (128, 64, 32), count: 8 * 4)
        let source = try makeCGImage(width: 8, height: 4, pixels: gray)
        let expected: [ColorMetric: [String]] = [
            .rgb: [
                "RBRBRBRB",
                "GRGRGRGR",
                "RBRURBRG",
                "BWBYBYUR",
            ],
            .oklab: [
                "RRRRRRRR",
                "GUGUGUGR",
                "RRRRRRRR",
                "RBGUGUGR",
            ],
            .lab76: [
                "BRBWBRBR",
                "BYRBRBWB",
                "BBWBYBRB",
                "RBRBRBYR",
            ],
        ]
        for (metric, grid) in expected {
            let output = try ImageProcessor.computeQuantized(
                source, algorithm: .floydSteinberg, options: QuantizationOptions(metric: metric)
            )
            XCTAssertEqual(try letters(output), grid, "\(metric) 度量下的网格应与附录 A.5 一致")
        }
    }

    func testLinearLightMidGray() throws {
        // design.md 附录 A.5：8×8 纯灰 (128,128,128) 的线性光 Floyd–Steinberg，12 白 52 黑。
        let gray = [(UInt8, UInt8, UInt8)](repeating: (128, 128, 128), count: 8 * 8)
        let source = try makeCGImage(width: 8, height: 8, pixels: gray)
        let output = try ImageProcessor.computeQuantized(
            source, algorithm: .floydSteinberg, options: QuantizationOptions(linearLight: true)
        )
        let rows = try letters(output)
        let expected = [
            "BBBBBBBB",
            "BBWBWBWB",
            "BBBBBBBB",
            "BWBWBBWB",
            "BBBBBWBB",
            "WBBWBBBB",
            "BBBBBWBB",
            "BWBWBBBB",
        ]
        XCTAssertEqual(rows, expected, "线性光网格应与附录 A.5 一致")
        let flat = rows.joined()
        XCTAssertEqual(flat.filter { $0 == "W" }.count, 12, "白点应有 12 个")
        XCTAssertEqual(flat.filter { $0 == "B" }.count, 52, "黑点应有 52 个")
    }

    func testToneMappingThroughImage() throws {
        // design.md 附录 A.3 的 12 个输入颜色排成 12×1 的图，整图过 applyToneMapping 后逐像素等于表中输出。
        let cases: [(input: (UInt8, UInt8, UInt8), output: (UInt8, UInt8, UInt8))] = [
            ((0, 0, 0), (0, 0, 0)),
            ((255, 255, 255), (255, 255, 255)),
            ((119, 119, 119), (119, 119, 119)),
            ((118, 118, 118), (118, 118, 118)),
            ((128, 128, 128), (130, 130, 130)),
            ((64, 64, 64), (54, 54, 54)),
            ((192, 192, 192), (206, 206, 206)),
            ((20, 20, 20), (12, 12, 12)),
            ((240, 240, 240), (248, 248, 248)),
            ((255, 0, 0), (255, 0, 0)),
            ((200, 120, 60), (219, 118, 35)),
            ((119, 60, 30), (117, 44, 3)),
        ]
        let source = try makeCGImage(width: 12, height: 1, pixels: cases.map { $0.input })
        let mapped = try ImageProcessor.applyToneMapping(source, ToneMapping())
        let bytes = try pixelBytes(mapped)
        for (i, (input, expected)) in cases.enumerated() {
            XCTAssertEqual(bytes[i * 4], expected.0, "R of \(input)")
            XCTAssertEqual(bytes[i * 4 + 1], expected.1, "G of \(input)")
            XCTAssertEqual(bytes[i * 4 + 2], expected.2, "B of \(input)")
            XCTAssertEqual(bytes[i * 4 + 3], 255, "alpha of \(input)")
        }
    }

    func testPreserveExactColors() throws {
        // design.md 附录 A.5：8×3 灰底 (128,128,128)，(x=3, y=1) 一个纯白像素；Floyd–Steinberg。
        var pixels = [(UInt8, UInt8, UInt8)](repeating: (128, 128, 128), count: 8 * 3)
        pixels[1 * 8 + 3] = (255, 255, 255)
        let source = try makeCGImage(width: 8, height: 3, pixels: pixels)

        let off = try ImageProcessor.computeQuantized(source, algorithm: .floydSteinberg)
        XCTAssertEqual(try letters(off), [
            "WBWBWBWB",
            "WBWWBWBW",
            "BWBWBWBW",
        ], "关闭精确色保护的网格应与附录 A.5「关闭」一致")

        let on = try ImageProcessor.computeQuantized(
            source, algorithm: .floydSteinberg, options: QuantizationOptions(preserveExactColors: true)
        )
        let rows = try letters(on)
        XCTAssertEqual(rows, [
            "WBWBWBWB",
            "BWBWBWBW",
            "WBWBWBWB",
        ], "开启精确色保护的网格应与附录 A.5「开启」一致")
        XCTAssertEqual(Array(rows[1])[3], "W", "受保护的纯白像素必须保持纯白")
    }

    func testOutputIsDeterministic() throws {
        let source = try makeCGImage(fill: (0.3, 0.6, 0.45))
        for algorithm in QuantizationAlgorithm.allCases {
            let first = try pixelBytes(try ImageProcessor.computeQuantized(source, algorithm: algorithm))
            let second = try pixelBytes(try ImageProcessor.computeQuantized(source, algorithm: algorithm))
            XCTAssertEqual(first, second, "\(algorithm) 输出应确定")
        }
    }

    func testAtkinsonDiscardsQuarterOfError() {
        // Atkinson 六个邻居各 1/8，总计只传播 6/8 = 3/4 误差（区别于 Floyd–Steinberg 全额传播）。
        let weight: Float = 1.0 / 8.0
        XCTAssertEqual(weight * 6, 0.75, accuracy: 0.0001)
    }

    // MARK: - 色彩数学

    func testLinearizeValues() {
        XCTAssertEqual(ColorMath.linearize(0), 0, accuracy: 1e-8)
        XCTAssertEqual(ColorMath.linearize(0.04045), 0.00313080, accuracy: 1e-8)
        XCTAssertEqual(ColorMath.linearize(0.5), 0.21404114, accuracy: 1e-8)
        XCTAssertEqual(ColorMath.linearize(1), 1, accuracy: 1e-8)
    }

    func testColorMathVectors() throws {
        // design.md 附录 A.2 验证值表：CIELAB、Oklab，容差 1e-4。
        let vectors: [(
            rgb: (r: UInt8, g: UInt8, b: UInt8),
            lab: (Double, Double, Double), oklab: (Double, Double, Double)
        )] = [
            ((255, 255, 255), (100, 0, 0), (1, 0, 0)),
            ((0, 0, 0), (0, 0, 0), (0, 0, 0)),
            ((255, 0, 0), (53.2408, 80.0925, 67.2032), (0.627955, 0.224863, 0.125846)),
            ((0, 255, 0), (87.7347, -86.1827, 83.1793), (0.866440, -0.233888, 0.179498)),
            ((0, 0, 255), (32.2970, 79.1875, -107.8602), (0.452014, -0.032457, -0.311528)),
            ((255, 255, 0), (97.1393, -21.5537, 94.4780), (0.967983, -0.071369, 0.198570)),
            ((128, 128, 128), (53.5850, 0, 0), (0.599871, 0, 0)),
        ]
        for (input, expectedLab, expectedOklab) in vectors {
            let xyz = ColorMath.linearSRGBToXYZ(
                r: ColorMath.linearize(Double(input.r) / 255),
                g: ColorMath.linearize(Double(input.g) / 255),
                b: ColorMath.linearize(Double(input.b) / 255)
            )
            let lab = ColorMath.xyzToLab(x: xyz.x, y: xyz.y, z: xyz.z)
            XCTAssertEqual(lab.l, expectedLab.0, accuracy: 1e-4, "L* of \(input)")
            XCTAssertEqual(lab.a, expectedLab.1, accuracy: 1e-4, "a* of \(input)")
            XCTAssertEqual(lab.b, expectedLab.2, accuracy: 1e-4, "b* of \(input)")

            let oklab = ColorMath.linearSRGBToOklab(
                r: ColorMath.linearize(Double(input.r) / 255),
                g: ColorMath.linearize(Double(input.g) / 255),
                b: ColorMath.linearize(Double(input.b) / 255)
            )
            XCTAssertEqual(oklab.l, expectedOklab.0, accuracy: 1e-4, "Oklab L of \(input)")
            XCTAssertEqual(oklab.a, expectedOklab.1, accuracy: 1e-4, "Oklab a of \(input)")
            XCTAssertEqual(oklab.b, expectedOklab.2, accuracy: 1e-4, "Oklab b of \(input)")
        }
    }

    // MARK: - 显示色矫正（预览专用，payload 不受影响）

    func testDisplayColorTableContract() {
        XCTAssertEqual(Palette.displayColors.count, 6, "显示色表应与六色调色板等长")
        XCTAssertEqual(Palette.displayColors[0].r, Palette.sixColors[0].r, "黑 red 应恒等")
        XCTAssertEqual(Palette.displayColors[0].g, Palette.sixColors[0].g, "黑 green 应恒等")
        XCTAssertEqual(Palette.displayColors[0].b, Palette.sixColors[0].b, "黑 blue 应恒等")
        XCTAssertEqual(Palette.displayColors[1].r, Palette.sixColors[1].r, "白 red 应恒等")
        XCTAssertEqual(Palette.displayColors[1].g, Palette.sixColors[1].g, "白 green 应恒等")
        XCTAssertEqual(Palette.displayColors[1].b, Palette.sixColors[1].b, "白 blue 应恒等")
    }

    func testDisplayColorCorrectionMapsPaletteColors() throws {
        // 六个纯调色板色各自矫正为 displayColors 对应项（design 附录 A 实拍标定值）。
        let expected: [(UInt8, UInt8, UInt8)] = [
            (0, 0, 0), (255, 255, 255), (255, 255, 97), (192, 51, 35), (46, 87, 196), (122, 175, 128),
        ]
        for (index, source) in Palette.sixColors.enumerated() {
            let image = try makeCGImage(width: 1, height: 1, pixels: [(source.r, source.g, source.b)])
            let corrected = try pixelBytes(ImageProcessor.applyDisplayColorCorrection(image))
            XCTAssertEqual(corrected[0], expected[index].0, "palette[\(index)] red")
            XCTAssertEqual(corrected[1], expected[index].1, "palette[\(index)] green")
            XCTAssertEqual(corrected[2], expected[index].2, "palette[\(index)] blue")
            XCTAssertEqual(corrected[3], 255, "alpha 应原样保留")
        }
    }

    func testDisplayColorCorrectionPassesThroughNonPalettePixels() throws {
        // 非调色板像素（如成品照片色）逐字节不变：精确命中才矫正。
        let source = (128 as UInt8, 64 as UInt8, 32 as UInt8)
        let image = try makeCGImage(width: 1, height: 1, pixels: [source])
        let corrected = try pixelBytes(ImageProcessor.applyDisplayColorCorrection(image))
        XCTAssertEqual(corrected[0], source.0, "非调色板像素 red 应透传")
        XCTAssertEqual(corrected[1], source.1, "非调色板像素 green 应透传")
        XCTAssertEqual(corrected[2], source.2, "非调色板像素 blue 应透传")
    }

    func testCiede2000AgainstOfficialTestData() {
        // Sharma/Wu/Dalal 2005 官方 34 对测试数据（design 附录 A.1）。
        // 每行：L1 a1 b1 | L2 a2 b2 | ΔE00。这是锁定 ciede2000 公式正确性的关键回归——
        // 公式被"顺手简化"（色相归一、h̄′ 分支、25⁷ 等）时会失败。
        let official: [(Double, Double, Double, Double, Double, Double, Double)] = [
            (50.0000, 2.6772, -79.7751, 50.0000, 0.0000, -82.7485, 2.0425),
            (50.0000, 3.1571, -77.2803, 50.0000, 0.0000, -82.7485, 2.8615),
            (50.0000, 2.8361, -74.0200, 50.0000, 0.0000, -82.7485, 3.4412),
            (50.0000, -1.3802, -84.2814, 50.0000, 0.0000, -82.7485, 1.0000),
            (50.0000, -1.1848, -84.8006, 50.0000, 0.0000, -82.7485, 1.0000),
            (50.0000, -0.9009, -85.5211, 50.0000, 0.0000, -82.7485, 1.0000),
            (50.0000, 0.0000, 0.0000, 50.0000, -1.0000, 2.0000, 2.3669),
            (50.0000, -1.0000, 2.0000, 50.0000, 0.0000, 0.0000, 2.3669),
            (50.0000, 2.4900, -0.0010, 50.0000, -2.4900, 0.0009, 7.1792),
            (50.0000, 2.4900, -0.0010, 50.0000, -2.4900, 0.0010, 7.1792),
            (50.0000, 2.4900, -0.0010, 50.0000, -2.4900, 0.0011, 7.2195),
            (50.0000, 2.4900, -0.0010, 50.0000, -2.4900, 0.0012, 7.2195),
            (50.0000, -0.0010, 2.4900, 50.0000, 0.0009, -2.4900, 4.8045),
            (50.0000, -0.0010, 2.4900, 50.0000, 0.0010, -2.4900, 4.8045),
            (50.0000, -0.0010, 2.4900, 50.0000, 0.0011, -2.4900, 4.7461),
            (50.0000, 2.5000, 0.0000, 50.0000, 0.0000, -2.5000, 4.3065),
            (50.0000, 2.5000, 0.0000, 73.0000, 25.0000, -18.0000, 27.1492),
            (50.0000, 2.5000, 0.0000, 61.0000, -5.0000, 29.0000, 22.8977),
            (50.0000, 2.5000, 0.0000, 56.0000, -27.0000, -3.0000, 31.9030),
            (50.0000, 2.5000, 0.0000, 58.0000, 24.0000, 15.0000, 19.4535),
            (50.0000, 2.5000, 0.0000, 50.0000, 3.1736, 0.5854, 1.0000),
            (50.0000, 2.5000, 0.0000, 50.0000, 3.2972, 0.0000, 1.0000),
            (50.0000, 2.5000, 0.0000, 50.0000, 1.8634, 0.5757, 1.0000),
            (50.0000, 2.5000, 0.0000, 50.0000, 3.2592, 0.3350, 1.0000),
            (60.2574, -34.0099, 36.2677, 60.4626, -34.1751, 39.4387, 1.2644),
            (63.0109, -31.0961, -5.8663, 62.8187, -29.7946, -4.0864, 1.2630),
            (61.2901, 3.7196, -5.3901, 61.4292, 2.2480, -4.9620, 1.8731),
            (35.0831, -44.1164, 3.7933, 35.0232, -40.0716, 1.5901, 1.8645),
            (22.7233, 20.0904, -46.6940, 23.0331, 14.9730, -42.5619, 2.0373),
            (36.4612, 47.8580, 18.3852, 36.2715, 50.5065, 21.2231, 1.4146),
            (90.8027, -2.0831, 1.4410, 91.1528, -1.6435, 0.0447, 1.4441),
            (90.9257, -0.5406, -0.9208, 88.6381, -0.8985, -0.7239, 1.5381),
            (6.7747, -0.2908, -2.4247, 5.8714, -0.0985, -2.2286, 0.6377),
            (2.0776, 0.0795, -1.1350, 0.9033, -0.0636, -0.5514, 0.9082),
        ]
        for (i, row) in official.enumerated() {
            let got = ColorMath.ciede2000((row.0, row.1, row.2), (row.3, row.4, row.5))
            XCTAssertEqual(got, row.6, accuracy: 1e-4, "official pair \(i + 1)")
        }
    }

    func testLabRoundTripReturnsSameBytes() throws {
        // sRGB → 线性 sRGB → XYZ → CIELAB → XYZ → 线性 sRGB → sRGB 往返必须回到相同字节。
        let inputs: [(UInt8, UInt8, UInt8)] = palette + [(128, 128, 128), (200, 120, 60)]
        func toByte(_ c: Double) -> UInt8 {
            UInt8(max(0, min(255, Int((ColorMath.delinearize(min(max(c, 0.0), 1.0)) * 255.0).rounded()))))
        }
        for input in inputs {
            let linear = (
                ColorMath.linearize(Double(input.0) / 255),
                ColorMath.linearize(Double(input.1) / 255),
                ColorMath.linearize(Double(input.2) / 255)
            )
            let xyz = ColorMath.linearSRGBToXYZ(r: linear.0, g: linear.1, b: linear.2)
            let lab = ColorMath.xyzToLab(x: xyz.x, y: xyz.y, z: xyz.z)
            let backXYZ = ColorMath.labToXYZ(l: lab.l, a: lab.a, b: lab.b)
            let backLinear = ColorMath.xyzToLinearSRGB(x: backXYZ.x, y: backXYZ.y, z: backXYZ.z)
            let bytes = (toByte(backLinear.r), toByte(backLinear.g), toByte(backLinear.b))
            XCTAssertEqual(bytes.0, input.0, "红色通道往返 \(input)")
            XCTAssertEqual(bytes.1, input.1, "绿色通道往返 \(input)")
            XCTAssertEqual(bytes.2, input.2, "蓝色通道往返 \(input)")
        }
    }

    func testToneMappingVectors() {
        // design.md 附录 A.3：g = 1.25、彩度 ×1.30 的 12 组输入输出，逐项相等。
        let cases: [(input: (UInt8, UInt8, UInt8), output: (UInt8, UInt8, UInt8))] = [
            ((0, 0, 0), (0, 0, 0)),
            ((255, 255, 255), (255, 255, 255)),
            ((119, 119, 119), (119, 119, 119)),
            ((118, 118, 118), (118, 118, 118)),
            ((128, 128, 128), (130, 130, 130)),
            ((64, 64, 64), (54, 54, 54)),
            ((192, 192, 192), (206, 206, 206)),
            ((20, 20, 20), (12, 12, 12)),
            ((240, 240, 240), (248, 248, 248)),
            ((255, 0, 0), (255, 0, 0)),
            ((200, 120, 60), (219, 118, 35)),
            ((119, 60, 30), (117, 44, 3)),
        ]
        for (input, expected) in cases {
            let mapped = ColorMath.toneMap(r: input.0, g: input.1, b: input.2, gamma: 1.25, chromaMultiplier: 1.30)
            XCTAssertEqual(mapped.0, expected.0, "R of \(input)")
            XCTAssertEqual(mapped.1, expected.1, "G of \(input)")
            XCTAssertEqual(mapped.2, expected.2, "B of \(input)")
        }
    }

    // MARK: - 误差扩散核

    func testErrorDiffusionKernelWeights() {
        // design.md 附录 A.1：各核的权重之和与分母（Atkinson 有意丢弃 1/4 误差，其余守恒）。
        let expected: [(algorithm: QuantizationAlgorithm, sum: Int, divisor: Int)] = [
            (.floydSteinberg, 16, 16),
            (.atkinson, 6, 8),
            (.stucki, 42, 42),
            (.sierraTwoRow, 16, 16),
            (.sierraLite, 4, 4),
        ]
        for (algorithm, expectedSum, expectedDivisor) in expected {
            let kernel = try? XCTUnwrap(algorithm.fixedKernel, "\(algorithm) 应有固定核")
            guard let kernel = kernel else { continue }
            XCTAssertEqual(kernel.taps.reduce(0) { $0 + $1.numerator }, expectedSum, "\(algorithm) 权重之和")
            XCTAssertEqual(kernel.divisor, expectedDivisor, "\(algorithm) 分母")
        }
        XCTAssertNil(QuantizationAlgorithm.none.fixedKernel)
        XCTAssertNil(QuantizationAlgorithm.yliluoma.fixedKernel)
    }

    // MARK: - Yliluoma 有序抖动

    func testYliluomaThresholdMatrixIsPermutation() {
        let flat = YliluomaDither.bayer8.flatMap { $0 }
        XCTAssertEqual(flat.count, 64)
        XCTAssertEqual(Set(flat), Set(0...63), "Bayer 8×8 的 64 个值应是 0...63 各一次")
        XCTAssertEqual(flat.count, Set(flat).count)
        XCTAssertEqual(YliluomaDither.threshold(x: 0, y: 0), 0, accuracy: 1e-12)
        XCTAssertEqual(YliluomaDither.threshold(x: 1, y: 0), 0.5, accuracy: 1e-12)
    }

    func testYliluomaPlans() {
        // design.md 附录 A.6 选色计划表：颜色对下标与比例，容差 1e-6。
        // 颜色对按调色板顺序：0 黑、1 白、2 黄、3 红、4 蓝、5 绿。
        let cases: [(input: (Double, Double, Double), i1: Int, i2: Int, ratio: Double)] = [
            ((128, 128, 128), 0, 1, 0.501961),
            ((200, 200, 200), 0, 1, 0.784314),
            ((64, 64, 64), 0, 1, 0.250980),
            ((255, 0, 0), 3, 3, 0),
            ((0, 0, 0), 0, 0, 0),
            ((255, 255, 255), 1, 1, 0),
            ((128, 64, 32), 3, 5, 0.334356),
            ((90, 60, 30), 0, 2, 0.274997),
            ((224, 172, 105), 2, 4, 0.274353),
        ]
        for (input, expectedI1, expectedI2, expectedRatio) in cases {
            let plan = YliluomaDither.makePlan(r: input.0, g: input.1, b: input.2)
            XCTAssertEqual(plan.colorIndex1, expectedI1, "第一种颜色 of \(input)")
            XCTAssertEqual(plan.colorIndex2, expectedI2, "第二种颜色 of \(input)")
            XCTAssertEqual(plan.ratio, expectedRatio, accuracy: 1e-6, "比例 of \(input)")
        }
    }

    func testYliluomaQuantizeMidGray() throws {
        // 8×8 纯灰 (128,128,128)：计划（黑, 白）t ≈ 0.501961，输出 33 白 31 黑，网格见附录 A.6。
        let width = 8
        let height = 8
        var rgba = [UInt8]()
        rgba.reserveCapacity(width * height * 4)
        for _ in 0..<(width * height) { rgba += [128, 128, 128, 255] }
        let indices = YliluomaDither.quantize(rgba: rgba, width: width, height: height)
        XCTAssertEqual(indices.filter { $0 == 1 }.count, 33, "白色（下标 1）应有 33 个")
        XCTAssertEqual(indices.filter { $0 == 0 }.count, 31, "黑色（下标 0）应有 31 个")
        let image = try makeCGImage(width: width, height: height, pixels: indices.map { index in
            (Palette.sixColors[index].r, Palette.sixColors[index].g, Palette.sixColors[index].b)
        })
        let expected = [
            "WWWBWBWB",
            "BWBWBWBW",
            "WBWBWBWB",
            "BWBWBWBW",
            "WBWBWBWB",
            "BWBWBWBW",
            "WBWBWBWB",
            "BWBWBWBW",
        ]
        XCTAssertEqual(try letters(image), expected, "Yliluoma 中灰网格应与附录 A.6 一致")
    }
}
