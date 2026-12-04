# Tasks

## 1. 来源模型与 sidecar 持久化

- [x] 1.1 在 `TextImageGenerator.swift` 内新增 `RGB` 与 `TextImageSource`（含 `Background` 两态 Codable：`.color` / `.entry`），现有 `render` 前景/背景参数由元组改为 `RGB` 并同步全部调用方；验证：macOS 与 iOS 构建通过、`TextImageRenderTests` 全绿
- [x] 1.2 `ImageLibrary` 新增 sidecar 读写（`textSource(for:)` / `saveTextSource(_:for:)` / `hasTextSource(_:)`，文件 `text-source.json` 原子写入）；验证：`ImageLibraryTests` 新增往返相等、损坏 JSON 返回 nil、`fontSize` nil/数值两态、`.entry` 背景往返用例通过

## 2. 渲染扩展：手动字号与图片背景

- [x] 2.1 `layout(text:fontSize:)` 手动字号必填（移除自动缩号 `bestFontSize`，下限钳制 1），超列高按既有规则截断，墨迹垂直靠上对齐；验证：`TextImageLayoutTests` 新增"手动字号 100 的 4 字文本布局与注入字号一致"用例通过
- [x] 2.2 `render` 背景参数扩展为两态：`.color` 维持现状，`.entry` 先绘制底图（恒为 528×792 量化成品，1:1）再叠加文字 mask，底图缺失回退纯色白底；验证：`TextImageRenderTests` 新增已知底图合成（像素 ∈ {底图色, 前景色}、无文字区域与底图逐像素一致）与缺失回退（输出等于白底结果）用例通过

## 3. 二次编辑库操作

- [x] 3.1 `ImageLibrary` 新增 `replaceProcessed(_:textSource:for:)`：覆盖 `processed.png` → 更新 sidecar → `requantizeAll` 重算全部变体，条目名称与持久化位置不变；验证：`ImageLibraryTests` 新增"替换后 processed 尺寸 528×792、sidecar 更新、变体数量不变"用例通过

## 4. 编辑面板 UI（macOS 与 iOS 同构）

- [x] 4.1 `TextImageSheetView`（双端）内嵌实时预览：输入/选色/字号/背景变化防抖 250ms 调用与入库相同的渲染管线，Task 代次守卫丢弃旧渲染，最近邻缩放显示；验证：双端构建通过，手动走查输入即刷新且与生成结果一致
- [x] 4.2 纯色背景色板（双端）：文字图仅提供六色调色板背景（新建与编辑一致）；验证：手动走查背景色选择与生成
- [x] 4.3 字号控件（双端）：Stepper（1…496，默认 200，无自动档），截断字数实时提示；验证：手动走查 4 字文本手动 100 的截断与自动切换
- [x] 4.4 面板编辑模式：回填全部来源字段，确认走 `replaceProcessed`（编辑）/ `add` + `saveTextSource`（新建）；验证：双端手动走查生成与重生成全流程

## 5. 详情区编辑入口（双端）

- [x] 5.1 macOS `ImageDetailView` 操作栏新增「编辑文字」（仅 `hasTextSource` 为真的条目显示，照片条目隐藏）；验证：手动走查文字图条目显示入口、照片条目不显示
- [x] 5.2 iOS 详情路径同构接入「编辑文字」入口；验证：iOS 手动走查同上

## 6. 集成验证

- [x] 6.1 macOS 与 iOS 全部单元测试通过（`xcodebuild test`）；验证：测试报告无失败用例
- [ ] 6.2 双端手动走查清单：生成 → 详情编辑文字 → 修改文本/背景/字号 → 确认后变体重算且条目元数据不变；预览像素与入库成品一致；删除被引用背景条目后二次编辑回退纯色；验证：走查记录无异常

## 7. 照片条目加字

- [x] 7.1 `Background.own` 态（Codable）+ `replaceProcessed` 首次快照 `text-base.png` 与孤儿清理豁免；验证：`ImageLibraryTests` 快照/不叠加/清理豁免用例通过
- [x] 7.2 双端面板照片模式（隐藏背景设置、底图解析快照、`.own` 回填）+ 详情入口对全部条目开放；验证：双端构建通过，手动走查照片加字与再编辑不叠加

## 8. 空文字保存与 16px 顶部留白

- [x] 8.1 编辑模式允许文字为空（`backgroundOnly` 仅背景渲染，预览与确认同管线；新建保持空文本守卫）；验证：`TextImageRenderTests` backgroundOnly 用例通过，手动走查空文字保存
- [x] 8.2 垂直安全边距 4px → 16px（顶部留白精确 16px，单列容量 784 → 760）；验证：`TextImageLayoutTests` / `TextImageRenderTests` 边距与靠上用例通过

## 9. 文字图纯色背景收敛

- [x] 9.1 双端面板移除图片背景模式（新建仅纯色、编辑文字图可更换背景色；旧 `.entry` sidecar 回退纯色白底并提示，照片加字逻辑不变）；验证：双端构建通过，手动走查新建与编辑背景色更换

## 10. 文字图仅标准量化

- [x] 10.1 生成/缺失自愈/重算按条目类型过滤 + 启动归一化（清理其余变体图、选中归一 plain）；验证：`ImageLibraryTests` 仅生成与归一化用例通过
- [x] 10.2 详情区文字图条目仅显示标准量化图块（双端）；验证：双端构建通过，手动走查文字图详情与发送

## 11. 行内续列与字号滑动条

- [x] 11.1 排版保持每行独占一列：超容量字符不显示（无续列、无截断提示），面板实时显示实际显示字数；验证：`TextImageLayoutTests` 容量显示用例通过
- [x] 11.2 字号控件改为滑动条（8…496，双端）；验证：双端构建通过，手动走查滑动调字号

## 12. 下/左贴边留白与半格显示

- [x] 12.1 下/左留白 0（上/右 16px），容量整格 + 剩余 ≥ 半格显示半字（边缘裁剪），字号上限 512；验证：`TextImageLayoutTests` 半格/容量/贴边用例与 `TextImageRenderTests` 上右边距用例通过
- [x] 12.2 靠上对齐的贴顶平移改为两遍绘制（先量测可见墨迹上界，再带偏移重绘并经画布边缘裁剪），半格字符不在画布中途截断、截断线下方无空白带；验证：`TextImageRenderTests.testHalfCellCharacterIsCutOnlyByCanvasEdge`（“兴尽悲来” 204px 末字与完整字形逐像素一致）通过

## 13. 字号刻度滑动条

- [x] 13.1 字号滑动条改为 20…500、步长 20、默认 100（双端），刻度集中到共享的 `TextImageGenerator.FontSizeScale`，回填的非刻度字号夹到范围内并吸附到最近刻度；验证：`TextImageLayoutTests` 刻度吸附与最小刻度容量用例、`TextImageRenderTests` 半格裁剪用例（含刻度值 200）通过
