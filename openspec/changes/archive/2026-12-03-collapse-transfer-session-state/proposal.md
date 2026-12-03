# Proposal

## Why

`TodooCardTransferService` 的会话状态散布为 **28 个可变字段 + 11 个定时器字段**（146-192 行），重置逻辑分三处手工枚举：`resetSession()`（259-281，15 项）、`resetTransferState()`（283-294，10 项）、`cancelAllTimers()`（296-302，11 个定时器逐个列）。每新增一个字段就必须记得在三处各改一次，漏掉任何一处就是“上次会话状态泄漏进新会话”这类难以复现的卡死 bug。逐字段核对还发现两处真实残留：`targetID` 与 `advertisedInfo` 不在任何重置清单里，后者会把上一次失败的广播信息带进下一次传输，直到扫描到新广告才覆盖。

同时核实：该服务**没有任何直接单元测试**（BLE 依赖），现有 57 个用例只锁定编译与整体套件，不锁定传输行为。因此本次重构不能只靠“套件照旧全绿”作为验证。

## What Changes

- **状态收拢**：新增嵌套值类型 `SessionState`（28 个会话字段，含 `targetID` / `advertisedInfo` / `payload`）与 `Timers`（11 个定时器字段）；存储属性只剩 `session` / `timers` 两个。
- **重置收敛**：`resetSession()` 变为“停扫描 → 断连接 → `session = SessionState()`”；`resetTransferState()` 删除（唯一调用点在 `resetSession` 内，赋默认值已覆盖）；`cancelAllTimers()` 变为 `timers.invalidateAll()`（Mirror 一次遍历，不再手工列字段）。
- **调用面零改动**：28+11 个原字段改为计算属性转发到 `session` / `timers`（约 80 行局部样板），1130 行文件里的既有引用全部不动——把无测试覆盖下的机械重命名风险降到最低。
- **顺带修复残留**：`advertisedInfo` 与 `payload` 随默认值归 nil/空。`payload` 在 `startTransfer` 里随后覆盖，无外部影响；`advertisedInfo` 的跨会话残留被消除（边界行为变化仅在“上次失败后、本次尚未扫描到新广告前”的窗口内，防御性修正，见 design 决策 4）。
- **新增守卫测试**：新建 `TodooCardTransferServiceTests.swift`（需加入测试 target）：`SessionState` 默认值逐字段断言（锁 28 项重置契约）、`Timers` 默认值断言、`invalidateAll()` 用真实 scheduled Timer 验证 Mirror 遍历确实失效全部 11 类定时器（含数组字段）。

## Capabilities

### New Capabilities

（无。）

### Modified Capabilities

（无——传输服务无既有 spec；`advertisedInfo` 重置属内部会话卫生修正，不构成新的规格级行为承诺，故 `skip_specs: true`。）

## Impact

- `macos/Services/TodooCardTransferService.swift`：字段声明区重写为嵌套结构 + 转发属性；`resetSession` / `resetTransferState` / `cancelAllTimers` 收敛；其余函数体不动。
- `macos/Tests/TodooCardTransferServiceTests.swift`：新增文件（约 60 行，三个用例）。
- `macos/TodooCardMacApp.xcodeproj/project.pbxproj`：把新测试文件挂入测试 target。
- 不改协议、BLE 回调逻辑、UI、量化路径；iOS 共享源文件自动获得。
- 风险最集中的改动是无测试覆盖的 BLE 状态机，故实现策略选“存储收敛 + 调用面零改动”（见 design 决策 2），并以默认值契约测试 + 手动真机传输走查补验证。
