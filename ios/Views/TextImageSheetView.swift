import SwiftUI

/// 文字生图面板：多行文本 + 背景/前景六色板 → 生成 528×792
/// 仅含两种调色板色的成品图，经既有入库流程加入图片库。
struct TextImageSheetView: View {
    @ObservedObject var library: ImageLibrary
    let onDismiss: () -> Void

    @State private var text = ""
    @State private var backgroundIndex = 1 // 白
    @State private var foregroundIndex = 0 // 黑
    @State private var isGenerating = false
    @State private var errorMessage: String?

    private let colorNames = ["黑", "白", "黄", "红", "蓝", "绿"]

    private var backgroundColor: (r: UInt8, g: UInt8, b: UInt8) {
        let color = Palette.sixColors[backgroundIndex]
        return (color.r, color.g, color.b)
    }

    private var foregroundColor: (r: UInt8, g: UInt8, b: UInt8) {
        let color = Palette.sixColors[foregroundIndex]
        return (color.r, color.g, color.b)
    }

    private var layout: TextImageGenerator.Layout {
        TextImageGenerator.layout(text: text)
    }

    private var canGenerate: Bool {
        !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && backgroundIndex != foregroundIndex
            && !isGenerating
    }

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 14) {
                TextEditor(text: $text)
                    .font(.system(size: 16))
                    .frame(height: 140)
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(Color.primary.opacity(0.12), lineWidth: 1)
                    )

                swatchRow(title: "背景色", selectedIndex: backgroundIndex) { backgroundIndex = $0 }
                swatchRow(title: "前景色", selectedIndex: foregroundIndex) { foregroundIndex = $0 }

                statusLine

                if let errorMessage {
                    Text(errorMessage)
                        .font(.system(size: 12))
                        .foregroundStyle(.red)
                }

                Spacer(minLength: 0)

                Button {
                    generate()
                } label: {
                    Text(isGenerating ? "生成中…" : "生成并入库")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .disabled(!canGenerate)
            }
            .padding(16)
            .navigationTitle("生文字图")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { onDismiss() }
                }
            }
        }
    }

    @ViewBuilder
    private var statusLine: some View {
        if backgroundIndex == foregroundIndex {
            Label("背景色与前景色必须不同", systemImage: "exclamationmark.triangle")
                .font(.system(size: 12))
                .foregroundStyle(.orange)
        } else if text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            Text("输入文字后可生成（支持换行，竖排从右向左）")
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
        } else {
            let layout = layout
            Group {
                if layout.truncatedCount > 0 {
                    Text("字号 \(layout.fontSize) · 内容超出画布，已按 16 号截断 \(layout.truncatedCount) 字")
                        .foregroundStyle(.orange)
                } else {
                    Text("字号 \(layout.fontSize) · 共 \(layout.cells.count) 字")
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

    private func generate() {
        isGenerating = true
        errorMessage = nil
        let foreground = foregroundColor
        let background = backgroundColor
        Task {
            do {
                let image = try TextImageGenerator.render(
                    text: text, foreground: foreground, background: background
                )
                let name = "文字图·\(Date.now.formatted(date: .abbreviated, time: .standard))"
                try await library.add(
                    displayName: name,
                    processedCGImage: image,
                    configuration: .todooCard528x792
                )
                onDismiss()
            } catch {
                errorMessage = error.localizedDescription
                isGenerating = false
            }
        }
    }
}
