import SwiftUI
import UniformTypeIdentifiers

struct Insights: View {
    @ObservedObject var model: ClockModel
    private var tab: Int { model.graphTab }
    private var checks: Bool { tab == 2 }
    @State private var message = ""

    private func export() {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.commaSeparatedText]
        panel.nameFieldStringValue = "Tempo-focus.csv"
        panel.begin { result in
            guard result == .OK, let url = panel.url else { return }
            do {
                try model.csv().write(to: url, atomically: true, encoding: .utf8)
                message = "Saved " + url.lastPathComponent
            } catch { message = error.localizedDescription }
        }
    }

    var body: some View {
        let totals = model.totals
        let answers = Dictionary(grouping: model.history.filter { $0.event != "Camera" }) { $0.task ?? "" }
        let values = checks ? answers.mapValues { Double($0.count) } : totals
        let peak = max(1, values.values.max() ?? 0)
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                Text("Graphs and Export").font(.largeTitle.bold())
                Spacer()
                Button("Export CSV", systemImage: "square.and.arrow.up", action: export)
                    .buttonStyle(.plain).padding(.horizontal, 14).padding(.vertical, 9).foregroundStyle(.white).background(pine, in: Capsule()).disabled(totals.isEmpty && model.history.isEmpty)
            }
            HStack {
                ForEach([0, 1, 2], id: \.self) { option in
                    Button {
                        model.graphTab = option
                    } label: {
                        Text(["Focus trend", "Active time", "Check-in answers"][option])
                            .font(.headline).frame(maxWidth: .infinity).padding(.vertical, 9)
                            .foregroundStyle(tab == option ? Color.white : pine)
                            .background(tab == option ? pine : Color.white, in: Capsule())
                            .contentShape(Capsule())
                    }.buttonStyle(.plain)
                    .accessibilityAddTraits(tab == option ? .isSelected : [])
                }
            }
            if tab == 0 { Trend(history: model.history) } else {
            Text(checks ? "All saved answers   •   Green = Focused   /   Orange = Refocus" :
                "Total   " + duration(totals.values.reduce(0,+)) + "    •    Hours : minutes : seconds")
                .font(.headline).monospacedDigit()
            ScrollView {
                LazyVStack(spacing: 18) {
                    if values.isEmpty {
                        Text(checks ? "Answer a check to see your graph." : "Start a timer to track active time.")
                            .padding(.top, 75)
                    }
                    ForEach(values.keys.sorted { values[$0]! > values[$1]! }, id: \.self) { name in
                        let count = values[name] ?? 0
                        let yes = answers[name]?.filter { $0.event == "Focused" }.count ?? 0
                        VStack(spacing: 7) {
                            HStack {
                                Text(name.isEmpty ? "Unassigned" : name).bold()
                                Spacer()
                                Text(checks ? "\(yes) focused · \(Int(count)-yes) refocus" : duration(count))
                                    .monospacedDigit().fixedSize()
                            }
                            GeometryReader { area in
                                ZStack(alignment: .leading) {
                                    Capsule().fill(pine.opacity(0.08))
                                    HStack(spacing: 0) {
                                        pine.frame(width: area.size.width * (checks ? Double(yes) : count) / peak)
                                        if checks {
                                            Color.orange.frame(width: area.size.width * (count - Double(yes)) / peak)
                                        }
                                    }.clipShape(Capsule())
                                }
                            }.frame(height: 14).accessibilityHidden(true)
                        }
                    }
                }.padding(18)
            }.background(.white, in: RoundedRectangle(cornerRadius: 18))
            Text("Active time excludes pauses and time spent answering. Older checks have no recorded active time. CSV includes all saved checks, camera adjustments and timed work.").font(.callout)
            }
            if !message.isEmpty { Text(message).font(.caption.bold()) }
        }.padding(28).frame(width: 790, height: 595).background(paper)
            .foregroundStyle(pine).tint(pine).preferredColorScheme(.light)
    }
}
