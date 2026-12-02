import Foundation

/// 量化抖动算法：决定六色映射时的量化路径。
/// 新增误差扩散核 = 新增 case + 在 `fixedKernel` 给出核表（统一扫描循环自动生效）；
/// 有序抖动等非核算法在 `ImageProcessor.computeQuantized` 增加分支；并在 `QuantizedVariant.registry` 追加变体。
enum QuantizationAlgorithm: String, CaseIterable {
    /// 最近邻量化，无抖动。
    case none
    /// Floyd–Steinberg 误差扩散（7/16、3/16、5/16、1/16，逐行扫描）。
    case floydSteinberg
    /// Atkinson 误差扩散（六个邻居各 1/8，只传播 3/4 误差，逐行扫描）。
    case atkinson
    /// Ostromoukhov 可变系数误差扩散（按亮度查表，蛇形扫描，蓝噪声频谱）。
    case ostromoukhov
    /// Jarvis–Judice–Ninke 误差扩散（12 邻域，分母 48）。
    case jarvisJudiceNinke
    /// Stucki 误差扩散（12 邻域，分母 42）。
    case stucki
    /// Burkes 误差扩散（7 邻域，分母 32）。
    case burkes
    /// Sierra 误差扩散（10 邻域，分母 32）。
    case sierra
    /// Sierra Two-Row 误差扩散（7 邻域，分母 16）。
    case sierraTwoRow
    /// Sierra Lite 误差扩散（3 邻域，分母 4）。
    case sierraLite
    /// Yliluoma 有序抖动（8×8 Bayer 阈值矩阵 + 调色板颜色对混色）。
    case yliluoma

    /// 固定核的误差扩散算法返回其核；none / ostromoukhov / yliluoma 返回 nil。
    var fixedKernel: ErrorDiffusionKernel? {
        switch self {
        case .floydSteinberg:
            return ErrorDiffusionKernel(taps: [(1, 0, 7), (-1, 1, 3), (0, 1, 5), (1, 1, 1)], divisor: 16)
        case .atkinson:
            return ErrorDiffusionKernel(taps: [(1, 0, 1), (2, 0, 1), (-1, 1, 1), (0, 1, 1), (1, 1, 1), (0, 2, 1)], divisor: 8)
        case .jarvisJudiceNinke:
            return ErrorDiffusionKernel(taps: [
                (1, 0, 7), (2, 0, 5),
                (-2, 1, 3), (-1, 1, 5), (0, 1, 7), (1, 1, 5), (2, 1, 3),
                (-2, 2, 1), (-1, 2, 3), (0, 2, 5), (1, 2, 3), (2, 2, 1),
            ], divisor: 48)
        case .stucki:
            return ErrorDiffusionKernel(taps: [
                (1, 0, 8), (2, 0, 4),
                (-2, 1, 2), (-1, 1, 4), (0, 1, 8), (1, 1, 4), (2, 1, 2),
                (-2, 2, 1), (-1, 2, 2), (0, 2, 4), (1, 2, 2), (2, 2, 1),
            ], divisor: 42)
        case .burkes:
            return ErrorDiffusionKernel(taps: [
                (1, 0, 8), (2, 0, 4),
                (-2, 1, 2), (-1, 1, 4), (0, 1, 8), (1, 1, 4), (2, 1, 2),
            ], divisor: 32)
        case .sierra:
            return ErrorDiffusionKernel(taps: [
                (1, 0, 5), (2, 0, 3),
                (-2, 1, 2), (-1, 1, 4), (0, 1, 5), (1, 1, 4), (2, 1, 2),
                (-1, 2, 2), (0, 2, 3), (1, 2, 2),
            ], divisor: 32)
        case .sierraTwoRow:
            return ErrorDiffusionKernel(taps: [
                (1, 0, 4), (2, 0, 3),
                (-2, 1, 1), (-1, 1, 2), (0, 1, 3), (1, 1, 2), (2, 1, 1),
            ], divisor: 16)
        case .sierraLite:
            return ErrorDiffusionKernel(taps: [(1, 0, 2), (-1, 1, 1), (0, 1, 1)], divisor: 4)
        case .none, .ostromoukhov, .yliluoma:
            return nil
        }
    }

    /// Ostromoukhov 系数表的索引：当前像素亮度（钳位到 0...255）的四舍五入值。
    static func ostromoukhovCoefficientIndex(r: Double, g: Double, b: Double) -> Int {
        let luma = 0.299 * r + 0.587 * g + 0.114 * b
        return Int((min(max(luma, 0), 255) / 255.0 * 255.0).rounded())
    }

    /// Ostromoukhov 可变系数表（SIGGRAPH 2001 论文系数，经 dithr 开源库数据核对）：
    /// (d1 右, d2 左下, d3 下, 归一化和 d1+d2+d3)，按当前像素亮度 0...255 索引。
    static let ostromoukhovCoefficients: [(d1: Int, d2: Int, d3: Int, sum: Int)] = [
        (13, 0, 5, 18), (13, 0, 5, 18), (21, 0, 10, 31), (7, 0, 4, 11),
        (8, 0, 5, 13), (47, 3, 28, 78), (23, 3, 13, 39), (15, 3, 8, 26),
        (22, 6, 11, 39), (43, 15, 20, 78), (7, 3, 3, 13), (501, 224, 211, 936),
        (249, 116, 103, 468), (165, 80, 67, 312), (123, 62, 49, 234), (489, 256, 191, 936),
        (81, 44, 31, 156), (483, 272, 181, 936), (60, 35, 22, 117), (53, 32, 19, 104),
        (237, 148, 83, 468), (471, 304, 161, 936), (3, 2, 1, 6), (481, 314, 185, 980),
        (354, 226, 155, 735), (1389, 866, 685, 2940), (227, 138, 125, 490), (267, 158, 163, 588),
        (327, 188, 220, 735), (61, 34, 45, 140), (627, 338, 505, 1470), (1227, 638, 1075, 2940),
        (20, 10, 19, 49), (1937, 1000, 1767, 4704), (977, 520, 855, 2352), (657, 360, 551, 1568),
        (71, 40, 57, 168), (2005, 1160, 1539, 4704), (337, 200, 247, 784), (2039, 1240, 1425, 4704),
        (257, 160, 171, 588), (691, 440, 437, 1568), (1045, 680, 627, 2352), (301, 200, 171, 672),
        (177, 120, 95, 392), (2141, 1480, 1083, 4704), (1079, 760, 513, 2352), (725, 520, 323, 1568),
        (137, 100, 57, 294), (2209, 1640, 855, 4704), (53, 40, 19, 112), (2243, 1720, 741, 4704),
        (565, 440, 171, 1176), (759, 600, 209, 1568), (1147, 920, 285, 2352), (2311, 1880, 513, 4704),
        (97, 80, 19, 196), (335, 280, 57, 672), (1181, 1000, 171, 2352), (793, 680, 95, 1568),
        (599, 520, 57, 1176), (2413, 2120, 171, 4704), (405, 360, 19, 784), (2447, 2200, 57, 4704),
        (11, 10, 0, 21), (158, 151, 3, 312), (178, 179, 7, 364), (1030, 1091, 63, 2184),
        (248, 277, 21, 546), (318, 375, 35, 728), (458, 571, 63, 1092), (878, 1159, 147, 2184),
        (5, 7, 1, 13), (172, 181, 37, 390), (97, 76, 22, 195), (72, 41, 17, 130),
        (119, 47, 29, 195), (4, 1, 1, 6), (4, 1, 1, 6), (4, 1, 1, 6),
        (4, 1, 1, 6), (4, 1, 1, 6), (4, 1, 1, 6), (4, 1, 1, 6),
        (4, 1, 1, 6), (4, 1, 1, 6), (65, 18, 17, 100), (95, 29, 26, 150),
        (185, 62, 53, 300), (30, 11, 9, 50), (35, 14, 11, 60), (85, 37, 28, 150),
        (55, 26, 19, 100), (80, 41, 29, 150), (155, 86, 59, 300), (5, 3, 2, 10),
        (5, 3, 2, 10), (5, 3, 2, 10), (5, 3, 2, 10), (5, 3, 2, 10),
        (5, 3, 2, 10), (5, 3, 2, 10), (5, 3, 2, 10), (5, 3, 2, 10),
        (5, 3, 2, 10), (5, 3, 2, 10), (5, 3, 2, 10), (5, 3, 2, 10),
        (305, 176, 119, 600), (155, 86, 59, 300), (105, 56, 39, 200), (80, 41, 29, 150),
        (65, 32, 23, 120), (55, 26, 19, 100), (335, 152, 113, 600), (85, 37, 28, 150),
        (115, 48, 37, 200), (35, 14, 11, 60), (355, 136, 109, 600), (30, 11, 9, 50),
        (365, 128, 107, 600), (185, 62, 53, 300), (25, 8, 7, 40), (95, 29, 26, 150),
        (385, 112, 103, 600), (65, 18, 17, 100), (395, 104, 101, 600), (4, 1, 1, 6),
        (4, 1, 1, 6), (395, 104, 101, 600), (65, 18, 17, 100), (385, 112, 103, 600),
        (95, 29, 26, 150), (25, 8, 7, 40), (185, 62, 53, 300), (365, 128, 107, 600),
        (30, 11, 9, 50), (355, 136, 109, 600), (35, 14, 11, 60), (115, 48, 37, 200),
        (85, 37, 28, 150), (335, 152, 113, 600), (55, 26, 19, 100), (65, 32, 23, 120),
        (80, 41, 29, 150), (105, 56, 39, 200), (155, 86, 59, 300), (305, 176, 119, 600),
        (5, 3, 2, 10), (5, 3, 2, 10), (5, 3, 2, 10), (5, 3, 2, 10),
        (5, 3, 2, 10), (5, 3, 2, 10), (5, 3, 2, 10), (5, 3, 2, 10),
        (5, 3, 2, 10), (5, 3, 2, 10), (5, 3, 2, 10), (5, 3, 2, 10),
        (5, 3, 2, 10), (155, 86, 59, 300), (80, 41, 29, 150), (55, 26, 19, 100),
        (85, 37, 28, 150), (35, 14, 11, 60), (30, 11, 9, 50), (185, 62, 53, 300),
        (95, 29, 26, 150), (65, 18, 17, 100), (4, 1, 1, 6), (4, 1, 1, 6),
        (4, 1, 1, 6), (4, 1, 1, 6), (4, 1, 1, 6), (4, 1, 1, 6),
        (4, 1, 1, 6), (4, 1, 1, 6), (4, 1, 1, 6), (119, 47, 29, 195),
        (72, 41, 17, 130), (97, 76, 22, 195), (172, 181, 37, 390), (5, 7, 1, 13),
        (878, 1159, 147, 2184), (458, 571, 63, 1092), (318, 375, 35, 728), (248, 277, 21, 546),
        (1030, 1091, 63, 2184), (178, 179, 7, 364), (158, 151, 3, 312), (11, 10, 0, 21),
        (2447, 2200, 57, 4704), (405, 360, 19, 784), (2413, 2120, 171, 4704), (599, 520, 57, 1176),
        (793, 680, 95, 1568), (1181, 1000, 171, 2352), (335, 280, 57, 672), (97, 80, 19, 196),
        (2311, 1880, 513, 4704), (1147, 920, 285, 2352), (759, 600, 209, 1568), (565, 440, 171, 1176),
        (2243, 1720, 741, 4704), (53, 40, 19, 112), (2209, 1640, 855, 4704), (137, 100, 57, 294),
        (725, 520, 323, 1568), (1079, 760, 513, 2352), (2141, 1480, 1083, 4704), (177, 120, 95, 392),
        (301, 200, 171, 672), (1045, 680, 627, 2352), (691, 440, 437, 1568), (257, 160, 171, 588),
        (2039, 1240, 1425, 4704), (337, 200, 247, 784), (2005, 1160, 1539, 4704), (71, 40, 57, 168),
        (657, 360, 551, 1568), (977, 520, 855, 2352), (1937, 1000, 1767, 4704), (20, 10, 19, 49),
        (1227, 638, 1075, 2940), (627, 338, 505, 1470), (61, 34, 45, 140), (327, 188, 220, 735),
        (267, 158, 163, 588), (227, 138, 125, 490), (1389, 866, 685, 2940), (354, 226, 155, 735),
        (481, 314, 185, 980), (3, 2, 1, 6), (471, 304, 161, 936), (237, 148, 83, 468),
        (53, 32, 19, 104), (60, 35, 22, 117), (483, 272, 181, 936), (81, 44, 31, 156),
        (489, 256, 191, 936), (123, 62, 49, 234), (165, 80, 67, 312), (249, 116, 103, 468),
        (501, 224, 211, 936), (7, 3, 3, 13), (43, 15, 20, 78), (22, 6, 11, 39),
        (15, 3, 8, 26), (23, 3, 13, 39), (47, 3, 28, 78), (8, 0, 5, 13),
        (7, 0, 4, 11), (21, 0, 10, 31), (13, 0, 5, 18), (13, 0, 5, 18),
    ]
}

// MARK: - 误差扩散核（放在 QuantizationAlgorithm.swift）

/// 误差扩散核：一组 (列偏移, 行偏移, 权重分子) 与公共分母。
/// dx 为沿扫描前进方向的列偏移（蛇形的反向行会整体取反），dy 为向下的行偏移。
struct ErrorDiffusionKernel {
    let taps: [(dx: Int, dy: Int, numerator: Int)]
    let divisor: Int
}

/// 六色调色板，顺序即最近色平局时的优先级：黑、白、黄、红、蓝、绿。
enum Palette {
    static let sixColors: [(r: UInt8, g: UInt8, b: UInt8)] = [
        (0, 0, 0), (255, 255, 255), (255, 255, 0), (255, 0, 0), (0, 0, 255), (0, 255, 0),
    ]
}

/// 最近色的色彩度量。
enum ColorMetric: String, CaseIterable, Hashable, Sendable {
    /// 工作空间里的欧氏距离（既有行为）。
    case rgb
    /// Oklab 里的欧氏距离。
    case oklab
    /// CIELAB（D65）里的欧氏距离，即 ΔE76。
    case lab76
}

/// 色调映射前置：对明度施加 S 曲线并放大彩度。
struct ToneMapping: Hashable, Sendable {
    /// S 曲线指数；1 为恒等。
    var gamma: Double = 1.25
    /// a*、b* 的乘数；1 为恒等。
    var chromaMultiplier: Double = 1.30
}

/// 量化选项：变体的纯数据属性。默认值即既有行为（蛇形扫描除外，默认开启）。
struct QuantizationOptions: Hashable, Sendable {
    var serpentine: Bool = true
    var metric: ColorMetric = .rgb
    var linearLight: Bool = false
    var toneMapping: ToneMapping? = nil
    var preserveExactColors: Bool = false

    static let standard = QuantizationOptions()
}

/// 纯函数色彩换算。所有输入输出都是 Double，编码空间为 [0, 1]，线性空间为 [0, 1]。
enum ColorMath {
    static func linearize(_ c: Double) -> Double {
        let a = abs(c)
        return copysign(a <= 0.04045 ? a / 12.92 : pow((a + 0.055) / 1.055, 2.4), c)
    }

    static func delinearize(_ c: Double) -> Double {
        let a = abs(c)
        return copysign(a <= 0.0031308 ? 12.92 * a : 1.055 * pow(a, 1.0 / 2.4) - 0.055, c)
    }

    static func linearSRGBToXYZ(r: Double, g: Double, b: Double) -> (x: Double, y: Double, z: Double) {
        (0.4124564 * r + 0.3575761 * g + 0.1804375 * b,
         0.2126729 * r + 0.7151522 * g + 0.0721750 * b,
         0.0193339 * r + 0.1191920 * g + 0.9503041 * b)
    }

    static func xyzToLinearSRGB(x: Double, y: Double, z: Double) -> (r: Double, g: Double, b: Double) {
        ( 3.2404548 * x - 1.5371389 * y - 0.4985315 * z,
         -0.9692664 * x + 1.8760109 * y + 0.0415561 * z,
          0.0556434 * x - 0.2040259 * y + 1.0572252 * z)
    }

    private static let delta = 6.0 / 29.0

    private static func labF(_ t: Double) -> Double {
        t > delta * delta * delta ? pow(t, 1.0 / 3.0) : t / (3 * delta * delta) + 4.0 / 29.0
    }

    static func xyzToLab(x: Double, y: Double, z: Double) -> (l: Double, a: Double, b: Double) {
        let fx = labF(x / 0.95047)
        let fy = labF(y)
        let fz = labF(z / 1.08883)
        return (116 * fy - 16, 500 * (fx - fy), 200 * (fy - fz))
    }

    private static func labFInverse(_ t: Double) -> Double {
        t > delta ? t * t * t : 3 * delta * delta * (t - 4.0 / 29.0)
    }

    static func labToXYZ(l: Double, a: Double, b: Double) -> (x: Double, y: Double, z: Double) {
        let fy = (l + 16) / 116
        let fx = fy + a / 500
        let fz = fy - b / 200
        return (labFInverse(fx) * 0.95047, labFInverse(fy), labFInverse(fz) * 1.08883)
    }

    static func linearSRGBToOklab(r: Double, g: Double, b: Double) -> (l: Double, a: Double, b: Double) {
        let l = 0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b
        let m = 0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b
        let s = 0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b
        let l_ = pow(l, 1.0 / 3.0)
        let m_ = pow(m, 1.0 / 3.0)
        let s_ = pow(s, 1.0 / 3.0)
        return (0.2104542553 * l_ + 0.7936177850 * m_ - 0.0040720468 * s_,
                1.9779984951 * l_ - 2.4285922050 * m_ + 0.4505937099 * s_,
                0.0259040371 * l_ + 0.7827717662 * m_ - 0.8086757660 * s_)
    }

    /// 把一个工作值映射到度量空间。rgb 不做换算、不钳位；oklab / lab76 先钳位到 0...255 再换算。
    static func metricPoint(r: Double, g: Double, b: Double, metric: ColorMetric) -> (Double, Double, Double) {
        switch metric {
        case .rgb:
            return (r, g, b)
        case .oklab:
            let lr = linearize(min(max(r, 0), 255) / 255.0)
            let lg = linearize(min(max(g, 0), 255) / 255.0)
            let lb = linearize(min(max(b, 0), 255) / 255.0)
            let o = linearSRGBToOklab(r: lr, g: lg, b: lb)
            return (o.l, o.a, o.b)
        case .lab76:
            let lr = linearize(min(max(r, 0), 255) / 255.0)
            let lg = linearize(min(max(g, 0), 255) / 255.0)
            let lb = linearize(min(max(b, 0), 255) / 255.0)
            let xyz = linearSRGBToXYZ(r: lr, g: lg, b: lb)
            let lab = xyzToLab(x: xyz.x, y: xyz.y, z: xyz.z)
            return (lab.l, lab.a, lab.b)
        }
    }

    /// 色调映射后的字节值。
    static func toneMap(r: UInt8, g: UInt8, b: UInt8, gamma: Double, chromaMultiplier: Double) -> (UInt8, UInt8, UInt8) {
        let linear = (linearize(Double(r) / 255.0), linearize(Double(g) / 255.0), linearize(Double(b) / 255.0))
        let xyz = linearSRGBToXYZ(r: linear.0, g: linear.1, b: linear.2)
        let lab = xyzToLab(x: xyz.x, y: xyz.y, z: xyz.z)

        let t = min(max(lab.l / 100.0, 0.0), 1.0)
        let s: Double
        if t <= 0 {
            s = 0
        } else if t >= 1 {
            s = 1
        } else {
            let p = pow(t, gamma)
            s = p / (p + pow(1 - t, gamma))
        }
        let mapped = labToXYZ(l: 100 * s, a: lab.a * chromaMultiplier, b: lab.b * chromaMultiplier)
        let rgb = xyzToLinearSRGB(x: mapped.x, y: mapped.y, z: mapped.z)
        func toByte(_ c: Double) -> UInt8 {
            UInt8(max(0, min(255, Int((delinearize(min(max(c, 0.0), 1.0)) * 255.0).rounded()))))
        }
        return (toByte(rgb.r), toByte(rgb.g), toByte(rgb.b))
    }
}

/// Yliluoma 有序抖动（算法 1 的解析求比例版本，含颜色对差异惩罚项）。
enum YliluomaDither {
    /// 8×8 Bayer 阈值矩阵，按 [y % 8][x % 8] 取用，取值 0...63。
    static let bayer8: [[Int]] = [
        [ 0, 32,  8, 40,  2, 34, 10, 42],
        [48, 16, 56, 24, 50, 18, 58, 26],
        [12, 44,  4, 36, 14, 46,  6, 38],
        [60, 28, 52, 20, 62, 30, 54, 22],
        [ 3, 35, 11, 43,  1, 33,  9, 41],
        [51, 19, 59, 27, 49, 17, 57, 25],
        [15, 47,  7, 39, 13, 45,  5, 37],
        [63, 31, 55, 23, 61, 29, 53, 21],
    ]
    /// CCIR 601 亮度权重。
    private static let lumaWeights = [0.299, 0.587, 0.114]
    /// 调色板，已换算到 [0, 1]。
    private static let palette: [[Double]] = Palette.sixColors.map { [Double($0.r) / 255, Double($0.g) / 255, Double($0.b) / 255] }

    struct Plan: Equatable {
        let colorIndex1: Int
        let colorIndex2: Int
        let ratio: Double
    }

    static func threshold(x: Int, y: Int) -> Double {
        Double(bayer8[y % 8][x % 8]) / 64.0
    }

    /// 对一个编码 sRGB 颜色（0...255）求选色计划。
    static func makePlan(r: Double, g: Double, b: Double) -> Plan {
        let input = [r / 255.0, g / 255.0, b / 255.0]
        var best = Double.greatestFiniteMagnitude
        var plan = Plan(colorIndex1: 0, colorIndex2: 0, ratio: 0)
        for i1 in palette.indices {
            for i2 in i1..<palette.count {
                let c1 = palette[i1]
                let c2 = palette[i2]
                var numerator = 0.0
                var denominator = 0.0
                for c in 0..<3 where c2[c] != c1[c] {
                    numerator += lumaWeights[c] * (input[c] - c1[c]) / (c2[c] - c1[c])
                    denominator += lumaWeights[c]
                }
                let t = denominator == 0 ? 0.0 : min(max(numerator / denominator, 0.0), 1.0)
                var distanceToInput = 0.0
                var distanceBetweenPair = 0.0
                for c in 0..<3 {
                    let mixed = c1[c] + t * (c2[c] - c1[c])
                    distanceToInput += (input[c] - mixed) * (input[c] - mixed)
                    distanceBetweenPair += (c1[c] - c2[c]) * (c1[c] - c2[c])
                }
                let penalty = distanceToInput.squareRoot()
                    + 0.1 * distanceBetweenPair.squareRoot() * (abs(t - 0.5) + 0.5)
                if penalty < best {
                    best = penalty
                    plan = Plan(colorIndex1: i1, colorIndex2: i2, ratio: t)
                }
            }
        }
        return plan
    }

    /// 整图量化，返回每个像素的调色板下标。rgba 每像素 4 字节。
    static func quantize(rgba: [UInt8], width: Int, height: Int) -> [Int] {
        var cache: [UInt32: Plan] = [:]
        var output = [Int](repeating: 1, count: width * height)
        for y in 0..<height {
            for x in 0..<width {
                let i = y * width + x
                let r = rgba[i * 4], g = rgba[i * 4 + 1], b = rgba[i * 4 + 2]
                let key = UInt32(r) << 16 | UInt32(g) << 8 | UInt32(b)
                let plan: Plan
                if let cached = cache[key] {
                    plan = cached
                } else {
                    plan = makePlan(r: Double(r), g: Double(g), b: Double(b))
                    cache[key] = plan
                }
                output[i] = threshold(x: x, y: y) < plan.ratio ? plan.colorIndex2 : plan.colorIndex1
            }
        }
        return output
    }
}
