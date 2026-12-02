import SwiftUI

@main
struct YinianApp: App {
    @StateObject private var store = PracticeStore()
    var body: some Scene {
        WindowGroup { ContentView().environmentObject(store) }
    }
}
