// Validation harness for the Swift skeletons in openspec/changes/fix-dithering-add-algorithms/design.md.
// The types and functions below are copied from design.md appendix B (minus the CGImage layer).
// It prints every expected value in a canonical format so the output can be diffed against the
// Python reference implementation (outputs/.plans/fix-dithering-add-algorithms.reference.py).
import Foundation

struct ErrorDiffusionKernel {
    let taps: [(dx: Int, dy: Int, numerator: Int)]
    let divisor: Int
}

enum Palette {
    static let sixColors: [(r: UInt8, g: UInt8, b: UInt8)] = [
        (0, 0, 0), (255, 255, 255), (255, 255, 0), (255, 0, 0), (0, 0, 255), (0, 255, 0),
    ]
}

enum ColorMetric: String, CaseIterable, Hashable, Sendable {
    case rgb
    case oklab
    case lab76
}

struct ToneMapping: Hashable, Sendable {
    var gamma: Double = 1.25
    var chromaMultiplier: Double = 1.30
}

struct QuantizationOptions: Hashable, Sendable {
    var serpentine: Bool = true
    var metric: ColorMetric = .rgb
    var linearLight: Bool = false
    var toneMapping: ToneMapping? = nil
    var preserveExactColors: Bool = false

    static let standard = QuantizationOptions()
}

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

enum QuantizationAlgorithm: String, CaseIterable {
    case none, floydSteinberg, atkinson, ostromoukhov
    case jarvisJudiceNinke, stucki, burkes, sierra, sierraTwoRow, sierraLite, yliluoma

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

    static func ostromoukhovCoefficientIndex(r: Double, g: Double, b: Double) -> Int {
        let luma = 0.299 * r + 0.587 * g + 0.114 * b
        return Int((min(max(luma, 0), 255) / 255.0 * 255.0).rounded())
    }

    /// Parsed from the real source file so that the table is exactly the one in the app.
    static let ostromoukhovCoefficients: [(d1: Int, d2: Int, d3: Int, sum: Int)] = {
        let path = "macos/Services/QuantizationAlgorithm.swift"
        let text = try! String(contentsOfFile: path, encoding: .utf8)
        let start = text.range(of: "ostromoukhovCoefficients")!
        let open = text.range(of: "= [", range: start.upperBound..<text.endIndex)!
        let close = text.range(of: "]", range: open.upperBound..<text.endIndex)!
        let body = String(text[open.upperBound..<close.lowerBound])
        let pattern = try! NSRegularExpression(pattern: "\\((\\d+),\\s*(\\d+),\\s*(\\d+),\\s*(\\d+)\\)")
        let ns = body as NSString
        return pattern.matches(in: body, range: NSRange(location: 0, length: ns.length)).map { m in
            (Int(ns.substring(with: m.range(at: 1)))!, Int(ns.substring(with: m.range(at: 2)))!,
             Int(ns.substring(with: m.range(at: 3)))!, Int(ns.substring(with: m.range(at: 4)))!)
        }
    }()
}

enum YliluomaDither {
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
    private static let lumaWeights = [0.299, 0.587, 0.114]
    private static let palette: [[Double]] = Palette.sixColors.map { [Double($0.r) / 255, Double($0.g) / 255, Double($0.b) / 255] }

    struct Plan: Equatable {
        let colorIndex1: Int
        let colorIndex2: Int
        let ratio: Double
    }

    static func threshold(x: Int, y: Int) -> Double {
        Double(bayer8[y % 8][x % 8]) / 64.0
    }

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

func nearestPaletteIndex(r: Double, g: Double, b: Double, metric: ColorMetric, palettePoints: [(Double, Double, Double)]) -> Int {
    let point = ColorMath.metricPoint(r: r, g: g, b: b, metric: metric)
    var best = 0
    var bestDistance = Double.greatestFiniteMagnitude
    for (i, p) in palettePoints.enumerated() {
        let dr = point.0 - p.0
        let dg = point.1 - p.1
        let db = point.2 - p.2
        let distance = dr * dr + dg * dg + db * db
        if distance < bestDistance {
            best = i
            bestDistance = distance
        }
    }
    return best
}

func quantizeWithErrorDiffusion(rgba: [UInt8], width: Int, height: Int,
                                algorithm: QuantizationAlgorithm, options: QuantizationOptions,
                                legacyOstromoukhovIndex: Bool = false) -> [Int] {
    let count = width * height
    let palette = Palette.sixColors
    let metric = options.metric

    var working = [Double](repeating: 0, count: count * 3)
    var protected = [Bool](repeating: false, count: count)
    for i in 0..<count {
        for c in 0..<3 {
            let v = Double(rgba[i * 4 + c])
            working[i * 3 + c] = options.linearLight ? ColorMath.linearize(v / 255.0) : v
        }
        if options.preserveExactColors {
            protected[i] = palette.contains { $0.r == rgba[i * 4] && $0.g == rgba[i * 4 + 1] && $0.b == rgba[i * 4 + 2] }
        }
    }
    let original = working

    let paletteWorking: [Double] = palette.flatMap { p -> [Double] in
        let values = [Double(p.r), Double(p.g), Double(p.b)]
        return options.linearLight ? values.map { ColorMath.linearize($0 / 255.0) } : values
    }
    let palettePoints = (0..<palette.count).map { i in
        ColorMath.metricPoint(r: paletteWorking[i * 3], g: paletteWorking[i * 3 + 1], b: paletteWorking[i * 3 + 2], metric: metric)
    }
    let fixedKernel = algorithm.fixedKernel

    var output = [Int](repeating: 1, count: count)
    for y in 0..<height {
        let reversed = options.serpentine && y % 2 == 1
        let direction = reversed ? -1 : 1
        for step in 0..<width {
            let x = reversed ? width - 1 - step : step
            let i = y * width + x
            let base = i * 3
            let useOriginal = protected[i]
            let r = useOriginal ? original[base] : working[base]
            let g = useOriginal ? original[base + 1] : working[base + 1]
            let b = useOriginal ? original[base + 2] : working[base + 2]

            let chosen = nearestPaletteIndex(r: r, g: g, b: b, metric: metric, palettePoints: palettePoints)
            output[i] = chosen
            if algorithm == .none || useOriginal { continue }

            let er = r - paletteWorking[chosen * 3]
            let eg = g - paletteWorking[chosen * 3 + 1]
            let eb = b - paletteWorking[chosen * 3 + 2]

            let taps: [(dx: Int, dy: Int, weight: Double)]
            if let kernel = fixedKernel {
                let divisor = Double(kernel.divisor)
                taps = kernel.taps.map { ($0.dx, $0.dy, Double($0.numerator) / divisor) }
            } else {
                let index: Int
                if legacyOstromoukhovIndex {
                    let luma = 0.299 * er + 0.587 * eg + 0.114 * eb
                    index = Int((min(max(luma, 0), 255) / 255.0 * 255.0).rounded())
                } else {
                    index = QuantizationAlgorithm.ostromoukhovCoefficientIndex(r: r, g: g, b: b)
                }
                let row = QuantizationAlgorithm.ostromoukhovCoefficients[index]
                let sum = Double(row.sum)
                taps = [(1, 0, Double(row.d1) / sum), (-1, 1, Double(row.d2) / sum), (0, 1, Double(row.d3) / sum)]
            }
            for tap in taps {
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

// ----------------------------------------------------------------- canonical output
let LETTER = Array("BWYRUG")
func solid(_ rgb: (Int, Int, Int), _ w: Int, _ h: Int) -> [UInt8] {
    (0..<(w * h)).flatMap { _ in [UInt8(rgb.0), UInt8(rgb.1), UInt8(rgb.2), 255] }
}
func grid(_ indices: [Int], _ w: Int) -> String {
    stride(from: 0, to: indices.count, by: w).map { row in String((0..<w).map { LETTER[indices[row + $0]] }) }.joined(separator: "\n")
}
func emit(_ name: String, _ indices: [Int], _ w: Int) {
    print("CASE \(name)")
    print(grid(indices, w))
}
func f(_ x: Double, _ digits: Int = 6) -> String {
    // tiny values (such as a* and b* of a neutral grey) are printed as zero so that the sign of a
    // last-bit difference does not show up as a difference between the two implementations
    let v = abs(x) < 0.5 * pow(10.0, -Double(digits)) ? 0.0 : x
    return String(format: "%.\(digits)f", v)
}
func rgbTuple(_ t: (Int, Int, Int)) -> String { "(\(t.0),\(t.1),\(t.2))" }

var out = ""
func quant(_ name: String, _ rgba: [UInt8], _ w: Int, _ algorithm: QuantizationAlgorithm, _ options: QuantizationOptions = .standard, legacy: Bool = false) {
    emit(name, quantizeWithErrorDiffusion(rgba: rgba, width: w, height: rgba.count / 4 / w, algorithm: algorithm, options: options, legacyOstromoukhovIndex: legacy), w)
}

print("## colour")
for rgb in [(255, 255, 255), (0, 0, 0), (255, 0, 0), (0, 255, 0), (0, 0, 255), (255, 255, 0), (128, 128, 128)] {
    let lab = ColorMath.metricPoint(r: Double(rgb.0), g: Double(rgb.1), b: Double(rgb.2), metric: .lab76)
    let ok = ColorMath.metricPoint(r: Double(rgb.0), g: Double(rgb.1), b: Double(rgb.2), metric: .oklab)
    print("COLOR \(rgbTuple(rgb)) LAB (\(f(lab.0, 4)),\(f(lab.1, 4)),\(f(lab.2, 4))) OK (\(f(ok.0)),\(f(ok.1)),\(f(ok.2)))")
}
for c in [0.0, 0.04045, 0.5, 0.74902, 1.0] { print("LIN \(c) \(f(ColorMath.linearize(c), 8))") }
for rgb in Palette.sixColors + [(128, 128, 128), (200, 120, 60)] {
    let lab = ColorMath.metricPoint(r: Double(rgb.r), g: Double(rgb.g), b: Double(rgb.b), metric: .lab76)
    let xyz = ColorMath.labToXYZ(l: lab.0, a: lab.1, b: lab.2)
    let lin = ColorMath.xyzToLinearSRGB(x: xyz.x, y: xyz.y, z: xyz.z)
    let bytes = [lin.r, lin.g, lin.b].map { Int((ColorMath.delinearize(min(max($0, 0), 1)) * 255.0).rounded()) }
    print("ROUNDTRIP (\(rgb.r),\(rgb.g),\(rgb.b)) (\(bytes[0]),\(bytes[1]),\(bytes[2]))")
}
print("## tonemap")
for rgb in [(0, 0, 0), (255, 255, 255), (119, 119, 119), (118, 118, 118), (128, 128, 128), (64, 64, 64), (192, 192, 192), (20, 20, 20), (240, 240, 240), (255, 0, 0), (200, 120, 60), (119, 60, 30)] {
    let o = ColorMath.toneMap(r: UInt8(rgb.0), g: UInt8(rgb.1), b: UInt8(rgb.2), gamma: 1.25, chromaMultiplier: 1.30)
    print("TM \(rgbTuple(rgb)) (\(o.0),\(o.1),\(o.2))")
}
print("## ostro index")
for v in [(0.0, 0.0, 0.0), (128.0, 128.0, 128.0), (128.0, 0.0, 0.0), (200.0, 200.0, 200.0), (255.0, 255.0, 255.0), (300.0, 300.0, 300.0), (-10.0, -10.0, -10.0)] {
    print("IDX (\(v.0),\(v.1),\(v.2)) \(QuantizationAlgorithm.ostromoukhovCoefficientIndex(r: v.0, g: v.1, b: v.2))")
}
print("## grids")
quant("fs_gray128_8x4", solid((128, 128, 128), 8, 4), 8, .floydSteinberg, QuantizationOptions(serpentine: false))
quant("fs_serp_gray128_8x4", solid((128, 128, 128), 8, 4), 8, .floydSteinberg)
quant("atkinson_gray128_8x4", solid((128, 128, 128), 8, 4), 8, .atkinson)
quant("jjn_gray128_8x4", solid((128, 128, 128), 8, 4), 8, .jarvisJudiceNinke)
quant("sierra_gray128_8x4", solid((128, 128, 128), 8, 4), 8, .sierra)
quant("stucki_gray128_8x4", solid((128, 128, 128), 8, 4), 8, .stucki)
quant("burkes_gray128_8x4", solid((128, 128, 128), 8, 4), 8, .burkes)
quant("sierra2row_gray128_8x4", solid((128, 128, 128), 8, 4), 8, .sierraTwoRow)
quant("sierralite_gray128_8x4", solid((128, 128, 128), 8, 4), 8, .sierraLite)
quant("ostro_fixed_gray64_8x4", solid((64, 64, 64), 8, 4), 8, .ostromoukhov)
quant("ostro_legacy_gray64_8x4", solid((64, 64, 64), 8, 4), 8, .ostromoukhov, legacy: true)
quant("ostro_fixed_gray128_8x4", solid((128, 128, 128), 8, 4), 8, .ostromoukhov)
quant("linear_fs_gray128_8x8", solid((128, 128, 128), 8, 8), 8, .floydSteinberg, QuantizationOptions(linearLight: true))
quant("oklab_fs_8x4", solid((128, 64, 32), 8, 4), 8, .floydSteinberg, QuantizationOptions(metric: .oklab))
quant("lab_fs_8x4", solid((128, 64, 32), 8, 4), 8, .floydSteinberg, QuantizationOptions(metric: .lab76))
quant("rgb_fs_8x4", solid((128, 64, 32), 8, 4), 8, .floydSteinberg)
var mixed: [UInt8] = []
for y in 0..<3 { for x in 0..<8 {
    let p = (y == 1 && x < 4) ? (64, 64, 64) : ((y == 1 && x >= 4) ? (192, 192, 192) : (128, 128, 128))
    mixed += [UInt8(p.0), UInt8(p.1), UInt8(p.2), 255]
} }
quant("fs_serp_mixed_8x3", mixed, 8, .floydSteinberg)
quant("fs_raster_mixed_8x3", mixed, 8, .floydSteinberg, QuantizationOptions(serpentine: false))
var withWhite = solid((128, 128, 128), 8, 3)
withWhite[(8 + 3) * 4] = 255; withWhite[(8 + 3) * 4 + 1] = 255; withWhite[(8 + 3) * 4 + 2] = 255
quant("preserve_off_8x3", withWhite, 8, .floydSteinberg)
quant("preserve_on_8x3", withWhite, 8, .floydSteinberg, QuantizationOptions(preserveExactColors: true))
print("## yliluoma")
for rgb in [(128, 128, 128), (200, 200, 200), (64, 64, 64), (255, 0, 0), (0, 0, 0), (255, 255, 255), (128, 64, 32), (90, 60, 30), (224, 172, 105)] {
    let plan = YliluomaDither.makePlan(r: Double(rgb.0), g: Double(rgb.1), b: Double(rgb.2))
    print("PLAN \(rgbTuple(rgb)) (\(plan.colorIndex1),\(plan.colorIndex2)) \(f(plan.ratio))")
}
for (name, rgb) in [("yliluoma_gray128_8x8", (128, 128, 128)), ("yliluoma_200_8x8", (200, 200, 200)), ("yliluoma_128_64_32_8x8", (128, 64, 32)), ("yliluoma_90_60_30_8x8", (90, 60, 30)), ("yliluoma_skin_8x8", (224, 172, 105))] {
    emit(name, YliluomaDither.quantize(rgba: solid(rgb, 8, 8), width: 8, height: 8), 8)
}
print("## nearest")
for rgb in [(128, 128, 128), (64, 64, 64), (200, 200, 200), (128, 64, 32), (224, 172, 105), (40, 40, 160), (0, 128, 0)] {
    var line = "NEAR \(rgbTuple(rgb))"
    for metric in [ColorMetric.rgb, .oklab, .lab76] {
        let points = Palette.sixColors.map { ColorMath.metricPoint(r: Double($0.r), g: Double($0.g), b: Double($0.b), metric: metric) }
        line += " \(LETTER[nearestPaletteIndex(r: Double(rgb.0), g: Double(rgb.1), b: Double(rgb.2), metric: metric, palettePoints: points)])"
    }
    print(line)
}
_ = out
