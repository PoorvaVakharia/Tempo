import Foundation

@main struct SessionTests {
    @MainActor static func main() {
        let suite = "tempo.tests." + UUID().uuidString
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        var time = 0.0
        let model = ClockModel(defaults: defaults, uptime: { time })
        model.setTask(" MGT 103 Class ")
        model.run()
        model.setTask("blocked")
        precondition(model.task == "MGT 103 Class")
        model.pause()
        precondition(model.phase == .paused)
        model.run()
        time += model.length
        model.tick()
        model.setTask("blocked at check")
        model.answer(true)
        model.answer(true)
        precondition(model.length == 375 && model.history.count == 1)
        model.pause()
        model.setTask("Essay")
        model.run()
        time += model.length
        model.tick()
        model.answer(false)
        precondition(model.length == 282 && model.left == 282)
        model.reset()
        precondition(model.phase == .ready && model.left == 300)
        precondition(ClockModel(defaults: defaults).history.count == 2)
        let loaded = ClockModel(defaults: defaults)
        precondition(loaded.task == "Essay")
        precondition(loaded.history.map(\.task) == ["Essay", "MGT 103 Class"])
        loaded.setTask("")
        precondition(loaded.history.first?.task == "Essay")
        model.run()
        time += 105
        model.pause()
        time += 1200
        model.check()
        precondition(model.checkBase == 105 && model.preview(true) == 131.25)
        precondition(stamp(model.preview(false)) == "01:18.75")
        model.answer(false)
        precondition(model.left == 78.75 && model.history.first?.before == 105)
        time += 78.5
        model.tick()
        precondition(model.phase == .running)
        time += 0.25
        model.tick()
        precondition(model.phase == .check && model.preview(false) == 60)
        model.reset()
        model.run()
        time += 105.3
        model.check()
        precondition(model.preview(false) == 78.75)
        precondition(model.totals["MGT 103 Class"] == 300)
        precondition(abs(model.totals["Essay"]! - (375 + 105 + 78.75 + 105.3)) < 0.001)
        model.clearData()
        model.reset()
        model.setTask("A")
        model.run()
        time += 32
        model.pause()
        time += 900
        model.setTask("B")
        model.run()
        time += 400
        model.tick()
        time += 600
        model.answer(true)
        time += 25
        model.reset()
        precondition(model.totals == ["A":32,"B":293])
        precondition(ClockModel(defaults: defaults).totals == model.totals)
        precondition(model.csv().contains("Active,268.0"))
        model.setTask("=A,1")
        model.run()
        time += 10
        precondition(model.csv().contains("'=A,1"))
        model.clearData()
        time += 7
        model.pause()
        precondition(model.totals == ["=A,1":7])
        let day = Calendar.current.startOfDay(for: Date())
        let tomorrow = Calendar.current.date(byAdding: .day, value: 1, to: day)!
        let sample = [
            Entry(date: tomorrow, event: "Focused", before: 300, after: 375, task: "APES"),
            Entry(date: tomorrow.addingTimeInterval(-1), event: "Refocus", before: 300, after: 225, task: "Econ"),
            Entry(date: day, event: "Camera", before: 300, after: 225, task: "APES"),
            Entry(date: day, event: "Focused", before: 300, after: 375, task: "APES")]
        let today = FocusSeries(sample, task: nil, dates: day...day)
        precondition(today.entries.map(FocusSeries.minutes) == [6.25,3.75])
        precondition(FocusSeries(sample, task: "APES", dates: day...day).entries.count == 1)
        precondition(FocusSeries(sample, task: "APES", dates: nil).entries.count == 2)
        precondition(FocusSeries(sample, task: "Econ", dates: tomorrow...tomorrow).entries.isEmpty)
        print("Session and focus graph checks passed")
    }
}
