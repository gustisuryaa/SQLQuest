import SwiftUI

@main
struct MyApp: App {
    var body: some Scene {
        WindowGroup {
            MainView()
                #if os(macOS)
                .frame(minWidth: 580, minHeight: 480)
                .onAppear {
                    if Bundle.main.bundleIdentifier == nil {
                        NSApp.setActivationPolicy(.regular)
                        NSApp.activate(ignoringOtherApps: true)
                    }
                }
                #endif
        }
        #if os(macOS)
        .defaultSize(width: 1400, height: 900)
        #endif
    }
}
