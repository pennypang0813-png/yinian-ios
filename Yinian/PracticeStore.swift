import Foundation
import SwiftUI

@MainActor
final class PracticeStore: ObservableObject {
    static let names = ["莲师心咒", "文殊菩萨心咒", "观音菩萨心咒", "阿弥陀佛心咒", "绿度母心咒", "马金鹏三尊心咒", "普巴金刚心咒", "普获悉地祈祷文", "黑大威德心咒"]
    struct Snapshot: Codable { var active: String; var lastRingCount: Int?; var daily: [String:[String:Int]]; var totals: [String:Int]; var lastIncrement: Increment? }
    struct Increment: Codable { var day: String; var name: String; var delta: Int }
    @Published var active = names[0]
    @Published var ringCount: Int?
    @Published var status = "正在准备蓝牙连接……"
    @Published var daily: [String:[String:Int]] = [:]
    @Published var totals: [String:Int] = [:]
    @Published var lastIncrement: Increment?
    private let key = "yinian.snapshot.v1"
    private var dayKey: String { Self.dayFormatter.string(from: Date()) }
    private static let dayFormatter: DateFormatter = { let f = DateFormatter(); f.calendar = Calendar(identifier: .gregorian); f.dateFormat = "yyyy-MM-dd"; return f }()

    init() {
        for n in Self.names { totals[n] = 0 }
        if let data = UserDefaults.standard.data(forKey: key), let s = try? JSONDecoder().decode(Snapshot.self, from: data) {
            active = Self.names.contains(s.active) ? s.active : Self.names[0]
            daily = s.daily; totals = s.totals; lastIncrement = s.lastIncrement
            // Preserve the previous baseline. The first valid notification after launch is compared to it.
            ringCount = s.lastRingCount
        }
    }
    func select(_ name: String) { guard Self.names.contains(name) else { return }; active = name; save() }
    func receive(candidate: Int) {
        guard (0...255).contains(candidate) else { return }
        let previous = ringCount
        ringCount = candidate
        if let previous {
            if candidate < previous {
                status = "戒指读数从 \(previous) 回退到 \(candidate)。为避免误记，已暂停本次累计；请核对戒指是否复位或回绕。"
                lastIncrement = nil
            } else if candidate > previous {
                let delta = candidate - previous
                var day = daily[dayKey, default: [:]]
                day[active, default: 0] += delta
                daily[dayKey] = day
                totals[active, default: 0] += delta
                lastIncrement = Increment(day: dayKey, name: active, delta: delta)
                status = "戒指已连接，正在监听"
            }
        } else { status = "已读取戒指基准值；后续增量将计入当前功课" }
        save()
    }
    func undo() {
        guard let last = lastIncrement else { return }
        var day = daily[last.day, default: [:]]
        day[last.name] = max(0, day[last.name, default: 0] - last.delta)
        if day[last.name] == 0 { day.removeValue(forKey: last.name) }
        daily[last.day] = day
        totals[last.name] = max(0, totals[last.name, default: 0] - last.delta)
        lastIncrement = nil
        save()
    }
    func today(_ name: String) -> Int { daily[dayKey, default: [:]][name, default: 0] }
    var todayTotal: Int { daily[dayKey, default: [:]].values.reduce(0, +) }
    private func save() {
        let s = Snapshot(active: active, lastRingCount: ringCount, daily: daily, totals: totals, lastIncrement: lastIncrement)
        if let data = try? JSONEncoder().encode(s) { UserDefaults.standard.set(data, forKey: key) }
    }
}
