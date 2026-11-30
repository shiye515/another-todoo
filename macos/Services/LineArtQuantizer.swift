import CoreGraphics
import Foundation

/// 「线稿 + 纯色填充」风格化前置：卡通化流水线。
///
/// 纯算法实现（确定性、无 AI/网络依赖）：
/// 双边滤波平滑 → Sobel 梯度 + 非极大值抑制 + 双阈值滞后连接 → 形态学闭运算 + 膨胀（线宽 ≥2px）
/// → 非边缘掩码连通域标记 → 区域逐通道中位色平涂 → 线稿像素黑色覆盖。
/// 输出为彩色图（黑线稿 + 平涂色块），随后由六色最近邻映射（无抖动）完成量化。
///
/// 调优指引（按图像类型）：
/// - 照片纹理碎线多 → 增大 `smoothRadius` / `smoothSigmaColor`，或提高 `edgeHighPercentile`
/// - 色块漏色、串色（线稿断线）→ 增大 `closeIterations` / `dilateIterations`
/// - 线稿太细量化后消失 → 增大 `dilateIterations`（规格约束线宽 ≥2px）
enum LineArtQuantizer {
    /// 填充调色板：六色中排除黑色——黑色专用于线稿，填充区域不使用。
    private static let fillPalette: [(r: UInt8, g: UInt8, b: UInt8)] = [
        (255, 255, 255),
        (255, 255, 0),
        (255, 0, 0),
        (0, 0, 255),
        (0, 255, 0),
    ]

    /// 集中定义的可调参数（默认值面向图形/海报类图像）。
    struct Parameters {
        /// 双边滤波窗口半径（窗口边长 = 2r+1）；越大平滑越强、纹理碎线越少。
        var smoothRadius = 4
        /// 双边滤波颜色 σ：颜色差异容忍度，越大越倾向平涂。
        var smoothSigmaColor: Float = 40
        /// 强边缘系数：高阈值 = 最大梯度幅值 × 该系数。
        /// 相对最大幅值取阈值，可免疫平滑渐变/色带产生的密集弱候选。
        var edgeStrongRatio: Float = 0.15
        /// 低阈值 = 高阈值 × 该系数（滞后连接保留弱边缘）。
        var edgeLowRatio: Float = 0.4
        /// 闭运算迭代次数（先膨胀后腐蚀，连接断线）。
        var closeIterations = 1
        /// 膨胀迭代次数（加粗线稿；与闭运算合计保证线宽 ≥2px）。
        var dilateIterations = 1
    }

    /// 执行线稿提取与区域平涂，返回彩色结果图（黑线稿 + 平涂色块）。
    static func extract(_ image: CGImage, parameters: Parameters = Parameters()) throws -> CGImage {
        let width = image.width
        let height = image.height
        let rgba = try rgbaBytes(of: image)

        // 1) 双边滤波平滑（去纹理、保强边缘）
        let smooth = bilateralSmooth(rgba, width: width, height: height, parameters: parameters)
        // 2) 边缘检测（含形态学闭运算与膨胀，保证线宽 ≥2px）
        var edge = edgeMask(smooth, width: width, height: height, parameters: parameters)
        for _ in 0..<parameters.closeIterations {
            edge = dilate(edge, width: width, height: height)
            edge = erode(edge, width: width, height: height)
        }
        for _ in 0..<parameters.dilateIterations {
            edge = dilate(edge, width: width, height: height)
        }
        // 3) 连通域区域分割 + 中位色平涂 + 线稿黑覆盖
        return try flatFillAndComposite(smooth: smooth, edge: edge, width: width, height: height)
    }

    // MARK: - 输入输出

    private static func rgbaBytes(of image: CGImage) throws -> [UInt8] {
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
            throw ImageProcessorError.renderFailed
        }
        context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
        guard let data = context.makeImage(),
              let provider = data.dataProvider,
              let cfData = provider.data,
              let pointer = CFDataGetBytePtr(cfData) else {
            throw ImageProcessorError.renderFailed
        }
        return [UInt8](UnsafeBufferPointer(start: pointer, count: width * height * 4))
    }

    private static func makeImage(_ bytes: [UInt8], width: Int, height: Int) throws -> CGImage {
        guard let context = CGContext(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: width * 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ),
              let buffer = context.data else {
            throw ImageProcessorError.renderFailed
        }
        memcpy(buffer, bytes, width * height * 4)
        guard let result = context.makeImage() else {
            throw ImageProcessorError.renderFailed
        }
        return result
    }

    // MARK: - 1. 双边滤波平滑

    /// 双边滤波：空间高斯权重 × 颜色距离 LUT 权重，抑制纹理的同时保留强边缘。
    private static func bilateralSmooth(
        _ rgba: [UInt8],
        width: Int,
        height: Int,
        parameters: Parameters
    ) -> [Float] {
        // 颜色权重 LUT：按 RGB 欧氏距离平方索引（0...195075），避免热循环内 exp 调用。
        let lutSize = 255 * 255 * 3 + 1
        var colorLUT = [Float](repeating: 0, count: lutSize)
        let denom = 2 * parameters.smoothSigmaColor * parameters.smoothSigmaColor
        for d in 0..<lutSize {
            colorLUT[d] = exp(-Float(d) / denom)
        }
        // 空间权重按窗口偏移预计算。
        let radius = parameters.smoothRadius
        var offsets: [(dx: Int, dy: Int, weight: Float)] = []
        offsets.reserveCapacity((2 * radius + 1) * (2 * radius + 1))
        for dy in -radius...radius {
            for dx in -radius...radius {
                let weight = exp(-Float(dx * dx + dy * dy) / (2 * Float(radius * radius)))
                offsets.append((dx, dy, weight))
            }
        }

        var out = [Float](repeating: 0, count: width * height * 3)
        for y in 0..<height {
            for x in 0..<width {
                let o = (y * width + x) * 4
                let cr = Float(rgba[o])
                let cg = Float(rgba[o + 1])
                let cb = Float(rgba[o + 2])
                var weightSum: Float = 0
                var sumR: Float = 0
                var sumG: Float = 0
                var sumB: Float = 0
                for offset in offsets {
                    let nx = x + offset.dx
                    let ny = y + offset.dy
                    guard nx >= 0, nx < width, ny >= 0, ny < height else { continue }
                    let no = (ny * width + nx) * 4
                    let nr = Float(rgba[no])
                    let ng = Float(rgba[no + 1])
                    let nb = Float(rgba[no + 2])
                    let dr = nr - cr
                    let dg = ng - cg
                    let db = nb - cb
                    let distanceSquared = Int(dr * dr + dg * dg + db * db)
                    let weight = offset.weight * colorLUT[distanceSquared]
                    weightSum += weight
                    sumR += weight * nr
                    sumG += weight * ng
                    sumB += weight * nb
                }
                let base = (y * width + x) * 3
                out[base] = sumR / weightSum
                out[base + 1] = sumG / weightSum
                out[base + 2] = sumB / weightSum
            }
        }
        return out
    }

    // MARK: - 2. 边缘检测

    /// Sobel 幅值 + 非极大值抑制 + 自适应双阈值滞后连接，返回 0/1 边缘掩码。
    private static func edgeMask(
        _ smooth: [Float],
        width: Int,
        height: Int,
        parameters: Parameters
    ) -> [UInt8] {
        let count = width * height

        // 灰度（Rec.601 亮度）
        var gray = [Float](repeating: 0, count: count)
        for i in 0..<count {
            gray[i] = smooth[i * 3] * 0.299 + smooth[i * 3 + 1] * 0.587 + smooth[i * 3 + 2] * 0.114
        }

        // Sobel 梯度幅值与方向（0/45/90/135°；边界 1px 不参与，幅值记 0）
        var magnitude = [Float](repeating: 0, count: count)
        var direction = [UInt8](repeating: 0, count: count)
        for y in 1..<(height - 1) {
            for x in 1..<(width - 1) {
                let i = y * width + x
                let gx = -gray[i - width - 1] - 2 * gray[i - 1] - gray[i + width - 1]
                    + gray[i - width + 1] + 2 * gray[i + 1] + gray[i + width + 1]
                let gy = -gray[i - width - 1] - 2 * gray[i - width] - gray[i - width + 1]
                    + gray[i + width - 1] + 2 * gray[i + width] + gray[i + width + 1]
                magnitude[i] = sqrt(gx * gx + gy * gy)
                let ax = abs(gx)
                let ay = abs(gy)
                if ax > ay * 2.414 {
                    direction[i] = 0       // 梯度≈水平：沿左右比较
                } else if ay > ax * 2.414 {
                    direction[i] = 2       // 梯度≈垂直：沿上下比较
                } else if gx * gy > 0 {
                    direction[i] = 1       // 45°：沿 ↘↖ 比较
                } else {
                    direction[i] = 3       // 135°：沿 ↗↙ 比较
                }
            }
        }

        // 非极大值抑制：仅保留梯度方向上的局部最大值
        var suppressed = [Float](repeating: 0, count: count)
        for y in 1..<(height - 1) {
            for x in 1..<(width - 1) {
                let i = y * width + x
                let m = magnitude[i]
                guard m > 0 else { continue }
                let (dx, dy) = comparisonNeighbors(direction[i])
                let a = magnitude[(y + dy) * width + (x + dx)]
                let b = magnitude[(y - dy) * width + (x - dx)]
                if m >= a, m >= b {
                    suppressed[i] = m
                }
            }
        }

        // 自适应双阈值：高阈值 = 最大梯度幅值 × 强边缘系数（相对幅值，
        // 免疫渐变色带/纹理产生的密集弱候选），低阈值滞后连接弱边缘
        guard let maxMagnitude = suppressed.max(), maxMagnitude > 0 else {
            return [UInt8](repeating: 0, count: count)
        }
        let high = maxMagnitude * parameters.edgeStrongRatio
        let low = high * parameters.edgeLowRatio

        // 滞后连接：强边缘出发，经 8 邻域并入可达的弱边缘
        var edge = [UInt8](repeating: 0, count: count)
        var stack = [Int]()
        for i in 0..<count where suppressed[i] >= high {
            edge[i] = 1
            stack.append(i)
        }
        while let p = stack.popLast() {
            let px = p % width
            let py = p / width
            for dy in -1...1 {
                for dx in -1...1 {
                    guard dx != 0 || dy != 0 else { continue }
                    let nx = px + dx
                    let ny = py + dy
                    guard nx >= 0, nx < width, ny >= 0, ny < height else { continue }
                    let q = ny * width + nx
                    if edge[q] == 0, suppressed[q] >= low, suppressed[q] > 0 {
                        edge[q] = 1
                        stack.append(q)
                    }
                }
            }
        }
        return edge
    }

    /// NMS 比较邻居：沿梯度方向的前后两个像素。
    private static func comparisonNeighbors(_ direction: UInt8) -> (dx: Int, dy: Int) {
        switch direction {
        case 0: return (1, 0)
        case 1: return (1, 1)
        case 2: return (0, 1)
        default: return (1, -1)
        }
    }

    // MARK: - 3. 形态学

    /// 3×3 膨胀（8 邻域）。
    private static func dilate(_ mask: [UInt8], width: Int, height: Int) -> [UInt8] {
        var out = mask
        for y in 0..<height {
            for x in 0..<width {
                let i = y * width + x
                if mask[i] != 0 { continue }
                var grown = false
                for dy in -1...1 where !grown {
                    for dx in -1...1 {
                        guard dx != 0 || dy != 0 else { continue }
                        let nx = x + dx
                        let ny = y + dy
                        guard nx >= 0, nx < width, ny >= 0, ny < height else { continue }
                        if mask[ny * width + nx] != 0 {
                            grown = true
                            break
                        }
                    }
                }
                out[i] = grown ? 1 : 0
            }
        }
        return out
    }

    /// 3×3 腐蚀（8 邻域；越界视为前景，避免腐蚀图像边框）。
    private static func erode(_ mask: [UInt8], width: Int, height: Int) -> [UInt8] {
        var out = mask
        for y in 0..<height {
            for x in 0..<width {
                let i = y * width + x
                if mask[i] == 0 { continue }
                var cleared = false
                for dy in -1...1 where !cleared {
                    for dx in -1...1 {
                        guard dx != 0 || dy != 0 else { continue }
                        let nx = x + dx
                        let ny = y + dy
                        guard nx >= 0, nx < width, ny >= 0, ny < height else { continue }
                        if mask[ny * width + nx] == 0 {
                            cleared = true
                            break
                        }
                    }
                }
                out[i] = cleared ? 0 : 1
            }
        }
        return out
    }

    // MARK: - 4. 连通域填充与合成

    /// 非边缘掩码连通域标记（4 邻域，迭代栈）→ 区域逐通道中位色平涂 → 线稿黑覆盖。
    private static func flatFillAndComposite(
        smooth: [Float],
        edge: [UInt8],
        width: Int,
        height: Int
    ) throws -> CGImage {
        let count = width * height
        var labels = [Int32](repeating: 0, count: count)
        var labelCount = 0
        var stack = [Int]()
        for start in 0..<count where edge[start] == 0 && labels[start] == 0 {
            labelCount += 1
            labels[start] = Int32(labelCount)
            stack.append(start)
            while let p = stack.popLast() {
                let px = p % width
                let py = p / width
                for (dx, dy) in [(1, 0), (-1, 0), (0, 1), (0, -1)] {
                    let nx = px + dx
                    let ny = py + dy
                    guard nx >= 0, nx < width, ny >= 0, ny < height else { continue }
                    let q = ny * width + nx
                    if edge[q] == 0, labels[q] == 0 {
                        labels[q] = Int32(labelCount)
                        stack.append(q)
                    }
                }
            }
        }

        var out = [UInt8](repeating: 0, count: count * 4)
        if labelCount > 0 {
            // 逐区域 256-bin 直方图（中位色取自平滑图；中位避免均值混色）。
            // 假设：闭运算+膨胀后的线稿把图像划分为少量封闭区域；退化输入（区域数爆炸）不在支持范围。
            // label 从 1 开始编号，分配到 labelCount+1 组避免最高组越界。
            var histogramRed = [Int32](repeating: 0, count: 256 * (labelCount + 1))
            var histogramGreen = [Int32](repeating: 0, count: 256 * (labelCount + 1))
            var histogramBlue = [Int32](repeating: 0, count: 256 * (labelCount + 1))
            var regionCount = [Int32](repeating: 0, count: labelCount)
            for i in 0..<count {
                let label = Int(labels[i])
                guard label > 0 else { continue }
                let base = label * 256
                histogramRed[base + bin(smooth[i * 3])] += 1
                histogramGreen[base + bin(smooth[i * 3 + 1])] += 1
                histogramBlue[base + bin(smooth[i * 3 + 2])] += 1
                regionCount[label - 1] += 1
            }

            var medianRed = [UInt8](repeating: 0, count: labelCount + 1)
            var medianGreen = [UInt8](repeating: 0, count: labelCount + 1)
            var medianBlue = [UInt8](repeating: 0, count: labelCount + 1)
            for label in 1...labelCount {
                let median = (
                    r: medianValue(histogramRed, label: label, total: Int(regionCount[label - 1])),
                    g: medianValue(histogramGreen, label: label, total: Int(regionCount[label - 1])),
                    b: medianValue(histogramBlue, label: label, total: Int(regionCount[label - 1]))
                )
                // 填充色吸附到非黑五色的最近邻：黑色专用于线稿，填充永不使用黑色；
                // 下游六色最近邻映射对吸附色为恒等映射，保证填充色不会被改判为黑。
                var nearest = fillPalette[0]
                var nearestDistance = Float.greatestFiniteMagnitude
                for candidate in fillPalette {
                    let dr = Float(median.r) - Float(candidate.r)
                    let dg = Float(median.g) - Float(candidate.g)
                    let db = Float(median.b) - Float(candidate.b)
                    let distance = dr * dr + dg * dg + db * db
                    if distance < nearestDistance {
                        nearestDistance = distance
                        nearest = candidate
                    }
                }
                medianRed[label] = nearest.r
                medianGreen[label] = nearest.g
                medianBlue[label] = nearest.b
            }

            for i in 0..<count {
                let o = i * 4
                out[o + 3] = 255
                if edge[i] != 0 { continue }  // 线稿像素保持黑色（R/G/B 已为 0）
                let label = Int(labels[i])
                out[o] = medianRed[label]
                out[o + 1] = medianGreen[label]
                out[o + 2] = medianBlue[label]
            }
        } else {
            // 全图皆线稿 → 全黑
            for i in 0..<count {
                out[i * 4 + 3] = 255
            }
        }
        return try makeImage(out, width: width, height: height)
    }

    /// Float 通道值 → 0...255 直方图桶。
    private static func bin(_ value: Float) -> Int {
        let clamped = Int(max(0, min(255, value + 0.5)))
        return min(255, max(0, clamped))
    }

    /// 直方图取上中位数（确定性）。
    private static func medianValue(_ histogram: [Int32], label: Int, total: Int) -> UInt8 {
        guard total > 0 else { return 255 }
        var remaining = (total + 1) / 2
        let base = label * 256
        for value in 0..<256 {
            remaining -= Int(histogram[base + value])
            if remaining <= 0 {
                return UInt8(value)
            }
        }
        return 255
    }
}
