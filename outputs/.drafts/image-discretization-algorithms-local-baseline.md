# 本地基底：现有实现的事实清单与本地检查

- **日期:** 2026-11-30
- **用途:** 为调研报告的"现有实现差距"一节提供可追溯的本地证据。全部内容来自读仓库源码与运行本地检查脚本，**没有修改任何项目源码**。
- **读取的文件:**
  - `macos/Services/ImageProcessor.swift`
  - `macos/Services/QuantizationAlgorithm.swift`
  - `macos/Services/LineArtQuantizer.swift`（只读了文件头与 `extract`，:1–65）
  - `macos/Services/ImageLibrary.swift`（只 grep 了变体生成相关行）
  - `macos/Models/QuantizedVariant.swift`
  - `macos/Models/ImageEditConfiguration.swift`（只读了前 40 行）
  - `macos/Tests/QuantizationAlgorithmTests.swift`
  - `.agents/skills/todoocard-skills/scripts/image_to_payload.swift`（只 grep 了调色板 / 抖动相关行）
  - `docs/payload-format.html`（只 grep 了色码表）

## 1. 现有管线（macOS / iOS App）

| 步骤 | 位置（文件:行） | 事实 |
| --- | --- | --- |
| 解码 | `ImageProcessor.swift:206-219` | 用 `CGImageSourceCreateThumbnailAtIndex` 解码，应用 EXIF 方向，最长边限制 4096 px |
| 旋转 / 裁剪 / 重采样 | `ImageProcessor.swift:345-386`（`render`）、`:411-441`（`cropGeometry`） | 按 2:3 裁剪后直接绘制到 528×792 的 8-bit RGBA `CGContext`，`interpolationQuality = .high`（具体滤波核由 Core Graphics 决定，文件内未注明），白色背景。**没有**显式的抗混叠滤波选择、锐化、色调映射或 gamma 处理 |
| 入库 | `ImageLibrary.swift:10`、`:136` | 保存全彩 `processed.png`（528×792） |
| 变体生成 | `ImageLibrary.swift:150-169` → `ImageProcessor.computeQuantized(_:algorithm:prePass:)`（`:524-642`） | 五个变体各输出一张 PNG（`QuantizedVariant.registry`：`plain` / `floyd` / `atkinson` / `ostromoukhov` / `lineart`） |
| payload 编码 | `ImageProcessor.swift:232-342`（`encodeControllerPayload`） | 把存储的变体图**再次**按 RGB 最近邻映射到六个标称色 → 4-bit 色码 `{0,1,2,3,5,6}`（码 4 未使用）→ 半字节打包 → 垂直翻转 → 转置成控制器顺序 |

## 2. `computeQuantized` 的实现细节（`ImageProcessor.swift`）

| 项目 | 位置 | 事实 |
| --- | --- | --- |
| 调色板 | `:567-574`；编码侧 `:256-263` | 标称 sRGB 值：黑 `(0,0,0)`、白 `(255,255,255)`、黄 `(255,255,0)`、红 `(255,0,0)`、蓝 `(0,0,255)`、绿 `(0,255,0)`。没有使用面板实测色度 |
| 最近邻度量 | `:588-599` | gamma 编码 8-bit RGB 上的欧氏距离平方，严格小于比较，按调色板顺序先到先得 |
| 误差计算 | `:607-609` | 误差 = 工作缓冲值 − 选中调色板值，逐通道（R/G/B 独立扩散） |
| 工作缓冲 | `:558-565`、`:691-707` | `Float` 数组，扩散累加时**没有**钳位到 `[0,255]` |
| 扫描顺序 | `:577-582` | Floyd–Steinberg 与 Atkinson 逐行从左到右；Ostromoukhov 奇数行反向（蛇形） |
| Floyd–Steinberg 核 | `:659-664` | 右 7/16、左下 3/16、下 5/16、右下 1/16 |
| Atkinson 核 | `:665-673` | 六个邻居各 1/8（`(x+1,y)`、`(x+2,y)`、`(x-1,y+1)`、`(x,y+1)`、`(x+1,y+1)`、`(x,y+2)`），合计传播 3/4 误差 |
| Ostromoukhov 核 | `:674-688` | 按表取 `(d1,d2,d3)`，归一化后分给 `(x+dir,y)`、`(x-dir,y+1)`、`(x,y+1)` |
| **Ostromoukhov 系数索引** | 调用侧 `:606-620`，计算处 `:676-678` | 传入 `diffuseError` 的 `red/green/blue` 是**误差**（`:607-609` 定义为 `源值 − 调色板值`），`:676` 用它们计算 `luma`，`:677` 取 `Int((clamp(luma,0,255)/255*255).rounded())` 作为索引。即：**索引是误差亮度的钳位取整值，而不是像素亮度**。注释（`:675` 与 `QuantizationAlgorithm.swift:12`）写的是"按亮度查表" |

## 3. `lineart` 变体（`LineArtQuantizer.swift`）

来源：文件头注释（`:4-14`）与 `extract`（`:43-61`）。

1. 双边滤波平滑：窗口半径 4，颜色 σ = 40（`:26-30`）。
2. 边缘检测：Sobel 梯度 + 非极大值抑制 + 双阈值滞后连接；高阈值 = 最大梯度幅值 × 0.15，低阈值 = 高阈值 × 0.4（`:31-35`）。
3. 形态学：闭运算 1 次 + 膨胀 1 次，目标是线宽 ≥ 2 px（`:36-39`、`:52-58`）。
4. 非边缘掩膜连通域标记 → 区域逐通道中位色平涂 → 线稿像素置黑（`:60`；文件头 `:8`）。
5. 填充调色板排除黑色，只有白 / 黄 / 红 / 蓝 / 绿五色（`:16-23`）。
6. 最终量化用 `algorithm: .none`，即最近邻、无抖动（`QuantizedVariant.swift:73-82`）。

其余函数（`bilateralSmooth`、`edgeMask`、`flatFillAndComposite` 等，`:112-448`）本次没有逐行读。

## 4. 其他相关事实

- CLI 转换器 `.agents/skills/todoocard-skills/scripts/image_to_payload.swift` 是另一套独立实现：`nativePalette`（`:45`）、`interpolationQuality = .high`（`:113`）、最近邻比较（`:119-121`）、日志写明 "six-color Floyd-Steinberg dithering"（`:316`）。没有逐行读。
- 单元测试 `macos/Tests/QuantizationAlgorithmTests.swift` 覆盖：输出只含调色板色（`:43-53`）、纯黑纯白不变（`:55-67`）、中灰抖出黑白混合（`:69-81`）、确定性（`:83-90`）、系数表不变量（256 行、非负、和一致、首尾行相同，`:92-106`）、Atkinson 权重算术（`:108-112`）。**没有**任何测试检查系数表的索引来源。
- `docs/payload-format.html:200-224` 的色码表与 `encodeControllerPayload` 一致：`0x0` 黑、`0x1` 白、`0x2` 黄、`0x3` 红、`0x4`（空白占位）、`0x5` 蓝、`0x6` 绿。
- 设计约束（由编码方式推出的 inference）：因为 payload 编码器用 RGB 最近邻把变体图重新映射到六个**标称** RGB，所以任何量化算法的输出 PNG 必须只含这六个标称 RGB 值，否则发送前会被二次改色。

## 5. 本地检查：Ostromoukhov 系数索引实际用到哪些行

- **脚本:** `outputs/.drafts/image-discretization-algorithms-local-checks/simulate_ostromoukhov_index.py`
- **日志:** `outputs/.drafts/image-discretization-algorithms-local-checks/simulate_ostromoukhov_index.log`
- **做法:** 纯 Python 标准库按 `ImageProcessor.swift` 的 `.ostromoukhov` 路径逐句复现，系数表直接从 `QuantizationAlgorithm.swift` 解析（256 行）。对每张图跑两种索引方式：`as_is`（误差亮度，即现有代码）与 `intent`（当前像素亮度，即注释所述意图），统计用到的系数行分布，并比较两者选色不同的像素比例。
- **真实图像:** `docs/logo.jpeg`（1024×1024）与 `docs/screenshot.png`（995×706），用 `sips` 居中裁成 2:3 并重采样到 528×792 后转 BMP。**这一步的重采样用的是 `sips`，不是 App 里的 Core Graphics**，所以只代表"真实内容上的大致分布"，不是 App 输出的逐像素复现。
- **复现命令:** `python3 -I outputs/.drafts/image-discretization-algorithms-local-checks/simulate_ostromoukhov_index.py <repo_root> <bmp...>`

| 输入 | `as_is` 用到的不同系数行 | 落到第 0 行的比例 `as_is` | 落到第 0 行的比例 `intent` | 选色不同的像素比例 |
| --- | --- | --- | --- | --- |
| 合成横向灰阶渐变 256×64 | 128 / 256 | 51.10% | 2.13% | 33.09% |
| 合成纯灰 128，64×64 | 100 / 256 | 50.00% | 0.00% | 48.46% |
| 合成二维灰阶渐变 256×256 | 128 / 256 | 51.17% | 1.61% | 41.72% |
| `logo.jpeg` 裁剪重采样后 528×792 | 256 / 256 | 46.65% | 0.66% | 44.01% |
| `screenshot.png` 裁剪重采样后 528×792 | 256 / 256 | 61.33% | 4.52% | 22.61% |

`intent` 模式用到的不同系数行数依次为：256、199、256、256、256。

**读法（inference）:** 量化误差在一半左右的像素上为负，其亮度被钳到 0，于是这些像素全部使用第 0 行 `(13,0,5)/18`。这意味着现有 Ostromoukhov 变体的"按亮度自适应"在约一半像素上没有生效，实际效果介于 Ostromoukhov 与一个固定核之间。

**局限:**

- 这是 Python 复现，不是运行 Swift 代码或 App 的测试目标；Swift 用 `Float`、脚本用双精度，个别临界取整可能有差异，但"约一半像素落在第 0 行"的量级不受影响。
- `intent` 模式是我对注释"按当前亮度查表"的理解（用扩散修正后的当前像素值）。论文原本按输入灰度值选系数，具体定义以 T1 的论文调研为准。
- 没有评估哪种模式的视觉效果更好，只说明现有行为与注释 / 论文意图不一致。
