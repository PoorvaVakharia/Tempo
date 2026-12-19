import SwiftUI

let pine = Color(red: 0.07, green: 0.24, blue: 0.21)
private let lime = Color(red: 0.84, green: 0.95, blue: 0.61)
let paper = Color(red: 0.97, green: 0.97, blue: 0.93)

struct Home: View {
    @ObservedObject var model: ClockModel
    @State private var editing = false
    @State private var draft = ""
    @FocusState private var typing: Bool

    private func finishEditing() {
        if editing { model.setTask(draft) }
        editing = false
        typing = false
    }

    private var taskBar: some View {
        HStack(spacing: 8) {
            Group {
                if editing && model.canEditTask {
                    TextField("What’s one thing to work on?", text: $draft)
                        .textFieldStyle(.plain).focused($typing)
                        .onAppear { typing = true }
                        .onSubmit { finishEditing() }
                        .onExitCommand { editing = false }
                } else {
                    Text(model.task.isEmpty ? "Choose a task" : model.task)
                        .lineLimit(1).truncationMode(.middle)
                        .help(model.task)
                        .onTapGesture {
                            if model.canEditTask { draft = model.task; editing = true }
                        }
                }
            }
            .frame(maxWidth: .infinity).multilineTextAlignment(.center)
            .font(.title3.weight(.medium)).foregroundStyle(.white)
            if model.canEditTask {
                Button {
                    if editing { finishEditing() }
                    else { draft = model.task; editing = true }
                } label: {
                    Label(editing ? "Done" : "Edit", systemImage: editing ? "checkmark" : "pencil")
                        .font(.callout.bold()).foregroundStyle(lime)
                }.buttonStyle(.plain)
            } else {
                Label("Locked", systemImage: "lock.fill").font(.caption).foregroundStyle(lime)
                    .help("Pause the timer to edit your task.")
            }
        }
        .padding(.horizontal, 16).frame(height: 42)
        .background(.white.opacity(0.11), in: Capsule())
        .environment(\.colorScheme, .dark)
    }
    @Environment(\.openWindow) private var openWindow
    @State private var clear = false
    @State private var reset = false
    @AppStorage("chime") var chime = false
    var checking: Bool { model.phase == .check }

    var body: some View {
        VStack(spacing: 22) {
            HStack {
                Image(systemName: "timer").font(.title)
                Text("Tempo").font(.system(size: 25, weight: .bold, design: .rounded))
                Spacer()
                Button("Graphs and Export", systemImage: "chart.xyaxis.line") { model.graphTab = 0; openWindow(id: "insights") }
                    .buttonStyle(.bordered)
                Toggle("Chime", isOn: $chime).toggleStyle(.switch).controlSize(.small)
                Divider().frame(height: 18)
                Button("Reset timer", systemImage: "arrow.counterclockwise") { reset = true }
                    .buttonStyle(.plain).disabled(model.phase == .ready)
            }
            HStack(spacing: 20) {
                VStack(spacing: 18) {
                    taskBar
                    ZStack {
                        Circle().stroke(.white.opacity(0.14), lineWidth: 12)
                        Circle().trim(from: 0, to: checking ? 1 : Double(model.left)/Double(model.length))
                            .stroke(lime, style: StrokeStyle(lineWidth: 12, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                        VStack(spacing: 8) {
                            Text(checking ? "CHECK-IN" : model.phase == .paused ? "PAUSED" : "NEXT CHECK")
                                .tracking(2).font(.caption.bold()).foregroundStyle(lime)
                            Text(checking ? "Were you\nfocused?" : stamp(ceil(model.left)))
                                .font(.system(size: checking ? 36 : 66, weight: .medium, design: .rounded))
                                .foregroundStyle(.white).monospacedDigit().multilineTextAlignment(.center).minimumScaleFactor(0.45)
                                .lineLimit(checking ? 2 : 1).frame(width: 230)
                            Text(checking ? stamp(model.checkBase) + " elapsed" : "of " + stamp(model.length))
                                .foregroundStyle(.white.opacity(0.8))
                        }
                    }.frame(width: 284, height: 284).padding(8)
                    Text(model.shortened ? "Camera shortened this interval by 25%." :
                            checking ? "Your answer sets the next interval." : "A quick check-in, then back to your task.")
                        .foregroundStyle(.white.opacity(0.85))
                    HStack {
                        if checking {
                            action("Yes · " + stamp(model.preview(true)), true) { model.answer(true) }
                            action("No · " + stamp(model.preview(false)), false) { model.answer(false) }
                        } else {
                            action(model.phase == .running ? "Pause" : model.phase == .ready ? "Start focus" : "Resume", true) {
                                if model.phase == .running { model.pause() } else { finishEditing(); model.run() }
                            }
                            if model.phase != .ready { action("Check in now", false) { finishEditing(); model.check() } }
                        }
                    }
                }.padding(30).frame(width: 428, height: 520).background(pine, in: RoundedRectangle(cornerRadius: 30))
                VStack(spacing: 16) {
                    VStack(alignment: .leading, spacing: 11) {
                        Toggle("Camera assist", isOn: $model.assist).toggleStyle(.switch).font(.headline)
                            .onChange(of: model.assist) { model.configure() }
                        Picker("Intervals from", selection: $model.threshold) {
                            ForEach([5,10,15,20,30], id: \.self) { Text("\($0) min").tag($0) }
                        }.onChange(of: model.threshold) { model.configure() }
                        Text("After seeing a face, 30 seconds without one shortens the interval once by 25%. Presence doesn’t measure focus.")
                            .fixedSize(horizontal: false, vertical: true)
                        Label(model.status.isEmpty ? "On device · no recordings" : model.status, systemImage: "lock")
                            .font(.caption.weight(.medium)).fixedSize(horizontal: false, vertical: true)
                    }.padding(20).background(lime.opacity(0.48), in: RoundedRectangle(cornerRadius: 22))
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("Recent checks").font(.headline)
                            Spacer()
                            Button("Clear") { clear = true }.disabled(model.history.isEmpty && model.totals.isEmpty)
                        }
                        Label(model.task.isEmpty ? "No active task" : model.task, systemImage: "scope")
                            .font(.callout.bold()).lineLimit(1).help(model.task)
                        let totals = model.totals
                        if !totals.isEmpty {
                            Text("Active time by assignment").font(.caption.bold())
                            ScrollView {
                                VStack(spacing: 5) {
                                    ForEach(totals.keys.sorted { a,b in
                                        if a == b { return false }
                                        if a == model.task { return true }
                                        if b == model.task { return false }
                                        return a < b
                                    }, id: \.self) { name in
                                        HStack {
                                            Text(name.isEmpty ? "Unassigned" : name).lineLimit(1).help(name)
                                            Spacer()
                                            Text(duration(totals[name] ?? 0)).monospacedDigit().bold()
                                        }
                                    }
                                }
                            }.frame(height: CGFloat(min(3, totals.count) * 22))
                            Divider()
                        }
                        if model.history.isEmpty && totals.isEmpty {
                            Spacer()
                            Image(systemName: "chart.xyaxis.line").font(.largeTitle)
                            Text("Your first check starts here.").bold()
                            Text("Yes adds 25%. No takes off 25%. You’ll always have at least one minute.").fixedSize(horizontal: false, vertical: true)
                            Spacer()
                        } else {
                            ScrollView {
                                LazyVStack {
                                    ForEach(model.history.prefix(50)) { item in
                                        VStack(alignment: .leading, spacing: 4) {
                                            if let name = item.task {
                                                Text(name).lineLimit(1).font(.callout.bold()).help(name)
                                            }
                                            HStack {
                                            VStack(alignment: .leading) {
                                                Text(item.event).bold()
                                                Text(item.date, format: .dateTime.month().day().hour().minute()).font(.caption2)
                                            }
                                            Spacer()
                                            Text(stamp(item.before) + " → " + stamp(item.after)).monospacedDigit().lineLimit(1).minimumScaleFactor(0.72)
                                            }
                                        }.padding(.vertical, 4)
                                        Divider()
                                    }
                                }
                            }
                        }
                    }.padding(20).frame(maxHeight: .infinity).background(.white, in: RoundedRectangle(cornerRadius: 22))
                }.frame(width: 288, height: 520)
            }
        }.padding(28).foregroundStyle(pine).background(paper).tint(pine).preferredColorScheme(.light)
        .confirmationDialog("Clear all checks and assignment totals?", isPresented: $clear) {
            Button("Clear checks and time", role: .destructive) { model.clearData() }
        }
        .confirmationDialog("Restart at five minutes?", isPresented: $reset) {
            Button("Reset timer", role: .destructive) { editing = false; model.reset() }
        }
    }

    func action(_ label: String, _ primary: Bool, perform: @escaping () -> Void) -> some View {
        Button(action: perform) {
            Text(label).font(.headline).frame(maxWidth: .infinity).frame(height: 48)
                .foregroundStyle(primary ? pine : .white)
                .background(primary ? lime : .white.opacity(0.14), in: Capsule())
                .contentShape(Capsule())
        }.buttonStyle(.plain)
    }
}
