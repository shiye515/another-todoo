import Foundation

/// 风格化前置处理：六色映射前对成品图施加的风格变换。
/// 既有误差扩散算法使用恒等前置；非抖动类算法（线稿填充）在此扩展。
enum QuantizationPrePass: String, Hashable {
    /// 恒等变换：直接使用成品图。
    case identity
    /// 线稿 + 纯色填充（`LineArtQuantizer`）：卡通化前置。
    case lineArt
}

/// 量化变体注册表：详情区变体卡片、持久化文件与量化参数的单一真源。
/// 新增算法 = 在 `registry` 追加一项，卡片自动出现在变体行末尾。
/// `isPlanned` 项仅在详情区生成占位卡，不参与计算、持久化与发送。
struct QuantizedVariant: Identifiable, Hashable {
    let id: String
    /// 卡片标题（如 "Floyd–Steinberg"）。
    let name: String
    /// 参数摘要（如 "误差扩散抖动"）。
    let subtitle: String
    /// 卡片/操作栏说明文案。
    let summary: String
    /// 规划中的算法：仅占位卡，不产出文件。
    let isPlanned: Bool
    /// 持久化文件名（条目目录内）。
    let fileName: String
    /// 六色映射参数：误差扩散算法。
    let algorithm: QuantizationAlgorithm
    /// 风格化前置处理（六色映射前施加）。
    let prePass: QuantizationPrePass
    /// 六色映射阶段使用的选项。
    let options: QuantizationOptions
    /// 量化器修订号：该变体的算法输出发生变化时 +1。
    let revision: Int
    /// 全局量化器修订号（历史最高）。算法输出变化时 +1，并同步提高受影响变体的 revision。
    static let quantizerRevision = 2

    init(id: String, name: String, subtitle: String, summary: String, isPlanned: Bool,
         fileName: String, algorithm: QuantizationAlgorithm, prePass: QuantizationPrePass,
         options: QuantizationOptions = .standard, revision: Int = 1) {
        self.id = id
        self.name = name
        self.subtitle = subtitle
        self.summary = summary
        self.isPlanned = isPlanned
        self.fileName = fileName
        self.algorithm = algorithm
        self.prePass = prePass
        self.options = options
        self.revision = revision
    }

    static let registry: [QuantizedVariant] = [
        QuantizedVariant(
            id: "plain",
            name: "标准量化",
            subtitle: "无抖动",
            summary: "色块干净、边缘锐利，适合几何图形与文字",
            isPlanned: false,
            fileName: "quantized.png",
            algorithm: .none,
            prePass: .identity
        ),
        QuantizedVariant(
            id: "floyd",
            name: "Floyd–Steinberg",
            subtitle: "误差扩散抖动",
            summary: "渐变过渡自然，适合照片类图像",
            isPlanned: false,
            fileName: "dithered.png",
            algorithm: .floydSteinberg,
            prePass: .identity,
            revision: QuantizedVariant.quantizerRevision
        ),
        QuantizedVariant(
            id: "atkinson",
            name: "Atkinson",
            subtitle: "误差扩散抖动",
            summary: "对比度略高、细节保留更好，适合明暗对比强的图像",
            isPlanned: false,
            fileName: "atkinson.png",
            algorithm: .atkinson,
            prePass: .identity,
            revision: QuantizedVariant.quantizerRevision
        ),
        QuantizedVariant(
            id: "ostromoukhov",
            name: "Ostromoukhov",
            subtitle: "误差扩散抖动",
            summary: "蓝噪声频谱、纹理更均匀，适合大面积渐变与照片",
            isPlanned: false,
            fileName: "ostromoukhov.png",
            algorithm: .ostromoukhov,
            prePass: .identity,
            revision: QuantizedVariant.quantizerRevision
        ),
        QuantizedVariant(
            id: "lineart",
            name: "线稿填充",
            subtitle: "线稿 + 纯色填充",
            summary: "卡通化：线稿保结构、色块平涂，适合图形、海报与 Logo",
            isPlanned: false,
            fileName: "lineart.png",
            algorithm: .none,
            prePass: .lineArt
        ),
        QuantizedVariant(
            id: "jjn",
            name: "Jarvis–Judice–Ninke",
            subtitle: "误差扩散抖动",
            summary: "12 邻域误差扩散核，适合照片类图像",
            isPlanned: false,
            fileName: "jjn.png",
            algorithm: .jarvisJudiceNinke,
            prePass: .identity,
            revision: QuantizedVariant.quantizerRevision
        ),
        QuantizedVariant(
            id: "stucki",
            name: "Stucki",
            subtitle: "误差扩散抖动",
            summary: "12 邻域误差扩散核，适合照片类图像",
            isPlanned: false,
            fileName: "stucki.png",
            algorithm: .stucki,
            prePass: .identity,
            revision: QuantizedVariant.quantizerRevision
        ),
        QuantizedVariant(
            id: "burkes",
            name: "Burkes",
            subtitle: "误差扩散抖动",
            summary: "7 邻域误差扩散核，适合照片类图像",
            isPlanned: false,
            fileName: "burkes.png",
            algorithm: .burkes,
            prePass: .identity,
            revision: QuantizedVariant.quantizerRevision
        ),
        QuantizedVariant(
            id: "sierra",
            name: "Sierra",
            subtitle: "误差扩散抖动",
            summary: "10 邻域误差扩散核，适合照片类图像",
            isPlanned: false,
            fileName: "sierra.png",
            algorithm: .sierra,
            prePass: .identity,
            revision: QuantizedVariant.quantizerRevision
        ),
        QuantizedVariant(
            id: "yliluoma",
            name: "Yliluoma 有序抖动",
            subtitle: "调色板混色",
            summary: "按 Bayer 阈值矩阵混合两种调色板色；每个像素只取决于自身颜色与位置",
            isPlanned: false,
            fileName: "yliluoma.png",
            algorithm: .yliluoma,
            prePass: .identity,
            revision: QuantizedVariant.quantizerRevision
        ),
        QuantizedVariant(
            id: "tonemap-floyd",
            name: "色调映射 + Floyd–Steinberg",
            subtitle: "实验",
            summary: "抖动前用 S 曲线（g=1.25）提升对比并放大彩度（×1.30），适合照片；参数来自其他面板的实测",
            isPlanned: false,
            fileName: "tonemap-floyd.png",
            algorithm: .floydSteinberg,
            prePass: .identity,
            options: QuantizationOptions(toneMapping: ToneMapping()),
            revision: QuantizedVariant.quantizerRevision
        ),
        QuantizedVariant(
            id: "lab-floyd",
            name: "Lab 距离 + Floyd–Steinberg",
            subtitle: "实验",
            summary: "最近色按 CIELAB 距离选取，用于在屏上对照不同色彩度量",
            isPlanned: false,
            fileName: "lab-floyd.png",
            algorithm: .floydSteinberg,
            prePass: .identity,
            options: QuantizationOptions(metric: .lab76),
            revision: QuantizedVariant.quantizerRevision
        ),
        QuantizedVariant(
            id: "oklab-floyd",
            name: "Oklab 距离 + Floyd–Steinberg",
            subtitle: "实验",
            summary: "最近色按 Oklab 距离选取，用于在屏上对照；灰色可能偏红",
            isPlanned: false,
            fileName: "oklab-floyd.png",
            algorithm: .floydSteinberg,
            prePass: .identity,
            options: QuantizationOptions(metric: .oklab),
            revision: QuantizedVariant.quantizerRevision
        ),
        QuantizedVariant(
            id: "linear-floyd",
            name: "线性光 + Floyd–Steinberg",
            subtitle: "实验",
            summary: "在线性光空间扩散误差，保持平均亮度；用于在屏上对照",
            isPlanned: false,
            fileName: "linear-floyd.png",
            algorithm: .floydSteinberg,
            prePass: .identity,
            options: QuantizationOptions(linearLight: true),
            revision: QuantizedVariant.quantizerRevision
        ),
        QuantizedVariant(
            id: "preserve-floyd",
            name: "精确色保护 + Floyd–Steinberg",
            subtitle: "文字与线条",
            summary: "与调色板色完全相同的像素不参与抖动，保持文字、线条与二维码边缘干净",
            isPlanned: false,
            fileName: "preserve-floyd.png",
            algorithm: .floydSteinberg,
            prePass: .identity,
            options: QuantizationOptions(preserveExactColors: true),
            revision: QuantizedVariant.quantizerRevision
        ),
    ]

    /// 已实现变体：参与计算、持久化、选中与发送的全部变体。
    static var implemented: [QuantizedVariant] {
        registry.filter { !$0.isPlanned }
    }

    /// 按 id 查找已实现变体；规划中或未知 id 返回 nil（不可选中、不持久化）。
    static func implementedVariant(withID id: String) -> QuantizedVariant? {
        implemented.first { $0.id == id }
    }
}
