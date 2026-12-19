import SwiftUI
import Combine

@main struct Tempo: App {
    @StateObject var clock = ClockModel()
    var body: some Scene {
        Window("Tempo", id: "focus") {
            Home(model: clock)
                .onReceive(Timer.publish(every: 0.25, on: .main, in: .common).autoconnect()) { _ in clock.tick() }
                .onReceive(NSWorkspace.shared.notificationCenter.publisher(for: NSWorkspace.willSleepNotification)) { _ in clock.pause() }
                .onReceive(NotificationCenter.default.publisher(for: NSApplication.willTerminateNotification)) { _ in clock.reset() }
                .onDisappear { clock.reset() }
        }.windowResizability(.contentSize).windowStyle(.hiddenTitleBar)
        Window("Tempo · Focus data", id: "insights") {
            Insights(model: clock)
        }.windowResizability(.contentSize)
    }
}
