import Combine
import SwiftUI
import AVFoundation

func stamp(_ seconds: Double) -> String {
    let ticks = Int((seconds * 100).rounded())
    let base = String(format: "%02ld:%02ld", ticks / 6000, ticks / 100 % 60)
    return ticks % 100 == 0 ? base : base + String(format: ".%02ld", ticks % 100)
}

struct Entry: Codable, Identifiable {
    var id = UUID()
    var date = Date()
    let event: String
    let before: Double
    let after: Double
    var task: String? = nil
}

@MainActor final class ClockModel: ObservableObject {
    enum Phase { case ready, running, paused, check }
    @Published var graphTab = 0
    @Published var phase = Phase.ready
    @Published var length = 300.0
    @Published var left = 300.0
    @Published var assist = false
    @Published var threshold = 15
    @Published var status = ""
    @Published var shortened = false
    var spans: [WorkSpan] = []
    var savedTotals: [String: Double] = [:]
    var spanStart: Double?
    @Published var liveSpan: WorkSpan?
    let defaults: UserDefaults
    @Published private(set) var task: String
    var canEditTask: Bool { phase == .ready || phase == .paused }
    func setTask(_ name: String) {
        guard canEditTask else { return }
        task = name.trimmingCharacters(in: .whitespacesAndNewlines)
        defaults.set(task, forKey: "activeTask")
    }
    @Published var history: [Entry]
    private let uptime: () -> Double
    init(defaults: UserDefaults = .standard, uptime: @escaping () -> Double = { ProcessInfo.processInfo.systemUptime }) {
        self.uptime = uptime
        self.defaults = defaults
        task = defaults.string(forKey: "activeTask") ?? ""
        spans = (try? JSONDecoder().decode([WorkSpan].self,
            from: defaults.data(forKey: "workSpans") ?? Data())) ?? []
        for span in spans { savedTotals[span.task, default: 0] += span.seconds }
        history = (try? JSONDecoder().decode([Entry].self,
        from: defaults.data(forKey: "checks") ?? Data())) ?? []
    }
    var deadline = 0.0
    var now: Double { uptime() }
    // Use the same whole-second reading as the countdown for early checks.
    var checkBase: Double { max(0, length - ceil(left)) }
    func preview(_ focused: Bool) -> Double {
        Rule.adjust(checkBase, focused: focused, early: left > 0)
    }
    private let camera = Camera()
    private var generation = 0
    private var presence = Presence()
    private var lastSample = 0.0
    private var watching = false

    func record(_ event: String, _ next: Double) {
        history.insert(Entry(event: event, before: phase == .check ? checkBase : length, after: next, task: task.isEmpty ? nil : task), at: 0)
        save()
    }
    func save() {
        defaults.set(try? JSONEncoder().encode(history), forKey: "checks")
    }
    func run() {
        guard phase != .running else { return }
        deadline = now + Double(left)
        beginSpan()
        phase = .running
        configure()
    }
    func pause() {
        tick()
        guard phase == .running else { return }
        finishSpan()
        phase = .paused
        configure()
    }
    func reset() {
        finishSpan()
        phase = .ready
        shortened = false
        length = 300.0
        left = length
        configure()
    }
    func tick() {
        guard phase == .running else { return }
        measure(now)
        left = max(0, deadline - now)
        if left == 0 { check() }
        else if watching && now - lastSample > 12 { unavailable() }
    }
    func check() {
        guard phase == .running || phase == .paused else { return }
        if phase == .running { left = max(0, deadline - now) }
        finishSpan()
        phase = .check
        configure()
        if defaults.bool(forKey: "chime") { NSSound(named: "Glass")?.play() }
        NSApp?.activate(ignoringOtherApps: true)
        NSApp?.requestUserAttention(.criticalRequest)
        NSApp?.windows.first(where: { $0.identifier?.rawValue.contains("focus") == true })?.makeKeyAndOrderFront(nil)
    }
    func answer(_ focused: Bool) {
        guard phase == .check else { return }
        let next = preview(focused)
        record(focused ? "Focused" : "Refocus", next)
        shortened = false
        length = next
        left = next
        run()
    }
    func unavailable() {
        assist = false
        configure()
        status = "Camera unavailable. Manual checks continue."
    }
    func configure() {
        generation += 1
        let token = generation
        camera.stop()
        watching = false
        status = ""
        guard assist else { return }
        if AVCaptureDevice.authorizationStatus(for: .video) == .notDetermined {
            status = "Waiting for permission"
            AVCaptureDevice.requestAccess(for: .video) { allowed in
                DispatchQueue.main.async {
                    guard self.generation == token else { return }
                    if allowed { self.configure() } else { self.unavailable() }
                }
            }
            return
        }
        guard AVCaptureDevice.authorizationStatus(for: .video) == .authorized else {
            unavailable()
            return
        }
        status = "Camera idle"
        guard phase == .running, !shortened, length >= Double(threshold * 60) else { return }
        presence = Presence()
        watching = true
        lastSample = now
        status = "Camera on · waiting for a face"
        camera.start { face in
            DispatchQueue.main.async {
                guard self.generation == token else { return }
                guard let face else { self.unavailable(); return }
                self.lastSample = self.now
                self.status = face ? "Camera on · face visible" : "Camera on · no face"
                if self.presence.sample(face: face, at: self.now) {
                    self.tick()
                    guard self.phase == .running else { return }
                    let next = Rule.adjust(self.length, focused: false)
                    self.record("Camera", next)
                    self.deadline -= Double(self.length - next)
                    self.length = next
                    self.shortened = true
                    self.configure()
                    self.tick()
                }
            }
        }
    }
}

