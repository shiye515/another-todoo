# Tasks

实现约定：

- 结构定义、字段清单、默认值表与重置函数骨架都在 `design.md`：决策 1–3 照抄，不要顺手改 BLE 回调逻辑、超时参数或调用面。实现结果与期望不一致时，先怀疑实现。
- 该服务**没有既有直接单元测试**，不要把“全量套件全绿”当作 BLE 行为已验证；三个新增用例 + 真机走查是本次的验证主体。
- macOS 测试命令：`xcodebuild test -project macos/TodooCardMacApp.xcodeproj -scheme TodooCardMacApp -destination 'platform=macOS' test`（下称"macOS 全量测试"）。
- 开始前建议先把工作区里未提交的上一变更（`optimize-quantization-hot-loop` 的实现与归档移动、`single-source-payload-palette` 的规划产物）提交或暂存，避免多个变更的 diff 混在同一次提交里。

## 1. 状态收敛与守卫测试

- [x] 1.1 在 `TodooCardTransferService` 内新增 internal 嵌套 `SessionState`（28 字段）与 `Timers`（11 字段，含 `invalidateAll()` 的 Mirror 遍历），存储属性收敛为 `session` / `timers`；28+11 个原字段名改为转发计算属性（集中在字段声明区）；`resetSession()` 收敛为 design 决策 3 的形式（先取消定时器与扫描、断连接，再 `session = SessionState()`）；删除 `resetTransferState()`；`cancelAllTimers()` 改为 `timers.invalidateAll()`；验证：构建通过，全文件其余引用零改动（diff 应只在字段声明区与三个重置函数）
- [x] 1.2 新增 `macos/Tests/TodooCardTransferServiceTests.swift`（三个用例：`SessionState` 28 项默认值契约、`Timers` 默认值、`invalidateAll()` 用真实 scheduled Timer 失效全部 11 类字段），并在 `macos/TodooCardMacApp.xcodeproj/project.pbxproj` 把该文件挂入测试 target；验证：三个新用例通过，macOS 全量测试全绿（记录总数；当前基线 57，本变更 +3，若 `single-source-payload-palette` 已先合入则再 +1）
- [x] 1.3 更新 `README.md`："运行测试"行的用例数改为实际数量；验证：与测试输出一致

## 2. 整体验证

- [x] 2.1 macOS 全量测试全绿（记录用例总数与失败数）；iOS 目标构建通过：`xcodebuild -project ios/TodooCardIOS.xcodeproj -scheme TodooCardIOS -destination 'platform=iOS Simulator,name=iPhone 17 Pro' build`
- [x] 2.2 真机手动走查（必须，因该服务无 mock 层）：成功路径完成一次完整传输（确认刷新正常）；随后立即发起第二次传输并在扫描阶段取消，再发起第三次并完成——确认无跨会话状态残留（重点观察加密链路重试与失败诊断分支不再受上次会话影响）；把结果记录在本任务勾选说明里
  - 走查结果：**运行正常**（成功 → 取消 → 再成功，无跨会话状态残留现象）
