import SwiftUI

/// 待发送到设备的一次传输任务（驱动 `.sheet(item:)` 呈现进度弹窗）。
private struct PendingTransfer: Identifiable {
    let id = UUID()
    let payload: Data
    let deviceID: UUID
}

/// 详情页：成品图卡片 + 量化预览图网格（平铺、垂直滚动）+ 底部操作栏。
/// 预览图由 `QuantizedVariant.registry` 数据驱动，点击预览图选中要发送的版本；
/// 变体名称与简介不在图块上展示，选中后显示在底部操作栏。
struct ImageDetailView: View {
    let entryID: UUID
    @ObservedObject var library: ImageLibrary
    @ObservedObject var processor: ImageProcessor
    @ObservedObject var transferService: TodooCardTransferService

    @AppStorage("defaultTodooCardDeviceID") private var defaultDeviceID = ""
    @State private var pendingTransfer: PendingTransfer?
    @State private var encodingEntryID: UUID?
    @State private var showTextEditSheet = false

    private var entry: LibraryImage? {
        library.entries.first { $0.id == entryID }
    }

    private var selectedVariant: QuantizedVariant? {
        entry?.selectedVariantID.flatMap(QuantizedVariant.implementedVariant(withID:))
    }

    /// 传输/编码任一进行中（防并发禁用）。
    private var operationsDisabled: Bool {
        pendingTransfer != nil || transferService.isTransferActive || encodingEntryID != nil
    }

    /// 该条目任一变体重算中。
    private var isRequantizingEntry: Bool {
        library.requantizingKeys.contains { $0.entryID == entryID }
    }

    var body: some View {
        Group {
            if let entry {
                content(for: entry)
            } else {
                ContentUnavailableView("条目不存在", systemImage: "photo")
            }
        }
        .navigationTitle(entry?.displayName ?? "详情")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $pendingTransfer) { transfer in
            TransferProgressSheet(
                transferService: transferService,
                controllerPayload: transfer.payload,
                deviceID: transfer.deviceID
            )
        }
        .sheet(isPresented: $showTextEditSheet) {
            if let entry {
                TextImageSheetView(
                    library: library,
                    editingEntry: entry,
                    onDismiss: { showTextEditSheet = false }
                )
            }
        }
    }

    private func content(for entry: LibraryImage) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                previewArea(entry)
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .padding(.bottom, 20)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) { actionBar(entry) }
    }

    // MARK: - 预览区

    private func previewArea(_ entry: LibraryImage) -> some View {
        // 文字图条目仅显示标准量化变体（其余算法对纯两色图无意义）。
        let variants = library.isTextImage(entry)
            ? QuantizedVariant.registry.filter { $0.id == ImageLibrary.textImageVariantID }
            : QuantizedVariant.registry
        return LazyVGrid(
            columns: [GridItem(.adaptive(minimum: 108), spacing: 8)],
            spacing: 8
        ) {
            OriginalTile(image: library.image(for: entry, file: .processed))
            ForEach(variants) { variant in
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
                        select: {
                            library.selectVariant(variant, for: entry)
                        },
                        regenerate: {
                            Task { try? await library.requantize(entry, variant: variant) }
                        }
                    )
                }
            }
        }
        .accessibilityIdentifier("variantsGrid")
    }

    // MARK: - 底部操作栏

    private func actionBar(_ entry: LibraryImage) -> some View {
        VStack(spacing: 0) {
            Divider()
            VStack(alignment: .leading, spacing: 10) {
                selectionInfo(entry)
                HStack(spacing: 12) {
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

                    Spacer()

                    if encodingEntryID != nil {
                        ProgressView()
                            .controlSize(.small)
                    } else {
                        Button("发送到设备") {
                            if let selectedVariant {
                                send(entry, variant: selectedVariant)
                            }
                        }
                        .buttonStyle(.borderedProminent)
                        .disabled(selectedVariant == nil || operationsDisabled)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
        }
        .background(.bar)
    }

    @ViewBuilder
    private func selectionInfo(_ entry: LibraryImage) -> some View {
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
        } else {
            Text("尚未选择量化版本 —— 点击上方任意量化预览图")
                .font(.system(size: 12.5))
                .foregroundStyle(.tertiary)
        }
    }

    private static func formatSize(_ bytes: Int) -> String {
        String(format: "%.1f KB", Double(bytes) / 1024)
    }

    // MARK: - 发送

    private func send(_ entry: LibraryImage, variant: QuantizedVariant) {
        guard !operationsDisabled else { return }
        guard let deviceID = UUID(uuidString: defaultDeviceID) else {
            processor.setErrorMessage("默认设备 ID 无效，请到“设备”页重新设置默认设备。")
            return
        }
        encodingEntryID = entry.id
        Task {
            defer { encodingEntryID = nil }
            do {
                guard let image = library.image(for: entry, file: .variant(variant)) else {
                    processor.setErrorMessage("量化图缺失且自动补建失败，请尝试“重新量化”。")
                    return
                }
                let payload = try await processor.makeControllerPayload(for: image)
                pendingTransfer = PendingTransfer(payload: payload, deviceID: deviceID)
            } catch {
                processor.setErrorMessage(error.localizedDescription)
            }
        }
    }
}

// MARK: - 图块

/// 成品图图块：网格首格，仅展示不可选中（原图即 528×792 裁剪成品，原图文件不保留）。
private struct OriginalTile: View {
    let image: PlatformImage?

    var body: some View {
        PreviewImage(image: image, pixelated: false)
            .accessibilityLabel("原图（裁剪成品）")
    }
}

/// 量化预览图块：仅展示量化预览图，选中态用强调色描边与高亮表示。
/// 点击选中；右上角「重新生成」从成品图重算该变体。
private struct VariantTile: View {
    let variant: QuantizedVariant
    let image: PlatformImage?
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
                .accessibilityLabel("重新生成 \(variant.name)")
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
        .accessibilityLabel("\(variant.name) \(variant.subtitle)")
        .accessibilityValue(variant.summary)
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }
}

/// 规划中算法的占位图块：不可交互，不参与计算、持久化与发送。
private struct PlannedVariantTile: View {
    let variant: QuantizedVariant

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 6)
                .stroke(style: StrokeStyle(lineWidth: 1, dash: [4, 4]))
                .foregroundStyle(Color(.tertiaryLabel))
            Text("该算法在后续版本提供")
                .font(.system(size: 11))
                .multilineTextAlignment(.center)
                .foregroundStyle(Color(.tertiaryLabel))
        }
        .aspectRatio(528.0 / 792.0, contentMode: .fit)
    }
}

/// 卡片内的预览图：量化图用最近邻放大呈现 e-paper 像素颗粒感。
private struct PreviewImage: View {
    let image: PlatformImage?
    let pixelated: Bool

    var body: some View {
        Group {
            if let image {
                Image(uiImage: image)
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
