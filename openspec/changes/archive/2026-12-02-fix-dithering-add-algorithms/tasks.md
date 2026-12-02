# Tasks

实现约定（适用于全部任务）：

- 常数、公式、Swift 骨架与期望值都在 `design.md`：附录 A 是常量与期望值，附录 B 是 Swift 骨架。照抄，不要另行推导，不要"顺手优化"公式、取整或比较规则。实现结果与期望不一致时，先怀疑实现。
- 不新增源文件；不改 `manifest.json` 的格式；不改存量变体的 id 与文件名；不动传输、裁剪、设备页与详情区布局。
- macOS 测试命令：`xcodebuild -project macos/TodooCardMacApp.xcodeproj -scheme TodooCardMacApp -destination 'platform=macOS' test`（下称"macOS 全量测试"）。
- 新增的单元测试写进现有的三个测试文件：`macos/Tests/QuantizationAlgorithmTests.swift`（算法）、`macos/Tests/QuantizedVariantTests.swift`（注册表）、`macos/Tests/ImageLibraryTests.swift`（持久化）。
- 每个任务完成后，macOS 全量测试都应当是全绿的；任务顺序就是按这个要求排的。

## 1. 基础类型与色彩数学

- [x] 1.1 在 `macos/Services/QuantizationAlgorithm.swift` 按 design.md 附录 B.1 追加 `ErrorDiffusionKernel`、`Palette`、`ColorMetric`、`ToneMapping`、`QuantizationOptions` 五个类型（声明与注释逐字照抄）；本任务先不加新的枚举 case；验证：`xcodebuild -project macos/TodooCardMacApp.xcodeproj -scheme TodooCardMacApp -destination 'platform=macOS' build` 成功
- [x] 1.2 在 `macos/Models/QuantizedVariant.swift` 给 `QuantizedVariant` 追加 `options`、`revision` 两个属性与 `static let quantizerRevision = 2`，并把现有的初始化写法换成附录 B.1 里带默认值的 `init`；注册表里 5 条既有条目一个字都不改；验证：`QuantizedVariantTests` 不改断言直接通过
- [x] 1.3 在 `QuantizationAlgorithm.swift` 追加 `enum ColorMath`（附录 B.3，以及 B.4 里的 `toneMap`；常数以附录 A.2 为准）；在 `QuantizationAlgorithmTests.swift` 新增四条用例——`testLinearizeValues`（0 → 0、0.04045 → 0.00313080、0.5 → 0.21404114、1 → 1，容差 1e-8）、`testColorMathVectors`（附录 A.2 验证值表 7 行的 CIELAB 与 Oklab，容差 1e-4）、`testLabRoundTripReturnsSameBytes`（六个调色板色与 (128,128,128)、(200,120,60) 做 sRGB → Lab → sRGB 往返后得到相同字节）、`testToneMappingVectors`（附录 A.3 的 12 行输入输出逐项相等）；验证：四条用例通过，macOS 全量测试全绿

## 2. Yliluoma 有序抖动（纯函数部分）

- [x] 2.1 在 `QuantizationAlgorithm.swift` 追加 `enum YliluomaDither`（附录 B.5，Bayer 矩阵以附录 A.6 为准）；在 `QuantizationAlgorithmTests.swift` 新增三条用例——`testYliluomaThresholdMatrixIsPermutation`（`bayer8` 的 64 个值恰好是 0...63 各一次）、`testYliluomaPlans`（附录 A.6 表中 9 个输入的颜色对下标与比例，容差 1e-6）、`testYliluomaQuantizeMidGray`（对 8×8 的纯灰 (128,128,128) 调用 `YliluomaDither.quantize`，断言下标为 1 的有 33 个、为 0 的有 31 个，且按行拼成的字母网格与附录 A.6 的网格一致）；验证：三条用例通过，macOS 全量测试全绿

## 3. 量化主循环：新核、蛇形扫描与 Ostromoukhov 修正

- [x] 3.1 给 `QuantizationAlgorithm` 追加 7 个 case（`jarvisJudiceNinke`、`stucki`、`burkes`、`sierra`、`sierraTwoRow`、`sierraLite`、`yliluoma`）与 `fixedKernel` 计算属性（8 张核表逐字照抄附录 B.1）；`ImageProcessor.swift` 里原来的 `switch algorithm` 会因 case 不全而编译失败，在每个报错的 `switch` 里补 `default: break`（3.3 会整体删掉旧实现）；在 `QuantizationAlgorithmTests.swift` 新增 `testErrorDiffusionKernelWeights`，断言 8 张核的权重之和与分母依次为 (16, 16)、(6, 8)、(48, 48)、(42, 42)、(32, 32)、(32, 32)、(16, 16)、(4, 4)；验证：构建通过，用例通过，macOS 全量测试全绿
- [x] 3.2 在 `QuantizationAlgorithm.swift` 追加 `ostromoukhovCoefficientIndex(r:g:b:)`（附录 B.1）；在 `QuantizationAlgorithmTests.swift` 新增 `testOstromoukhovCoefficientIndex`：对 (0, 0, 0)、(128, 128, 128)、(128, 0, 0)、(200, 200, 200)、(255, 255, 255)、(300, 300, 300)、(−10, −10, −10) 断言索引依次为 0、128、38、200、255、255、0；验证：用例通过，macOS 全量测试全绿
- [x] 3.3 按附录 B.2 重写 `ImageProcessor.computeQuantized`：增加 `options: QuantizationOptions = .standard` 参数；用 `quantizeWithErrorDiffusion` 与 `nearestPaletteIndex` 取代原来的逐像素循环、`diffuseError`、`addError`（把这三处旧实现删掉）；Ostromoukhov 分支用 `ostromoukhovCoefficientIndex(r:g:b:)` 以**当前像素的工作值**取索引，不再用误差；`algorithm == .yliluoma` 时调用 `YliluomaDither.quantize`；色调映射前置的调用先留到 4.4（本任务不写第 2 步）；在 `macos/Services/ImageLibrary.swift` 的 `computeVariant` 里把 `options: variant.options` 传给 `computeQuantized`；验证：构建通过，`QuantizationAlgorithmTests`、`LineArtQuantizerTests`、`ImageLibraryTests` 不改断言全部通过（遍历 `allCases` 的三条用例此时已覆盖全部 11 个 case）
- [x] 3.4 在 `QuantizationAlgorithmTests.swift` 追加附录 B.7 的两个测试辅助函数 `makeCGImage(width:height:pixels:)` 与 `letters(_:)`；新增 `testErrorDiffusionMidGrayGrids`：对 8×4 的纯灰 (128,128,128)，断言 Floyd–Steinberg、Atkinson、Jarvis–Judice–Ninke、Sierra、Stucki、Burkes 的输出字母网格与附录 A.5 的对应网格一致（Sierra、Stucki、Burkes 三者相同）；并把 `testMidGrayDithersToBlackAndWhiteMix` 里列举的算法扩成 6 个新核加 `.yliluoma`；验证：macOS 全量测试全绿
- [x] 3.5 在 `QuantizationAlgorithmTests.swift` 新增 `testSerpentineScanMirrorsKernel`：构造附录 A.5 的判别图（8×3，第 1 行左侧 4 个像素 (64,64,64)、右侧 4 个 (192,192,192)，其余 (128,128,128)），默认选项下 Floyd–Steinberg 的第 2 行为 `WWBWBBBW`；用 `QuantizationOptions(serpentine: false)` 时第 2 行为 `WBWWBBWB`；验证：用例通过
- [x] 3.6 在 `QuantizationAlgorithmTests.swift` 新增 `testOstromoukhovFixedOutputOnDarkGray`：对 8×4 的纯灰 (64,64,64)，断言输出网格等于附录 A.4「修正后」的 4 行，且不等于「修正前」的 4 行；验证：用例通过，macOS 全量测试全绿

## 4. 量化选项落地

- [x] 4.1 在 `QuantizationAlgorithmTests.swift` 新增 `testNearestColourPerMetric`：对附录 A.7 的 7 个输入颜色各构造 1×1 的图，用 `.none` 算法分别以 `QuantizationOptions(metric: .rgb)`、`.oklab`、`.lab76` 量化，断言输出字母与表中三列一致；验证：用例通过
- [x] 4.2 在 `QuantizationAlgorithmTests.swift` 新增 `testMetricChangesErrorDiffusionOutput`：对 8×4 的纯色 (128,64,32) 用 Floyd–Steinberg，分别在 `.rgb`、`.oklab`、`.lab76` 下量化，断言三张网格与附录 A.5 的三列一致；验证：用例通过
- [x] 4.3 在 `QuantizationAlgorithmTests.swift` 新增 `testLinearLightMidGray`：对 8×8 的纯灰 (128,128,128) 用 Floyd–Steinberg 加 `QuantizationOptions(linearLight: true)`，断言输出含 12 个 `W`、52 个 `B`，网格与附录 A.5 一致；验证：用例通过
- [x] 4.4 在 `ImageProcessor.swift` 追加 `applyToneMapping(_:_:)`（附录 B.4），并在 `computeQuantized` 的风格化前置之后接入它（附录 B.2 的第 2 步）；在 `QuantizationAlgorithmTests.swift` 新增 `testToneMappingThroughImage`：把附录 A.3 的 12 个输入颜色排成 12×1 的图，经 `applyToneMapping(image, ToneMapping())` 后逐像素断言等于表中的 12 个输出；验证：构建通过，用例通过，macOS 全量测试全绿
- [x] 4.5 在 `QuantizationAlgorithmTests.swift` 新增 `testPreserveExactColors`：构造 8×3 的灰底 (128,128,128)、(x=3, y=1) 为纯白的图，用 Floyd–Steinberg 分别在默认选项与 `QuantizationOptions(preserveExactColors: true)` 下量化，断言两张网格与附录 A.5「关闭」「开启」两张一致；验证：用例通过，macOS 全量测试全绿

## 5. 注册表、旧图失效与文档

- [x] 5.1 在 `QuantizedVariant.swift` 的 `registry` 里给 `floyd`、`atkinson`、`ostromoukhov` 三条各追加参数 `revision: QuantizedVariant.quantizerRevision`（其余字段不动），并在 `lineart` 之后按附录 B.1 的表格追加 10 个变体（`isPlanned: false`、`fileName: "<id>.png"`、`revision: QuantizedVariant.quantizerRevision`）；在 `QuantizedVariantTests.swift` 新增 `testNewVariantsAreRegistered`（10 个 id 都能由 `implementedVariant(withID:)` 取到，文件名等于 `<id>.png`，已实现变体共 15 个、文件名互不相同）与 `testRevisions`（`floyd`、`atkinson`、`ostromoukhov` 与 10 个新变体的 `revision` 为 2，`plain`、`lineart` 为 1，`quantizerRevision` 为 2）；验证：两条用例通过，`testVariantFileAndAlgorithmMapping`（既有用例）不改断言通过，macOS 全量测试全绿
- [x] 5.2 在 `ImageLibrary.swift` 追加附录 B.6 的 `quantizerRevisionURL` 与 `invalidateOutdatedVariantImages()`（逐字照抄，特别是边车文件缺失时按修订号 **1** 处理那一行），并在 `loadOnLaunch()` 里 `loadFromDisk()` 之后、启动补建的 `Task` 之前调用它；在 `ImageLibraryTests.swift` 新增 `testQuantizerRevisionInvalidatesOnlyChangedVariants`：入库一张图并等全部变体文件生成（照 `testRequantizeAllOverwritesAllVariants` 的写法等待），往 `dithered.png` 与 `quantized.png` 写入垃圾数据，用 `selectVariant` 选中 `floyd` 变体；此时库目录里还没有边车文件，正是升级后首次启动的状态。调用 `invalidateOutdatedVariantImages()`，断言 `dithered.png` 已被删除、`quantized.png` 仍是垃圾数据、`processed.png` 仍在、选中状态仍是 `floyd`、边车文件（`library.directory.appendingPathComponent("quantizer-revision.txt")`）内容为 `2`；再调用 `await regenerateMissingVariantImages()`，断言 `dithered.png` 重新存在且不再是垃圾数据；再调用一次 `invalidateOutdatedVariantImages()`，断言 `dithered.png` 没有被删除；最后把边车文件改写成 `1` 再调用一次，断言 `dithered.png` 再次被删除、`quantized.png` 仍是垃圾数据、边车文件回到 `2`；验证：用例通过，`ImageLibraryTests` 其余用例不改断言通过
- [x] 5.3 更新 `README.md`：第 10–15 行的量化预览清单按同样的缩进补上新变体（核变体、Yliluoma 有序抖动、色调映射 + Floyd–Steinberg、四个对照实验变体、精确色保护 + Floyd–Steinberg）；iOS 一节里的"四变体量化预览"改为"全部量化变体的预览"（不要写死数字）；"如何新增量化算法"一节补一句"误差扩散核现在是数据表（`ErrorDiffusionKernel`），新增核 = 加一个枚举 case 并给出核表"；"运行测试"一行的用例数改成实际数量；验证：在 README 里能搜到 `Yliluoma` 与 `精确色保护`、搜不到"四变体"，用例数与 `xcodebuild … test` 的输出一致
- [x] 5.4 更新 `docs/image-page-ui-design.html`：在 `ALGORITHMS` 数组（约第 284–290 行）末尾按同样的字段形状追加 10 条（`id` / `name` / `sub` / `note` 取自附录 B.1 的注册表表格，`sub` 对应副标题、`note` 对应说明）；不改该文件的其他内容；验证：用浏览器打开该文件，详情区变体行末尾出现 10 张新卡片，点击可选中
- [x] 5.5 更新 `docs/ai-image-quantization-prompts.md`：第 5 节「推荐工作流」第 3 步里列举的变体清单（标准量化 / Floyd–Steinberg / Atkinson / Ostromoukhov）补上新变体（四个误差扩散核、Yliluoma 有序抖动、色调映射 + Floyd–Steinberg、四个对照实验变体、精确色保护 + Floyd–Steinberg），每个变体一句话说明适合什么图；验证：该文档里能搜到 `Yliluoma` 与 `精确色保护`
- [x] 5.6 更新 `docs/ai-coding-prompts.md`：第 1 节仓库地图里 `ImageProcessor.swift` 一行的职责改为「`computeQuantized(_:algorithm:prePass:options:)` 量化主循环（统一的误差扩散扫描）」，第 3.1 节模板里"实现放在 `QuantizationAlgorithm` + `ImageProcessor.diffuseError`，不要动 ImageLibrary 与传输/裁剪流程"改为"误差扩散核写在 `QuantizationAlgorithm` 的核表（`ErrorDiffusionKernel`，新增核 = 加一个枚举 case 并给出核表），主循环只保留一份 `ImageProcessor.computeQuantized`；变体可用 `QuantizationOptions` 声明色彩度量、线性光、色调映射、精确色保护"，并在第 1 节「关键契约」后补一条「存量变体的输出发生变化时，把它的 `revision` 与 `QuantizedVariant.quantizerRevision` 一起加 1，库里的旧图会自动重算」；验证：`grep -c diffuseError docs/ai-coding-prompts.md` 输出 0，且能搜到 `ErrorDiffusionKernel` 与 `quantizerRevision`

## 6. 整体验证

- [x] 6.1 macOS 全量测试全绿、构建零警告：运行 `xcodebuild -project macos/TodooCardMacApp.xcodeproj -scheme TodooCardMacApp -destination 'platform=macOS' test`，记录用例总数与失败数
- [x] 6.2 iOS 目标构建与测试通过（iOS 工程直接引用同一批源文件）：运行 `xcodebuild -project ios/TodooCardIOS.xcodeproj -scheme TodooCardIOS -destination 'platform=iOS Simulator,name=iPhone 17 Pro' build` 与同一 `-destination` 的 `test`；验证：两条命令都成功
- [x] 6.3 真机走查（手动）：入库一张照片与一张含文字的图，逐个查看 15 个变体并发送到设备——Ostromoukhov 在渐变区的纹理与修正前不同；`preserve-floyd` 的文字边缘干净；`oklab-floyd` 的灰色区域偏红（预期行为）；记录每个变体在 528×792 上的量化耗时，以及"重新量化全部"的总耗时
