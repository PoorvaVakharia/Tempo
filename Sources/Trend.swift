import SwiftUI

struct Trend: View {
    let history: [Entry]
    @State private var task: String?
    @State private var connect = false
    @State private var limited = false
    @State private var from = Date()
    @State private var until = Date()
    @State private var hover: Int?
    private let subjects = ["apes","econ","ap psych","english","cybersecurity","ap stat"]
    private let palette = [0x34A853,0xFBBC04,0xFF6D01,0x4285F4,0x000000,0xEA4335,0x8651B5,0x00888A,0xBB3479,0x795548]

    private var colors: [String: Color] {
        var result: [String: Color] = [:]
        var reserved = Set<Int>()
        let names = history.reversed().filter { $0.event != "Camera" }.map { $0.task ?? "" }
        for name in names {
            if let i = subjects.firstIndex(of: name.lowercased()) { reserved.insert(i) }
        }
        var slots = palette.indices.filter { !reserved.contains($0) }
        if slots.isEmpty { slots = Array(palette.indices) }
        var cursor = 0
        for name in names where result[name] == nil {
            if name.isEmpty { result[name] = .gray; continue }
            let index: Int
            if let match = subjects.firstIndex(of: name.lowercased()) { index = match }
            else { index = slots[cursor % slots.count]; cursor += 1 }
            let rgb = palette[index]
            result[name] = Color(red: Double(rgb >> 16)/255, green: Double((rgb >> 8) & 255)/255, blue: Double(rgb & 255)/255)
        }
        return result
    }

    private func label(_ name: String) -> String { name.isEmpty ? "Unassigned" : name }
    private var filters: some View {
        HStack {
            Picker("Assignment", selection: $task) {
                Text("All assignments").tag(nil as String?)
                ForEach(colors.keys.sorted(), id: \.self) { name in
                    Text(label(name)).tag(Optional(name))
                }
            }.labelsHidden().frame(width: 190)
            Toggle("Date range", isOn: $limited)
            if limited {
                DatePicker("From", selection: $from, in: ...until, displayedComponents: .date)
                DatePicker("To", selection: $until, in: from..., displayedComponents: .date)
            }
            Spacer()
            Button("Reset") { task = nil; limited = false; from = Date(); until = from }
        }
    }

    var body: some View {
        let entries = FocusSeries(history, task: task, dates: limited ? from...until : nil).entries
        let shades = colors
        VStack(alignment: .leading, spacing: 12) {
            filters
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("Focus Time vs. Focus Check #").font(.title3.weight(.medium))
                    Spacer()
                    Toggle("Connect dots", isOn: $connect).toggleStyle(.switch).controlSize(.small)
                }
                if entries.isEmpty {
                    ContentUnavailableView("No matching checks", systemImage: "chart.xyaxis.line",
                        description: Text("Answer a focus check or reset your filters."))
                } else {
                    let names = Set(entries.map { $0.task ?? "" }).sorted()
                    ScrollView(.horizontal) {
                        HStack(spacing: 16) {
                            ForEach(names, id: \.self) { name in
                                HStack(spacing: 5) {
                                    Circle().fill(shades[name] ?? pine).frame(width: 9, height: 9)
                                    Text(label(name)).font(.callout)
                                }
                            }
                        }
                    }.frame(height: 24)
                    plot(entries, shades)
                    if let i = hover, entries.indices.contains(i) {
                        let item = entries[i]
                        Text("#\(i+1)   ·   \(label(item.task ?? ""))   ·   \(item.date.formatted())   ·   \(item.event)   ·   \(FocusSeries.minutes(item), specifier: "%.2f") min")
                            .lineLimit(1).minimumScaleFactor(0.75)
                    } else {
                        Text("\(entries.count) checks   ·   Hover over a point for its assignment, date and interval.")
                    }
                }
            }.padding(20).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .background(.white, in: RoundedRectangle(cornerRadius: 18))
            Text("Focus time is the next interval set by each answer. Checks are numbered within the selection.").font(.callout)
        }
    }

    private func plot(_ entries: [Entry], _ shades: [String: Color]) -> some View {
        let values = entries.map(FocusSeries.minutes)
        let step = max(1, ceil((values.max() ?? 1)/5))
        let last = entries.count - 1
        return GeometryReader { area in
            let w = max(1, Double(area.size.width) - 86)
            let h = max(1, Double(area.size.height) - 58)
            let dx = w / Double(max(1,last))
            let x: (Int) -> Double = { 68 + (last == 0 ? w/2 : Double($0)*dx) }
            let y: (Double) -> Double = { 10 + h*(1 - $0/(step*5)) }
            let ticks = min(last, 8)
            ZStack(alignment: .topLeading) {
                Canvas { context, _ in
                    for i in 0...5 {
                        let level = Double(i)*step
                        let height = y(level)
                        context.fill(Path(CGRect(x: 62,y: height,width: w+12,height: 1)), with: .color(.gray.opacity(i == 0 ? 0.65 : 0.22)))
                        context.draw(Text(String(format:"%.2f",level)).font(.caption),at: CGPoint(x: 55,y: height),anchor: .trailing)
                    }
                    for t in 0...ticks {
                        let index = t*last/max(ticks,1)
                        context.fill(Path(CGRect(x:x(index),y:10,width:1,height:h)),with:.color(.gray.opacity(0.18)))
                        context.draw(Text(String(index+1)).font(.caption),at:CGPoint(x:x(index),y:h+25))
                    }
                    for i in entries.indices {
                        let name = entries[i].task ?? ""
                        let color = shades[name] ?? pine
                        let point = CGPoint(x:x(i),y:y(values[i]))
                        if connect && i > 0 && entries[i-1].task == entries[i].task {
                            var line = Path()
                            line.move(to: CGPoint(x:x(i-1),y:y(values[i-1])))
                            line.addLine(to: point)
                            context.stroke(line,with:.color(color.opacity(0.8)),lineWidth:1.6)
                        }
                        let radius = hover == i ? 6.0 : min(4,max(1.5,dx*0.35))
                        let dot = Path(ellipseIn: CGRect(x:Double(point.x)-radius,y:Double(point.y)-radius,width:radius*2,height:radius*2))
                        context.fill(dot,with:.color(color))
                        context.stroke(dot,with:.color(.white),lineWidth:0.7)
                    }
                }.contentShape(Rectangle()).onContinuousHover { state in
                    if case .active(let p) = state { hover = min(last,max(0,Int(((Double(p.x)-68)/dx).rounded()))) }
                    else { hover = nil }
                }
                Text("Focus Time (minutes)").rotationEffect(.degrees(-90)).position(x: 8,y:h/2+10)
                Text("Focus Check #").position(x:68+w/2,y:h+46)
            }.font(.callout)
        }
    }
}
