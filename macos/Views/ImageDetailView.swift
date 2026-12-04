import AppKit
import SwiftUI

/// 详情区：成品图卡片 + 量化预览图网格（平铺、垂直滚动）+ 底部操作栏。
/// 预览图由 `QuantizedVariant.registry` 数据驱动，点击预览图选中要发送的版本；
/// 变体名称与简介不在图块上展示，选中后显示在底部操作栏。
struct ImageDetailView: View {
    let entry: LibraryImage
    @ObservedObject var library: ImageLibrary
    /// 传输/编码任一进行中（防并发禁用）。
    let operationsDisabled: Bool
    let isEncoding: Bool
    let selectVariant: (QuantizedVariant?) -> Void
    let send: (QuantizedVariant) -> Void

    @State private var showTextEditSheet = false

    private var selectedVariant: QuantizedVariant? {
        entry.selectedVariantID.flatMap(QuantizedVariant.implementedVariant(withID:))
    }

    /// 该条目任一变体重算中。
    private var isRequantizingEntry: Bool {
        library.requantizingKeys.contains { $0.entryID == entry.id }
    }

    /// 详情区展示的变体列表：文字图条目仅标准量化（其余算法对纯两色图无意义）。
    private var displayVariants: [QuantizedVariant] {
        guard library.isTextImage(entry) else { return QuantizedVariant.registry }
        return QuantizedVariant.registry.filter { $0.id == ImageLibrary.textImageVariantID }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                previewArea
            }
            .padding(.horizontal, 22)
            .padding(.top, 18)
            .padding(.bottom, 20)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) { actionBar }
        .sheet(isPresented: $showTextEditSheet) {
            TextImageSheetView(
                library: library,
                editingEntry: entry,
                onDismiss: { showTextEditSheet = false }
            )
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    // MARK: - 预览区

    private var previewArea: some View {
        LazyVGrid(
            columns: [GridItem(.adaptive(minimum: 170), spacing: 10)],
            spacing: 10
        ) {
            OriginalTile(image: library.image(for: entry, file: .processed))
            ForEach(displayVariants) { variant in
                if variant.isPlanned {
                    PlannedVariantTile(variant: variant)
                } else {
                    VariantTile(
                        variant: variant,
                        image: library.previewImage(for: entry, file: .variant(variant)),
                        isSelected: variant.id == entry.selectedVariantID,
                        isRequantizing: library.requantizingKeys.contains(
                            ImageLibrary.RequantizingKey(entryID: entry.id, variantID: variant.id)
                        ),
                        operationsDisabled: operationsDisabled,
                        select: { selectVariant(variant) },
                        regenerate: { Task { try? await library.requantize(entry, variant: variant) } }
                    )
                }
            }
        }
    }

    // MARK: - 底部操作栏

    private var actionBar: some View {
        VStack(spacing: 0) {
            Divider()
            HStack(alignment: .center, spacing: 14) {
                selectionInfo
                Spacer()
                if isRequantizingEntry {
                    ProgressView()
                        .controlSize(.small)
                }
                Button("重新量化全部") {
                    Task { try? await library.requantizeAll(entry) }
                }
                .disabled(operationsDisabled || isRequantizingEntry)

                // 任意条目都可加字/改字：文字图条目回填来源，照片条目以自身成品图为底图。
                Button("编辑文字") { showTextEditSheet = true }
                    .disabled(operationsDisabled)

                if isEncoding {
                    ProgressView()
                        .controlSize(.small)
                        .frame(width: 96)
                } else {
                    Button("发送到设备") {
                        if let selectedVariant {
                            send(selectedVariant)
                        }
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(selectedVariant == nil || operationsDisabled)
                }
            }
            .padding(.horizontal, 22)
            .padding(.vertical, 12)
        }
        .background(Color(nsColor: .windowBackgroundColor))
    }

    @ViewBuilder
    private var selectionInfo: some View {
        if let selectedVariant {
            let info = library.variantFileInfo(for: entry, variant: selectedVariant)
            (
                Text("当前选择：")
                    + Text("\(selectedVariant.name)（\(selectedVariant.subtitle)）").bold()
                    + Text(" · \(selectedVariant.summary)")
                    + Text(info.map { " · \(Self.formatSize($0.size)) · 量化于 \($0.modified.formatted(date: .omitted, time: .shortened))" } ?? "")
            )
            .font(.system(size: 12.5))
            .foregroundStyle(.secondary)
            .lineLimit(2)
            .truncationMode(.tail)
        } else {
            Text("尚未选择量化版本 —— 点击上方任意量化预览图")
                .font(.system(size: 12.5))
                .foregroundStyle(Color(nsColor: .tertiaryLabelColor))
        }
    }

    private static func formatSize(_ bytes: Int) -> String {
        String(format: "%.1f KB", Double(bytes) / 1024)
    }
}

// MARK: - 图块

/// 成品图图块：网格首格，仅展示不可选中（原图即 528×792 裁剪成品，原图文件不保留）。
private struct OriginalTile: View {
    let image: NSImage?

    var body: some View {
        PreviewImage(image: image, pixelated: false)
            .accessibilityLabel(Text("原图（裁剪成品）"))
    }
}

/// 量化预览图块：仅展示量化预览图，选中态用强调色描边与高亮表示。
/// 点击选中；右上角「重新生成」从成品图重算该变体。
private struct VariantTile: View {
    let variant: QuantizedVariant
    let image: NSImage?
    let isSelected: Bool
    let isRequantizing: Bool
    let operationsDisabled: Bool
    let select: () -> Void
    let regenerate: () -> Void

    var body: some View {
        ZStack(alignment: .topTrailing) {
            PreviewImage(image: image, pixelated: true)
            if isRequantizing {
                ProgressView()
                    .controlSize(.small)
                    .padding(10)
            } else {
                Button(action: regenerate) {
                    Image(systemName: "arrow.triangle.2.circlepath")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(Color.accentColor)
                        .padding(6)
                        .background(Circle().fill(.regularMaterial))
                }
                .buttonStyle(.borderless)
                .help("重新生成：从成品图重算「\(variant.name)」并覆盖持久化副本")
                .disabled(operationsDisabled)
                .padding(6)
            }
        }
        .overlay(
            RoundedRectangle(cornerRadius: 6)
                .stroke(
                    isSelected ? Color.accentColor : Color.primary.opacity(0.08),
                    lineWidth: isSelected ? 2.5 : 1
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 6)
                .fill(isSelected ? Color.accentColor.opacity(0.08) : .clear)
        )
        .contentShape(Rectangle())
        .onTapGesture { select() }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
        .accessibilityLabel(Text("\(variant.name) \(variant.subtitle)"))
        .accessibilityValue(Text(variant.summary))
        .accessibilityAction(.default) { select() }
        .accessibilityAction(named: Text("重新生成")) {
            if !operationsDisabled {
                regenerate()
            }
        }
    }
}

/// 规划中算法的占位图块：不可交互，不参与计算、持久化与发送。
private struct PlannedVariantTile: View {
    let variant: QuantizedVariant

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 6)
                .stroke(style: StrokeStyle(lineWidth: 1, dash: [4, 4]))
                .foregroundStyle(Color(nsColor: .tertiaryLabelColor))
            Text("该算法在后续版本提供")
                .font(.system(size: 11))
                .foregroundStyle(Color(nsColor: .tertiaryLabelColor))
        }
        .aspectRatio(528.0 / 792.0, contentMode: .fit)
    }
}

/// 预览图：量化图用最近邻放大呈现 e-paper 像素颗粒感。
private struct PreviewImage: View {
    let image: NSImage?
    let pixelated: Bool

    var body: some View {
        Group {
            if let image {
                Image(nsImage: image)
                    .resizable()
                    .interpolation(pixelated ? .none : .high)
                    .scaledToFit()
            } else {
                ZStack {
                    Color.primary.opacity(0.04)
                    Image(systemName: "photo")
                        .foregroundStyle(.secondary)
                }
            }
        }
        .aspectRatio(528.0 / 792.0, contentMode: .fit)
        .clipShape(RoundedRectangle(cornerRadius: 6))
        .overlay(
            RoundedRectangle(cornerRadius: 6)
                .stroke(Color.primary.opacity(0.08), lineWidth: 1)
        )
    }
}
