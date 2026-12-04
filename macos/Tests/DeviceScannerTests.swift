import CoreBluetooth
import XCTest

@testable import TodooCardMacApp

/// 蓝牙惰性激活契约测试：构造 DeviceScanner 不得创建 CBCentralManager
/// （否则 App 启动即触发系统蓝牙授权弹窗），初始状态应为 .idle。
/// 注意：测试里禁止调用 startScan()——那会真正激活蓝牙并在无头测试环境弹权限窗。
@MainActor
final class DeviceScannerTests: XCTestCase {

    func testInitialStateIsIdleWithoutActivatingBluetooth() {
        let scanner = DeviceScanner()
        XCTAssertEqual(scanner.bluetoothState, .idle, "未使用蓝牙功能前不得创建 CBCentralManager")
        XCTAssertTrue(scanner.bluetoothStateDescription.contains("蓝牙"), "状态文案应包含蓝牙指引")
        XCTAssertFalse(scanner.isScanning)
        XCTAssertTrue(scanner.devices.isEmpty)
        XCTAssertNil(scanner.scanError)
    }

    func testIdleStateAllowsScan() {
        // .idle 是新的未激活态：扫描按钮必须可点（点击即激活蓝牙并请求授权）。
        XCTAssertTrue(DeviceScanner.BluetoothState.idle.allowsScan)
        XCTAssertTrue(DeviceScanner.BluetoothState.initializing.allowsScan)
        XCTAssertTrue(DeviceScanner.BluetoothState.ready.allowsScan)
        XCTAssertFalse(DeviceScanner.BluetoothState.unsupported.allowsScan)
        XCTAssertFalse(DeviceScanner.BluetoothState.unauthorized.allowsScan)
        XCTAssertFalse(DeviceScanner.BluetoothState.poweredOff.allowsScan)
        XCTAssertFalse(DeviceScanner.BluetoothState.resetting.allowsScan)
        let scanner = DeviceScanner()
        XCTAssertTrue(scanner.bluetoothState.allowsScan, "初始 .idle 态下扫描按钮不应被禁用")
    }
}
