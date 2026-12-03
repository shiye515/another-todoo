# Design

## Context

`TodooCardTransferService`（1130 行）把 28 个会话字段、11 个定时器字段平铺在类上，重置逻辑分三处手工枚举（`resetSession` 15 项、`resetTransferState` 10 项、`cancelAllTimers` 11 个定时器）。字段清单与代码事实（行号见 proposal）：

- 会话字段：`targetID`、`advertisedInfo`、`peripheral`、4 个 `CBCharacteristic?`、`secureLinkVerified`、`connectionAttempt`、`serviceDiscoveryCompleted`、`notificationSettled`、`notificationSettleScheduled`、`transferStarted`、`payload`、`usesVerifiedWindows`、`blockPayloadSize`、`nextVerifiedBlockIndex`、`verifiedWindowStart`、`verifiedWindowEnd`、`lastSentBlockIndex`、`repairRequestCount`、`completePayloadWritten`、`finalTransferAckReceived`、`verifiedWriteResponsePending`、`earlyVerifiedRequestedBlock`、`diagnosticReadPending`、`lastControlCommand`、`retriedControlWithoutResponse`，共 **28** 个。
- 定时器字段：`scanTimer`、`connectTimer`、`prepareTimer`、`discoveryRetryTimers`、`settleTimer`、`batteryRefreshTimer`、`checkpointAckTimer`、`finalAckTimer`、`controlResponseTimer`、`controlFallbackTimer`、`failureDiagnosticsTimer`，共 **11** 个。
- `centralManager` 是服务生命周期持有，不属会话状态，不收拢。
- `@Published` 七项是 UI 输出，由 `startTransfer` / 结果路径显式赋值，不进会话结构。

逐字段核对还确认：`targetID` 与 `advertisedInfo` 不在任何重置清单里。`targetID` 每次 `startTransfer` 立即覆盖；`advertisedInfo` 无覆盖保证，是真实跨会话残留路径。

## Goals / Non-Goals

**Goals**

- 存储属性收敛为 `session: SessionState` + `timers: Timers` 两个。
- 重置变为结构体默认值赋值；删除 `resetTransferState()`；`cancelAllTimers` 不再手工列字段。
- 1130 行文件里既有字段引用**全部不动**（转发属性桥接），把无测试覆盖下的重命名风险降到最低。
- 新增默认值契约测试与 `invalidateAll` 真实定时器测试。
- `advertisedInfo` 跨会话残留被消除（决策 4 单独论证边界）。

**Non-Goals**

- 不拆分 1130 行大类（传输状态机与 BLE 回调仍同文件同类型）。
- 不改任何 BLE 协议行为、回调时序、超时参数。
- 不为 `CBCentralManager` / `CBPeripheral` 引入 mock 框架或传输集成测试（依赖真机，超出本次范围）。
- 不把 `@Published` UI 状态并入会话结构（它们不是会话输入，语义不同）。

## Decisions

### 1. 结构定义（internal，供测试）

```swift
extension TodooCardTransferService {
    struct SessionState {
        var targetID: UUID?
        var advertisedInfo: TodooCardAdvertisement?
        var peripheral: CBPeripheral?
        var controlCharacteristic: CBCharacteristic?
        var dataCharacteristic: CBCharacteristic?
        var batteryCharacteristic: CBCharacteristic?
        var diagnosticsCharacteristic: CBCharacteristic?
        var secureLinkVerified = false
        var connectionAttempt = 0
        var serviceDiscoveryCompleted = false
        var notificationSettled = false
        var notificationSettleScheduled = false
        var transferStarted = false
        var payload = Data()
        var usesVerifiedWindows = false
        var blockPayloadSize = 0
        var nextVerifiedBlockIndex: Int?
        var verifiedWindowStart = 0
        var verifiedWindowEnd = 0
        var lastSentBlockIndex = -1
        var repairRequestCount = 0
        var completePayloadWritten = false
        var finalTransferAckReceived = false
        var verifiedWriteResponsePending = false
        var earlyVerifiedRequestedBlock: Int?
        var diagnosticReadPending = false
        var lastControlCommand: UInt8?
        var retriedControlWithoutResponse = false
    }

    struct Timers {
        var scanTimer: Timer?
        var connectTimer: Timer?
        var prepareTimer: Timer?
        var discoveryRetryTimers: [Timer] = []
        var settleTimer: Timer?
        var batteryRefreshTimer: Timer?
        var checkpointAckTimer: Timer?
        var finalAckTimer: Timer?
        var controlResponseTimer: Timer?
        var controlFallbackTimer: Timer?
        var failureDiagnosticsTimer: Timer?

        func invalidateAll() {
            for child in Mirror(reflecting: self).children {
                if let timer = child.value as? Timer {
                    timer.invalidate()
                } else if let timers = child.value as? [Timer] {
                    timers.forEach { $0.invalidate() }
                }
            }
        }
    }
}
```

嵌套类型不加 `private`（internal），`@testable` 测试可直接实例化断言默认值。`Mirror` 遍历意味着**新增 `Timer?` / `[Timer]` 字段自动纳入取消**，不再依赖手工清单；类型不属于这两者的字段不会误伤。

### 2. 存储收敛 + 调用面零改动（转发属性）

存储属性只剩：

```swift
    private var session = SessionState()
    private var timers = Timers()
```

原 28+11 个字段名保留为计算属性转发（示例）：

```swift
    private var peripheral: CBPeripheral? {
        get { session.peripheral }
        set { session.peripheral = newValue }
    }
    private var verifiedWindowStart: Int {
        get { session.verifiedWindowStart }
        set { session.verifiedWindowStart = newValue }
    }
    private var scanTimer: Timer? {
        get { timers.scanTimer }
        set { timers.scanTimer = newValue }
    }
    // 其余 36 个转发属性同型，集中在字段声明区，不散落全文。
```

**为什么不做全文重命名**：该文件无直接单元测试，28 个字段在 1130 行里约百处引用，机械重命名的笔误风险高于本收益。转发属性把改动压缩到字段声明区（约 80 行样板），`resetSession` 的正确性由结构体默认值保证，而调用面零改动意味着 BLE 回调时序不可能因重构被扰动。新增字段仍要加转发属性才能被引用——这是“忘加就编译失败”的安全失败，而不是“忘加重置就静默泄漏”。

*备选（否决）*：全文改写为 `session.peripheral` 等。更“纯粹”，但在无测试保护的 BLE 状态机上引入约百处机械 diff，风险与收益不成比例。

### 3. 重置函数收敛

```swift
    private func resetSession() {
        cancelAllTimers()
        centralManager.stopScan()
        if let peripheral {
            centralManager.cancelPeripheralConnection(peripheral)
        }
        session = SessionState()
    }
```

- 顺序保持现状：先取消定时器与扫描、断开连接，再清状态（`peripheral` 在清空前读取）。
- `resetTransferState()` 删除：唯一调用点是 `resetSession()` 尾部，`session = SessionState()` 已覆盖其全部 10 项。
- `cancelAllTimers()` 保留函数名、内部改为 `timers.invalidateAll()`——`cancel()`、`failTransfer`、`finishSuccessfulTransfer` 等调用点不动。
- `startTransfer()` 在 `resetSession()` 之后照旧赋 `payload` / `targetID` / `bytesTotal` 等，顺序与现状一致。

### 4. 行为边界：`advertisedInfo` / `payload` 默认清空

`session = SessionState()` 比旧清单多清三项：

| 字段 | 旧路径 | 新路径 | 外部可见差异 |
| --- | --- | --- | --- |
| `targetID` | `startTransfer` 随后覆盖 | 同左，默认 nil 后覆盖 | 无 |
| `payload` | `startTransfer` 随后覆盖 | 同左，默认空后覆盖 | 无 |
| `advertisedInfo` | **残留到下次扫描到广告** | 归 nil | 仅一个窗口：上次失败后、本次扫描到新广告前。该窗口内旧值可能影响 `requiresEncryptedGatt` / 固件版本分支；归 nil 让这些分支按“无广告信息”处理 |

第三行是本次唯一的边界行为变化，方向是消除跨会话泄漏（上次的固件版本 / 加密标志不应影响本次会话）。它发生在会话启动的清零点，语义上属于重置本来就应做的事，故不当作行为回归，但在本决策中显式记录。

### 5. 测试策略

新建 `macos/Tests/TodooCardTransferServiceTests.swift`（挂入测试 target）：

1. **`testSessionStateDefaultsMatchResetContract`**：实例化 `SessionState()`，逐字段断言 28 个默认值与旧 reset 清单一致（nil / false / 0 / −1 / `Data()` 等）。这是重置契约的机器可读形式；将来新增字段若默认值不合契约，该用例红。
2. **`testTimersDefaultsAreAllEmpty`**：`Timers()` 的 10 个可选为 nil、数组为空。
3. **`testTimersInvalidateAllInvalidatesEveryTimerField`**：用 `Timer.scheduledTimer` 填满全部 11 个字段（数组放 2 个），调用 `invalidateAll()`，断言每个 `Timer.isValid == false`。这直接验证 Mirror 遍历（含 `Optional` 装箱与数组字段）真实生效，而不是“看起来会生效”。

**测试局限（如实声明）**：以上锁定结构契约与定时器取消，不锁定 `resetSession` 的调用时序与 BLE 行为——该服务无 mock 层。因此任务里保留一次真机手动传输走查（成功路径 + 取消路径各一次），作为行为回归的最后验证。

## Risks / Trade-offs

- [Mirror 运行时遍历 vs 手工清单] → 由用例 3 用真实 `Timer` 锁定；`invalidateAll` 只接受 `Timer` / `[Timer]` 形态，其他字段类型不误伤。运行时反射成本每次重置一次、11 个 child，可忽略。
- [转发属性样板 ~80 行] → 集中在字段声明区、可一眼审完；换来 BLE 回调调用面零改动。
- [`advertisedInfo` 归 nil 改变一个边界窗口] → 决策 4 显式论证为残留修复；若真机走查发现异常，回滚本决策只需把它移出 `SessionState`。
- [无直接行为测试] → 决策 5 如实声明；默认值契约测试 + 全量套件 + 真机走查三层，不以“套件全绿”冒充 BLE 行为已验证。

## Migration Plan

合入即生效，无数据迁移。会话清零语义增强（`advertisedInfo`），不影响持久化数据。

## Open Questions

（无。）
