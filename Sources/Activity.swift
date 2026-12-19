import Foundation

struct WorkSpan: Codable {
    let start: Date
    let task: String
    var seconds: Double
}

func duration(_ value: Double) -> String {
    let s = Int(value)
    return String(format: "%02ld:%02ld:%02ld", s / 3600, s / 60 % 60, s % 60)
}

extension ClockModel {
    var totals: [String: Double] {
        var result = savedTotals
        if let liveSpan { result[liveSpan.task, default: 0] += liveSpan.seconds }
        return result
    }

    func beginSpan() {
        spanStart = deadline - left
        liveSpan = WorkSpan(start: Date(), task: task, seconds: 0)
    }

    func measure(_ instant: Double) {
        guard let start = spanStart, var span = liveSpan else { return }
        let seconds = max(span.seconds, min(instant, deadline) - start)
        let checkpoint = Int(seconds / 5) > Int(span.seconds / 5)
        span.seconds = seconds
        liveSpan = span
        if checkpoint { persistSpans() }
    }

    func finishSpan() {
        measure(now)
        if let span = liveSpan, span.seconds > 0 {
            spans.append(span)
            savedTotals[span.task, default: 0] += span.seconds
        }
        liveSpan = nil
        spanStart = nil
        persistSpans()
    }

    func persistSpans() {
        let all = spans + (liveSpan.map { [$0] } ?? [])
        defaults.set(try? JSONEncoder().encode(all), forKey: "workSpans")
    }

    func clearData() {
        history.removeAll()
        spans.removeAll()
        savedTotals.removeAll()
        liveSpan = nil
        spanStart = nil
        if phase == .running {
            spanStart = now
            liveSpan = WorkSpan(start: Date(), task: task, seconds: 0)
        }
        save()
        persistSpans()
    }

    func csv() -> String {
        measure(now)
        let iso = ISO8601DateFormatter()
        iso.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        func quote(_ value: String) -> String {
            let safe = value.first.map { "=+-@\t\r\n".contains($0) } == true ? "'" + value : value
            return "\"" + safe.replacingOccurrences(of: "\"", with: "\"\"") + "\""
        }
        var rows: [(Date,String)] = []
        for span in spans + (liveSpan.map { [$0] } ?? []) {
            let end = span.start.addingTimeInterval(span.seconds)
            rows.append((span.start, [iso.string(from: span.start),iso.string(from: end),
                quote(span.task),"Active",String(span.seconds),"",""].joined(separator: ",")))
        }
        for item in history {
            rows.append((item.date, [iso.string(from: item.date),"",quote(item.task ?? ""),
                quote(item.event),"",String(item.before),String(item.after)].joined(separator: ",")))
        }
        return "timestamp_utc,end_utc,assignment,event,active_seconds,check_base_seconds,next_seconds\r\n"
            + rows.sorted { $0.0 < $1.0 }.map { $0.1 }.joined(separator: "\r\n") + "\r\n"
    }
}

struct FocusSeries {
    let entries: [Entry]
    init(_ history: [Entry], task: String?, dates: ClosedRange<Date>?, calendar: Calendar = .current) {
        let start = dates.map { calendar.startOfDay(for: $0.lowerBound) }
        let end = dates.flatMap { calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: $0.upperBound)) }
        entries = history.reversed().filter { item in
            guard item.event == "Focused" || item.event == "Refocus" else { return false }
            if let task, task != (item.task ?? "") { return false }
            if let start, item.date < start { return false }
            if let end, item.date >= end { return false }
            return true
        }
    }

    static func minutes(_ item: Entry) -> Double { item.after / 60 }
}
