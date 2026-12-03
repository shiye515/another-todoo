# Design

## Context

`quantizeWithErrorDiffusion` 是全部误差扩散类变体的单一代价点（6/12 个注册表变体）。函数内部逐像素重建只依赖算法核或调色板的不变量，属纯浪费。本次只做三处机械等价改写，不动函数结构与主循环骨架。

## Decisions

### 1. taps 权重表外提

现状（像素级内层循环内）：

```swift
guard let kernel = fixedKernel else { continue }
let divisor = Double(kernel.divisor)
let taps: [(dx: Int, dy: Int, weight: Double)] = kernel.taps.map {
    ($0.dx, $0.dy, Double($0.numerator) / divisor)
}
```

改为在 `for y` 循环外、`palettePoints` 同层一次算好：

```swift
// 扩散步进权重只依赖核，整次量化只算一次（原实现逐像素重建，528×792 图约 41.8 万次分配）。
let diffusionTaps: [(dx: Int, dy: Int, weight: Double)] = fixedKernel.map { kernel in
    let divisor = Double(kernel.divisor)
    return kernel.taps.map { ($0.dx, $0.dy, Double($0.numerator) / divisor) }
} ?? []
```

循环内替换为 `guard !diffusionTaps.isEmpty else { continue }` + 遍历 `diffusionTaps`。

**等价性**：taps 的值由 `kernel.taps` 与常量 `divisor` 决定，与像素无关；外提不改变任何浮点运算及其顺序，逐像素产出的数组内容与外提结果逐项相同。`.none`（`fixedKernel == nil`）在到达该处之前已被 `if algorithm == .none || useOriginal { continue }` 跳过，`?? []` 的空表分支与原 `guard let … else { continue }` 语义一致（到达不了，保留作防御）。

### 2. `preserveExactColors` 改 Set 查表

现状：每像素 `palette.contains { $0.r == rgba[i*4] && $0.g == … && $0.b == … }`（≤6 次闭包内元组比较）。

改为循环前预计算 `Set<UInt32>`，key 为 `UInt32(r) << 16 | UInt32(g) << 8 | UInt32(b)`（与 `encodeControllerPayload` 的像素 key、`YliluomaDither` 的缓存 key 同型），循环内一次哈希查找。保持单循环结构、原分支位置不变，`preserveExactColors` 关闭时行为与现状一致（`protected` 全 false）。

**等价性**：打包对 0…255 三元组是单射，调色板色互异，`contains` 与集合成员判定逐像素同值。

### 3. `original` 条件保留

现状：`let original = working` 无条件保留引用，首次扩散写入 `working` 即触发整缓冲写时复制（count×3×8 字节，528×792 图约 10MB）；而 `original` 只在 `useOriginal == true`（必然 `preserveExactColors` 开启）时被读。

改为 `let original = options.preserveExactColors ? working : []`。开启时与现状逐字节一致；关闭时无任何像素读 `original`，省去一次整缓冲分配与复制。

### 4. 验证与基准方法

- **行为锁定**：既有 57 用例不改断言全绿（含 `plain` 字节级回归、各核中灰网格、蛇形判别、`testPreserveExactColors` 精确色场景）。
- **前后基准**：临时 XCTest（`testZZHotLoopBenchmarkTemp`，取数后删除）在 528×792 合成渐变图上跑 stucki / floyd / preserve-floyd，热身后计时 5 次取最优，Debug 配置。基准仅验证浪费消除的方向与量级，发布配置的绝对值另行以真机走查为准。

## Risks / Trade-offs

- [Debug 基准的相对加速可能高于 Release] → 已在决策 4 标注；方向（消除逐像素分配）与逻辑不受配置影响。
- [`original` 空表依赖"useOriginal 必然蕴含选项开启"这一不变量] → 该蕴含在函数内唯一读点（`useOriginal ? original[base] : …`）成立且 `useOriginal = protected[i]`；用例 `testPreserveExactColors` 与 `plain` 字节级回归覆盖。

## Migration Plan

合入即生效，无数据迁移、无修订号变化（输出字节不变）。

## Open Questions

（无。）
