import AppKit
import SwiftUI
import TodoCore

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
        DispatchQueue.main.async {
            NSApp.windows.first?.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
        }
    }
}

@main
struct TodoApplication: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var store: TaskStore
    private let localStore: LocalJSONStore

    init() {
        let localStore = LocalJSONStore.applicationDefault
        self.localStore = localStore
        let snapshot = (try? localStore.load()) ?? .empty
        _store = StateObject(wrappedValue: TaskStore(snapshot: snapshot))
    }

    var body: some Scene {
        WindowGroup {
            ContentView(store: store, localStore: localStore)
                .frame(minWidth: 640, minHeight: 480)
        }
    }
}
