import SwiftUI
import Mantis
import UIKit

/// 裁剪页：基于 Mantis（成熟开源裁剪库，Apple Photos 风格交互）。
/// 固定 2:3 取景比例；确认后裁剪成品重采样为 528×792 入库（不保留原图）；
/// 取消跳过该图，添加队列继续下一张。
struct CropSheetView: View {
    @ObservedObject var processor: ImageProcessor

    var body: some View {
        NavigationStack {
            VStack(spacing: 14) {
                if let image = processor.originalPreview {
                    ImageCropperView(
                        config: cropConfig,
                        image: Binding(
                            get: { image },
                            set: { cropped in
                                // Mantis 确认裁剪：成品重采样入库（isCropping 由内部置 false）
                                guard let cropped else { return }
                                processor.confirmCrop(withCropped: cropped)
                            }
                        ),
                        transformation: .constant(nil),
                        cropInfo: .constant(nil),
                        onDismiss: {
                            // Mantis 内部「取消」→ 跳过该图片，队列继续下一张
                            processor.cancelCrop()
                        },
                        onCropCompleted: { _ in }
                    )
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    ProgressView()
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
            .navigationTitle("旋转与裁剪")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private var cropConfig: Mantis.Config {
        var config = Mantis.Config()
        // 固定 2:3 纵向取景框：隐藏比例选择、旋转拨盘与工具栏旋转/重置按钮
        config.presetFixedRatioType = .alwaysUsingOnePresetFixedRatio(ratio: 528.0 / 792.0)
        config.ratioOptions = .custom
        config.cropViewConfig.showAttachedRotationControlView = true
        // 工具栏隐藏（逆时针旋转/重置/比例按钮移除）；保留图片旋转拨盘与 Done
        config.cropToolbarConfig.toolbarButtonOptions = []
        return config
    }
}
