import Foundation
import CoreBluetooth
import Combine

final class RingBluetoothManager: NSObject, ObservableObject, CBCentralManagerDelegate, CBPeripheralDelegate {
    static let uartService = CBUUID(string: "6E400001-B5A3-F393-E0A9-E50E24DCCA9E")
    static let uartTX = CBUUID(string: "6E400003-B5A3-F393-E0A9-E50E24DCCA9E")
    @Published private(set) var status = "等待蓝牙权限……"
    private var central: CBCentralManager!
    private var ring: CBPeripheral?
    var onCandidateCount: ((Int) -> Void)?
    var onStatus: ((String) -> Void)?
    override init() { super.init(); central = CBCentralManager(delegate: self, queue: .main) }
    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        switch central.state {
        case .poweredOn: setStatus("蓝牙已开启，正在搜索大白牛戒指……"); central.scanForPeripherals(withServices: nil, options: [CBCentralManagerScanOptionAllowDuplicatesKey: false])
        case .poweredOff: setStatus("请开启 iPhone 蓝牙")
        case .unauthorized: setStatus("请在 iPhone 设置中允许蓝牙权限")
        case .unsupported: setStatus("此设备不支持蓝牙低功耗")
        default: setStatus("蓝牙状态：\(central.state.rawValue)")
        }
    }
    func centralManager(_ central: CBCentralManager, didDiscover peripheral: CBPeripheral, advertisementData: [String: Any], rssi RSSI: NSNumber) {
        let advertised = advertisementData[CBAdvertisementDataLocalNameKey] as? String
        let name = advertised ?? peripheral.name ?? ""
        guard name.hasPrefix("DBN_") else { return }
        self.ring = peripheral; central.stopScan(); peripheral.delegate = self
        setStatus("找到戒指 \(name)，正在连接……"); central.connect(peripheral, options: nil)
    }
    func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        setStatus("戒指已连接，正在查找计数服务……"); peripheral.discoverServices([Self.uartService])
    }
    func centralManager(_ central: CBCentralManager, didFailToConnect peripheral: CBPeripheral, error: Error?) { setStatus("连接失败，正在重新搜索……"); restartScan() }
    func centralManager(_ central: CBCentralManager, didDisconnectPeripheral peripheral: CBPeripheral, error: Error?) { setStatus("戒指断开，正在自动重连……"); ring = nil; restartScan() }
    func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
        guard error == nil, let services = peripheral.services else { setStatus("读取服务失败：\(error?.localizedDescription ?? "未知错误")"); return }
        for service in services where service.uuid == Self.uartService { peripheral.discoverCharacteristics([Self.uartTX], for: service) }
    }
    func peripheral(_ peripheral: CBPeripheral, didDiscoverCharacteristicsFor service: CBService, error: Error?) {
        guard error == nil, let chars = service.characteristics, let tx = chars.first(where: { $0.uuid == Self.uartTX }) else { setStatus("没有找到 UART TX 通知特征"); return }
        peripheral.setNotifyValue(true, for: tx)
    }
    func peripheral(_ peripheral: CBPeripheral, didUpdateNotificationStateFor characteristic: CBCharacteristic, error: Error?) {
        if let error { setStatus("开启通知失败：\(error.localizedDescription)") } else { setStatus("戒指已连接，正在监听") }
    }
    func peripheral(_ peripheral: CBPeripheral, didUpdateValueFor characteristic: CBCharacteristic, error: Error?) {
        guard error == nil, characteristic.uuid == Self.uartTX, let data = characteristic.value else { return }
        let bytes = [UInt8](data)
        // Exact conservative rule copied from the tested Windows V5 source: 6 bytes, prefix 3C 02, final byte as candidate.
        guard bytes.count == 6, bytes[0] == 0x3C, bytes[1] == 0x02 else { return }
        onCandidateCount?(Int(bytes[5]))
    }
    private func restartScan() { DispatchQueue.main.asyncAfter(deadline: .now() + 2) { if self.central.state == .poweredOn { self.central.scanForPeripherals(withServices: nil, options: nil) } } }
    private func setStatus(_ value: String) { status = value; onStatus?(value) }
}
