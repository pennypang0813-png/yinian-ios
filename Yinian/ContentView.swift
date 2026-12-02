import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var store: PracticeStore
    @StateObject private var bluetooth = RingBluetoothManager()
    @State private var showHistory = false
    @State private var showUndoConfirm = false
    var body: some View {
        NavigationStack {
            VStack(spacing: 14) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("一念").font(.largeTitle.bold())
                        Text("大白牛蓝牙计数 · 九项功课版").font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Image(systemName: "circle.hexagongrid.fill").font(.title2).foregroundStyle(.secondary)
                }
                Text(bluetooth.status == "等待蓝牙权限……" ? store.status : bluetooth.status)
                    .font(.footnote).foregroundStyle(.secondary).frame(maxWidth: .infinity, alignment: .leading)
                HStack(spacing: 12) {
                    metric(title: "戒指累计读数", value: store.ringCount.map(String.init) ?? "—", note: "候选读数，协议仍待完整确认")
                    metric(title: "当前功课", value: store.active, note: "今日新增：\(store.today(store.active))")
                }
                HStack { Text("我的功课").font(.headline); Spacer(); Text("点击一项切换").font(.caption).foregroundStyle(.secondary) }
                List {
                    ForEach(PracticeStore.names, id: \.self) { name in
                        Button { store.select(name) } label: {
                            HStack(spacing: 10) {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(name).foregroundStyle(.primary)
                                    Text("今日 \(store.today(name))  ·  累计 \(store.totals[name, default: 0])").font(.caption).foregroundStyle(.secondary)
                                }
                                Spacer()
                                if store.active == name { Text("当前功课").font(.caption).foregroundStyle(.tint) }
                            }.padding(.vertical, 4)
                        }.listRowBackground(store.active == name ? Color.accentColor.opacity(0.08) : Color.clear)
                    }
                }.listStyle(.insetGrouped)
                HStack {
                    Text("今日总计：\(store.todayTotal)").font(.headline)
                    Spacer()
                    Button("每日记录") { showHistory = true }
                    Button("撤销") { showUndoConfirm = true }.disabled(store.lastIncrement == nil)
                }
                Text("请勿使用本程序进行固件升级或向戒指写入数据。").font(.caption2).foregroundStyle(.secondary)
            }.padding(.horizontal).padding(.top, 8)
            .navigationBarHidden(true)
            .sheet(isPresented: $showHistory) { HistoryView().environmentObject(store) }
            .confirmationDialog("撤销最近一次自动记入的增量？", isPresented: $showUndoConfirm, titleVisibility: .visible) {
                Button("撤销", role: .destructive) { store.undo() }
                Button("取消", role: .cancel) { }
            } message: { Text("只修正 App 的功课记录，不会改变戒指本身的累计读数。") }
            .onAppear {
                bluetooth.onCandidateCount = { value in store.receive(candidate: value) }
                bluetooth.onStatus = { value in store.status = value }
            }
        }
    }
    private func metric(title: String, value: String, note: String) -> some View {
        VStack(spacing: 8) { Text(title).font(.caption).foregroundStyle(.secondary); Text(value).font(.title2.bold()).lineLimit(1).minimumScaleFactor(0.7); Text(note).font(.caption2).foregroundStyle(.secondary).multilineTextAlignment(.center) }
            .frame(maxWidth: .infinity, minHeight: 105).padding(8).background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 14))
    }
}

struct HistoryView: View {
    @EnvironmentObject private var store: PracticeStore
    private var days: [String] { store.daily.keys.sorted(by: >) }
    var body: some View {
        NavigationStack {
            List {
                ForEach(days, id: \.self) { day in
                    Section(day) {
                        let entries = store.daily[day, default: [:]].sorted { $0.key < $1.key }
                        ForEach(entries, id: \.key) { item in
                            HStack { Text(item.key); Spacer(); Text("\(item.value) 次").foregroundStyle(.secondary) }
                        }
                        HStack { Text("当日总计").bold(); Spacer(); Text("\(entries.reduce(0) { $0 + $1.value }) 次").bold() }
                    }
                }
            }.navigationTitle("每日功课记录").navigationBarTitleDisplayMode(.inline)
        }
    }
}
