import XCTest

@testable import TodooCardMacApp

/// 传输服务会话状态契约测试：SessionState 默认值与旧 reset 清单一致，Timers 默认值与全部定时器可被 Mirror 取消。
final class TodooCardTransferServiceTests: XCTestCase {

    func testSessionStateDefaultsMatchResetContract() {
        let state = TodooCardTransferService.SessionState()

        XCTAssertNil(state.targetID, "targetID 默认应为 nil")
        XCTAssertNil(state.advertisedInfo, "advertisedInfo 默认应为 nil")
        XCTAssertNil(state.peripheral, "peripheral 默认应为 nil")
        XCTAssertNil(state.controlCharacteristic, "controlCharacteristic 默认应为 nil")
        XCTAssertNil(state.dataCharacteristic, "dataCharacteristic 默认应为 nil")
        XCTAssertNil(state.batteryCharacteristic, "batteryCharacteristic 默认应为 nil")
        XCTAssertNil(state.diagnosticsCharacteristic, "diagnosticsCharacteristic 默认应为 nil")
        XCTAssertFalse(state.secureLinkVerified, "secureLinkVerified 默认应为 false")
        XCTAssertEqual(state.connectionAttempt, 0, "connectionAttempt 默认应为 0")
        XCTAssertFalse(state.serviceDiscoveryCompleted, "serviceDiscoveryCompleted 默认应为 false")
        XCTAssertFalse(state.notificationSettled, "notificationSettled 默认应为 false")
        XCTAssertFalse(state.notificationSettleScheduled, "notificationSettleScheduled 默认应为 false")
        XCTAssertFalse(state.transferStarted, "transferStarted 默认应为 false")
        XCTAssertTrue(state.payload.isEmpty, "payload 默认应为空 Data")
        XCTAssertFalse(state.usesVerifiedWindows, "usesVerifiedWindows 默认应为 false")
        XCTAssertEqual(state.blockPayloadSize, 0, "blockPayloadSize 默认应为 0")
        XCTAssertNil(state.nextVerifiedBlockIndex, "nextVerifiedBlockIndex 默认应为 nil")
        XCTAssertEqual(state.verifiedWindowStart, 0, "verifiedWindowStart 默认应为 0")
        XCTAssertEqual(state.verifiedWindowEnd, 0, "verifiedWindowEnd 默认应为 0")
        XCTAssertEqual(state.lastSentBlockIndex, -1, "lastSentBlockIndex 默认应为 -1")
        XCTAssertEqual(state.repairRequestCount, 0, "repairRequestCount 默认应为 0")
        XCTAssertFalse(state.completePayloadWritten, "completePayloadWritten 默认应为 false")
        XCTAssertFalse(state.finalTransferAckReceived, "finalTransferAckReceived 默认应为 false")
        XCTAssertFalse(state.verifiedWriteResponsePending, "verifiedWriteResponsePending 默认应为 false")
        XCTAssertNil(state.earlyVerifiedRequestedBlock, "earlyVerifiedRequestedBlock 默认应为 nil")
        XCTAssertFalse(state.diagnosticReadPending, "diagnosticReadPending 默认应为 false")
        XCTAssertNil(state.lastControlCommand, "lastControlCommand 默认应为 nil")
        XCTAssertFalse(state.retriedControlWithoutResponse, "retriedControlWithoutResponse 默认应为 false")
    }

    func testTimersDefaultsAreAllEmpty() {
        let timers = TodooCardTransferService.Timers()

        XCTAssertNil(timers.scanTimer, "scanTimer 默认应为 nil")
        XCTAssertNil(timers.connectTimer, "connectTimer 默认应为 nil")
        XCTAssertNil(timers.prepareTimer, "prepareTimer 默认应为 nil")
        XCTAssertTrue(timers.discoveryRetryTimers.isEmpty, "discoveryRetryTimers 默认应为空数组")
        XCTAssertNil(timers.settleTimer, "settleTimer 默认应为 nil")
        XCTAssertNil(timers.batteryRefreshTimer, "batteryRefreshTimer 默认应为 nil")
        XCTAssertNil(timers.checkpointAckTimer, "checkpointAckTimer 默认应为 nil")
        XCTAssertNil(timers.finalAckTimer, "finalAckTimer 默认应为 nil")
        XCTAssertNil(timers.controlResponseTimer, "controlResponseTimer 默认应为 nil")
        XCTAssertNil(timers.controlFallbackTimer, "controlFallbackTimer 默认应为 nil")
        XCTAssertNil(timers.failureDiagnosticsTimer, "failureDiagnosticsTimer 默认应为 nil")
    }

    func testTimersInvalidateAllInvalidatesEveryTimerField() {
        func makeTimer() -> Timer {
            Timer.scheduledTimer(withTimeInterval: 999, repeats: false) { _ in }
        }

        var timers = TodooCardTransferService.Timers()
        timers.scanTimer = makeTimer()
        timers.connectTimer = makeTimer()
        timers.prepareTimer = makeTimer()
        timers.settleTimer = makeTimer()
        timers.batteryRefreshTimer = makeTimer()
        timers.checkpointAckTimer = makeTimer()
        timers.finalAckTimer = makeTimer()
        timers.controlResponseTimer = makeTimer()
        timers.controlFallbackTimer = makeTimer()
        timers.failureDiagnosticsTimer = makeTimer()

        let firstDiscoveryTimer = makeTimer()
        let secondDiscoveryTimer = makeTimer()
        timers.discoveryRetryTimers = [firstDiscoveryTimer, secondDiscoveryTimer]

        let allTimers: [Timer] = [
            timers.scanTimer!, timers.connectTimer!, timers.prepareTimer!,
            timers.settleTimer!, timers.batteryRefreshTimer!, timers.checkpointAckTimer!,
            timers.finalAckTimer!, timers.controlResponseTimer!, timers.controlFallbackTimer!,
            timers.failureDiagnosticsTimer!, firstDiscoveryTimer, secondDiscoveryTimer,
        ]
        XCTAssertTrue(allTimers.allSatisfy(\.isValid), "填充后全部定时器应为有效状态")

        timers.invalidateAll()

        XCTAssertTrue(
            allTimers.allSatisfy { !$0.isValid },
            "invalidateAll() 应取消全部 11 类定时器字段（含数组内元素）"
        )
    }
}
