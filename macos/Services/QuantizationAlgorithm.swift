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
    /// Stucki 误差扩散（12 邻域，分母 42）。
    case stucki
    /// Sierra Two-Row 误差扩散（7 邻域，分母 16）。
    case sierraTwoRow
    /// Sierra Lite 误差扩散（3 邻域，分母 4）。
    case sierraLite
    /// Yliluoma 有序抖动（8×8 Bayer 阈值矩阵 + 调色板颜色对混色）。
    case yliluoma

    /// 固定核的误差扩散算法返回其核；none / yliluoma 返回 nil。
    var fixedKernel: ErrorDiffusionKernel? {
        switch self {
        case .floydSteinberg:
            return ErrorDiffusionKernel(taps: [(1, 0, 7), (-1, 1, 3), (0, 1, 5), (1, 1, 1)], divisor: 16)
        case .atkinson:
            return ErrorDiffusionKernel(taps: [(1, 0, 1), (2, 0, 1), (-1, 1, 1), (0, 1, 1), (1, 1, 1), (0, 2, 1)], divisor: 8)
        case .stucki:
            return ErrorDiffusionKernel(taps: [
                (1, 0, 8), (2, 0, 4),
                (-2, 1, 2), (-1, 1, 4), (0, 1, 8), (1, 1, 4), (2, 1, 2),
                (-2, 2, 1), (-1, 2, 2), (0, 2, 4), (1, 2, 2), (2, 2, 1),
            ], divisor: 42)
        case .sierraTwoRow:
            return ErrorDiffusionKernel(taps: [
                (1, 0, 4), (2, 0, 3),
                (-2, 1, 1), (-1, 1, 2), (0, 1, 3), (1, 1, 2), (2, 1, 1),
            ], divisor: 16)
        case .sierraLite:
            return ErrorDiffusionKernel(taps: [(1, 0, 2), (-1, 1, 1), (0, 1, 1)], divisor: 4)
        case .none, .yliluoma:
            return nil
        }
    }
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

    /// 预览显示色表：与 sixColors 同序。黑/白恒等；黄/绿/红/蓝为硬件显示近似色
    /// （实拍标定值，来源与方法见变更 correct-preview-colors 设计附录 A：IMG_3014.HEIC；
    /// 绿色经 IMG_3016.heic 重标定）。
    static let displayColors: [(r: UInt8, g: UInt8, b: UInt8)] = [
        (0, 0, 0),          // 黑：恒等
        (255, 255, 255),    // 白：恒等
        (255, 255, 97),     // 黄
        (192, 51, 35),      // 红
        (46, 87, 196),      // 蓝
        (122, 175, 128),    // 绿（IMG_3016 重标定）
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
    /// CIELAB + CIEDE2000 色差距离。
    case lch2000
    /// Oklab + CIEDE2000 色差距离（非标准扩展，仅作对照）。
    case oklch2000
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
        case .oklab, .oklch2000:
            let lr = linearize(min(max(r, 0), 255) / 255.0)
            let lg = linearize(min(max(g, 0), 255) / 255.0)
            let lb = linearize(min(max(b, 0), 255) / 255.0)
            let o = linearSRGBToOklab(r: lr, g: lg, b: lb)
            return (o.l, o.a, o.b)
        case .lab76, .lch2000:
            let lr = linearize(min(max(r, 0), 255) / 255.0)
            let lg = linearize(min(max(g, 0), 255) / 255.0)
            let lb = linearize(min(max(b, 0), 255) / 255.0)
            let xyz = linearSRGBToXYZ(r: lr, g: lg, b: lb)
            let lab = xyzToLab(x: xyz.x, y: xyz.y, z: xyz.z)
            return (lab.l, lab.a, lab.b)
        }
    }

    /// CIEDE2000 色差（Sharma/Wu/Dalal 2005，k_L = k_C = k_H = 1，D65 参考条件）。
    /// 输入为两个 (L, a, b) 三元组（CIELAB 或 Oklab 坐标）。仅对小色差（约 < 5 ΔE）有效；
    /// 本六色调色板相距远超该范围，结果只作在屏对照。
    static func ciede2000(_ p: (Double, Double, Double), _ q: (Double, Double, Double)) -> Double {
        let (l1, a1, b1) = p
        let (l2, a2, b2) = q
        let c1 = (a1 * a1 + b1 * b1).squareRoot()
        let c2 = (a2 * a2 + b2 * b2).squareRoot()
        let cBar = 0.5 * (c1 + c2)
        let cBar7 = pow(cBar, 7)
        let g = 0.5 * (1 - (cBar7 / (cBar7 + pow(25, 7))).squareRoot())

        let ap1 = (1 + g) * a1
        let ap2 = (1 + g) * a2
        let cp1 = (ap1 * ap1 + b1 * b1).squareRoot()
        let cp2 = (ap2 * ap2 + b2 * b2).squareRoot()

        func hue(_ a: Double, _ b: Double) -> Double {
            if a == 0 && b == 0 { return 0 }
            let h = atan2(b, a) * 180 / .pi
            return h < 0 ? h + 360 : h
        }
        let hp1 = hue(ap1, b1)
        let hp2 = hue(ap2, b2)

        let dl = l2 - l1
        let dc = cp2 - cp1
        let product = cp1 * cp2
        let dhRaw = hp2 - hp1
        let dhp: Double
        if product == 0 {
            dhp = 0
        } else if abs(dhRaw) <= 180 {
            dhp = dhRaw
        } else if dhRaw > 180 {
            dhp = dhRaw - 360
        } else {
            dhp = dhRaw + 360
        }
        let dHue = 2 * (cp1 * cp2).squareRoot() * sin(dhp * .pi / 360)

        let lBar = 0.5 * (l1 + l2)
        let cpBar = 0.5 * (cp1 + cp2)
        let sum = hp1 + hp2
        let hBar: Double
        if product == 0 {
            hBar = sum
        } else if abs(hp1 - hp2) <= 180 {
            hBar = 0.5 * sum
        } else if sum < 360 {
            hBar = 0.5 * (sum + 360)
        } else {
            hBar = 0.5 * (sum - 360)
        }
        let t = 1 - 0.17 * cos((hBar - 30) * .pi / 180)
            + 0.24 * cos(2 * hBar * .pi / 180)
            + 0.32 * cos((3 * hBar + 6) * .pi / 180)
            - 0.20 * cos((4 * hBar - 63) * .pi / 180)
        let dTheta = 30 * exp(-pow((hBar - 275) / 25, 2))
        let cpBar7 = pow(cpBar, 7)
        let rc = 2 * (cpBar7 / (cpBar7 + pow(25, 7))).squareRoot()

        let lDelta = (lBar - 50) * (lBar - 50)
        let sl = 1 + 0.015 * lDelta / (20 + lDelta).squareRoot()
        let sc = 1 + 0.045 * cpBar
        let sh = 1 + 0.015 * cpBar * t
        let rt = -sin(2 * dTheta * .pi / 180) * rc

        let tl = dl / sl
        let tc = dc / sc
        let th = dHue / sh
        return (tl * tl + tc * tc + th * th + rt * tc * th).squareRoot()
    }

    /// 两个度量点之间的距离。lch2000 / oklch2000 为 CIEDE2000 色差，其余度量为普通欧氏距离。
    static func metricDistance(metric: ColorMetric, _ p: (Double, Double, Double), _ q: (Double, Double, Double)) -> Double {
        switch metric {
        case .lch2000, .oklch2000:
            return ciede2000(p, q)
        case .rgb, .oklab, .lab76:
            let dr = p.0 - q.0
            let dg = p.1 - q.1
            let db = p.2 - q.2
            return (dr * dr + dg * dg + db * db).squareRoot()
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
