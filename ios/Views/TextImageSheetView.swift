import SwiftUI

/// 文字生图面板：多行文本 + 纯色背景/前景色板 + 手动字号 +
/// 实时预览（防抖 250ms，与入库同一渲染管线）。确认后生成 528×792 成品图：
/// 新建经既有入库流程加入图片库；编辑模式覆盖原条目并重算全部量化变体。
struct TextImageSheetView: View {
    @ObservedObject var library: ImageLibrary
    /// 非空 = 二次编辑模式（回填来源，确认后覆盖该条目）；nil = 新建模式。
    let editingEntry: LibraryImage?
    let onDismiss: () -> Void

    init(
        library: ImageLibrary,
        editingEntry: LibraryImage? = nil,
        onDismiss: @escaping () -> Void
    ) {
        self.library = library
        self.editingEntry = editingEntry
        self.onDismiss = onDismiss
        guard let entry = editingEntry else { return }
        guard let source = library.textSource(for: entry) else {
            // 照片条目首次加字：底图为自身成品图，背景不可更换。
            _isPhotoBase = State(initialValue: true)
            return
        }
        // 编辑模式：回填全部来源字段。
        _text = State(initialValue: source.text)
        _foregroundIndex = State(initialValue: Self.paletteIndex(of: source.foreground) ?? 0)
        _fontSize = State(initialValue: TextImageGenerator.FontSizeScale.backfilled(source.fontSize))
        switch source.background {
        case .own:
            _isPhotoBase = State(initialValue: true)
        case .color(let color):
            _backgroundIndex = State(initialValue: Self.paletteIndex(of: color) ?? 1)
        case .entry:
            // 旧版图片背景已下线：回退纯色白底并提示（可在色板改选背景色）。
            _backgroundIndex = State(initialValue: 1)
            _backgroundFallbackMessage = State(initialValue: true)
        }
    }

    @State private var text = ""
    @State private var backgroundIndex = 1 // 白
    @State private var foregroundIndex = 0 // 黑
    @State private var isPhotoBase = false
    @State private var fontSize = TextImageGenerator.FontSizeScale.default
    @State private var backgroundFallbackMessage = false
    @State private var isGenerating = false
    @State private var errorMessage: String?
    @State private var previewImage: UIImage?
    /// 文本编辑焦点：收起键盘用（键盘工具栏按钮 / 点预览区）。
    @FocusState private var isTextFocused: Bool

    private let colorNames = ["黑", "白", "黄", "红", "蓝", "绿"]

    private var backgroundRGB: RGB {
        let color = Palette.sixColors[backgroundIndex]
        return RGB(r: color.r, g: color.g, b: color.b)
    }

    private var foregroundRGB: RGB {
        let color = Palette.sixColors[foregroundIndex]
        return RGB(r: color.r, g: color.g, b: color.b)
    }

    private static func paletteIndex(of color: RGB) -> Int? {
        Palette.sixColors.firstIndex { $0.r == color.r && $0.g == color.g && $0.b == color.b }
    }

    /// 当前背景解析（预览与生成共用同一管线）：文字图为纯色色板色；
    /// 照片加字底图恒为原始成品图快照（text-base.png），首次确认前尚无快照。
    private var resolvedBackground: (
        state: TextImageSource.Background,
        entryImage: CGImage?,
        color: RGB
    ) {
        if isPhotoBase, let entry = editingEntry {
            // 照片加字：底图恒为原始成品图快照（text-base.png），首次确认前尚无快照。
            let base = library.image(for: entry, file: .textBase)
                ?? library.image(for: entry, file: .processed)
            if let image = base, let cgImage = PlatformImageIO.cgImage(from: image) {
                return (.entry(id: entry.id), cgImage, RGB(r: 255, g: 255, b: 255))
            }
        }
        return (.color(backgroundRGB), nil, backgroundRGB)
    }

    /// 当前面板配置对应的来源（确认时持久化）。
    private var currentSource: TextImageSource {
        let background: TextImageSource.Background = isPhotoBase ? .own : .color(backgroundRGB)
        return TextImageSource(
            text: text,
            foreground: foregroundRGB,
            background: background,
            fontSize: fontSize
        )
    }

    private var canGenerate: Bool {
        guard !isGenerating else { return false }
        if editingEntry == nil {
            // 新建模式仍要求非空文字（空文本守卫）；编辑模式允许空文字仅保存配置。
            guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return false }
        }
        return isPhotoBase || backgroundIndex != foregroundIndex
    }

    /// 预览任务的输入指纹：任一输入变化即重新防抖渲染。
    private var previewKey: String {
        "\(text)|\(foregroundIndex)|\(backgroundIndex)|\(fontSize)"
    }

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 14) {
                ScrollView(.vertical, showsIndicators: true) {
                    VStack(alignment: .leading, spacing: 14) {
                        previewSection
                            .onTapGesture { isTextFocused = false }
                        TextEditor(text: $text)
                            .focused($isTextFocused)
                            .font(.system(size: 16))
                            .frame(height: 120)
                            .overlay(
                                RoundedRectangle(cornerRadius: 8)
                                    .stroke(Color.primary.opacity(0.12), lineWidth: 1)
                            )
                        if !isPhotoBase {
                            swatchRow(title: "背景色", selectedIndex: backgroundIndex) { backgroundIndex = $0 }
                        }
                        swatchRow(title: "前景色", selectedIndex: foregroundIndex) { foregroundIndex = $0 }
                        fontSizeRow
                        statusLine
                        if let errorMessage {
                            Text(errorMessage)
                                .font(.system(size: 12))
                                .foregroundStyle(.red)
                        }
                    }
                }
                .scrollDismissesKeyboard(.interactively)

                Button {
                    confirmGenerate()
                } label: {
                    Text(generateButtonTitle)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .disabled(!canGenerate)
            }
            .padding(16)
            .navigationTitle(editingEntry == nil ? "生文字图" : "编辑文字图")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { onDismiss() }
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("收起键盘") { isTextFocused = false }
                }
            }
            .task(id: previewKey) { refreshPreview() }
        }
    }

    private var generateButtonTitle: String {
        if isGenerating { return "处理中…" }
        return editingEntry == nil ? "生成并入库" : "保存并重新生成"
    }

    // MARK: - 预览

    private var previewSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("预览（即最终入库像素）")
                .font(.system(size: 13))
            Group {
                if let previewImage {
                    Image(uiImage: previewImage)
                        .resizable()
                        .interpolation(.none)
                        .scaledToFit()
                } else {
                    ZStack {
                        Color.primary.opacity(0.04)
                        Image(systemName: "photo")
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .frame(width: 200, height: 300)
            .clipShape(RoundedRectangle(cornerRadius: 6))
            .overlay(
                RoundedRectangle(cornerRadius: 6)
                    .stroke(Color.primary.opacity(0.08), lineWidth: 1)
            )
        }
    }

    /// 防抖 250ms 后调用与"生成并入库"完全相同的渲染管线；
    /// 输入变化触发新任务时旧任务被取消，防止旧结果覆盖新预览。
    private func refreshPreview() {
        if editingEntry == nil,
           text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            previewImage = nil
            return
        }
        Task {
            do {
                try await Task.sleep(for: .milliseconds(250))
            } catch {
                return // 任务已被取消（输入又变化了）
            }
            let inputText = text
            let fontSize = self.fontSize
            let foreground = foregroundRGB
            let background = resolvedBackground
            let isEdit = editingEntry != nil
            let cgImage: CGImage? = await Task.detached(priority: .userInitiated) {
                if inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    return isEdit
                        ? try? TextImageGenerator.backgroundOnly(
                            background: background.state,
                            backgroundEntryImage: background.entryImage,
                            backgroundColor: background.color)
                        : nil
                }
                return try? TextImageGenerator.render(
                    text: inputText,
                    fontSize: fontSize,
                    foreground: foreground,
                    background: background.state,
                    backgroundEntryImage: background.entryImage,
                    backgroundColor: background.color
                )
            }.value
            guard !Task.isCancelled, let cgImage else { return }
            previewImage = PlatformImageIO.image(from: cgImage)
        }
    }

    // MARK: - 字号

    private var fontSizeRow: some View {
        HStack(spacing: 10) {
            Text("字号")
                .font(.system(size: 13))
                .frame(width: 52, alignment: .leading)
            // 刻度滑动条（20…500，步长 20）：取值恒落在刻度上。
            let scale = TextImageGenerator.FontSizeScale.self
            Slider(
                value: Binding(
                    get: { Double(fontSize) },
                    set: { fontSize = Int($0.rounded()) }
                ),
                in: Double(scale.minimum)...Double(scale.maximum),
                step: Double(scale.step)
            )
            Text("\(fontSize) px")
                .font(.system(size: 13))
                .monospacedDigit()
                .frame(width: 48, alignment: .trailing)
            Spacer(minLength: 0)
        }
    }

    @ViewBuilder
    private var statusLine: some View {
        if backgroundFallbackMessage {
            Label("旧版图片背景已下线，已回退纯色背景", systemImage: "exclamationmark.triangle")
                .font(.system(size: 12))
                .foregroundStyle(.orange)
        }
        if !isPhotoBase && backgroundIndex == foregroundIndex {
            Label("背景色与前景色必须不同", systemImage: "exclamationmark.triangle")
                .font(.system(size: 12))
                .foregroundStyle(.orange)
        } else if text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            Text(editingEntry == nil
                ? "输入文字后可生成（支持换行，竖排从右向左）"
                : "文字为空：确认将仅保存配置（照片条目恢复无字底图）")
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
        } else {
            let layout = TextImageGenerator.layout(text: text, fontSize: fontSize)
            Group {
                let total = text.filter { $0 != "\n" }.count
                if layout.truncatedCount > 0 {
                    Text("字号 \(layout.fontSize) · 显示 \(layout.cells.count) / 共 \(total) 字")
                } else {
                    Text("字号 \(layout.fontSize) · 显示 \(layout.cells.count) 字")
                }
            }
            .font(.system(size: 12))
            .foregroundStyle(.secondary)
        }
    }

    private func swatchRow(title: String, selectedIndex: Int, onSelect: @escaping (Int) -> Void) -> some View {
        HStack(spacing: 10) {
            Text(title)
                .font(.system(size: 13))
                .frame(width: 52, alignment: .leading)
            ForEach(Palette.sixColors.indices, id: \.self) { index in
                let color = Palette.sixColors[index]
                Circle()
                    .fill(Color(red: Double(color.r) / 255, green: Double(color.g) / 255, blue: Double(color.b) / 255))
                    .frame(width: 26, height: 26)
                    .overlay(
                        Circle().stroke(
                            index == selectedIndex ? Color.accentColor : Color.primary.opacity(0.15),
                            lineWidth: index == selectedIndex ? 2.5 : 1
                        )
                    )
                    .accessibilityLabel(Text(colorNames[index]))
                    .accessibilityAddTraits(index == selectedIndex ? [.isButton, .isSelected] : .isButton)
                    .onTapGesture { onSelect(index) }
                if index == selectedIndex {
                    Text(colorNames[index])
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: 0)
        }
    }

    // MARK: - 确认

    /// 确认：与预览同一渲染管线生成成品；新建入库 + 写来源 sidecar，
    /// 编辑模式覆盖原条目成品图并重算全部量化变体。
    private func confirmGenerate() {
        isGenerating = true
        errorMessage = nil
        let source = currentSource
        let background = resolvedBackground
        let fontSize = self.fontSize
        let foreground = foregroundRGB
        let inputText = text
        let entry = editingEntry
        let isEmpty = inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        Task {
            do {
                let image = try isEmpty
                    ? TextImageGenerator.backgroundOnly(
                        background: background.state,
                        backgroundEntryImage: background.entryImage,
                        backgroundColor: background.color
                    )
                    : TextImageGenerator.render(
                        text: inputText,
                        fontSize: fontSize,
                    foreground: foreground,
                        background: background.state,
                        backgroundEntryImage: background.entryImage,
                        backgroundColor: background.color
                    )
                if let entry {
                    try await library.replaceProcessed(image, textSource: source, for: entry)
                } else {
                    let name = "文字图·\(Date.now.formatted(date: .abbreviated, time: .standard))"
                    let newEntry = try await library.add(
                        displayName: name,
                        processedCGImage: image,
                        configuration: .todooCard528x792
                    )
                    library.saveTextSource(source, for: newEntry)
                }
                onDismiss()
            } catch {
                errorMessage = error.localizedDescription
                isGenerating = false
            }
        }
    }
}
