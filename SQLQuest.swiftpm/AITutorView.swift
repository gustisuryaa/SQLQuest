import SwiftUI

struct AITutorView: View {
    @ObservedObject var vm: AITutorViewModel
    let join: JoinType
    @ObservedObject var multi: MultiTableViewModel
    let navigate: (AppSection) -> Void
    @Environment(\.dynamicTypeSize) private var type
    @State private var clear = false
    @State private var draftKey = ""

    var body: some View {
        GeometryReader { proxy in
            let wide = proxy.size.width >= 800 && !type.isAccessibilitySize
            HStack(alignment: .top, spacing: 20) {
                conversation(wide: wide)
                    .background(DS.canvas, in: RoundedRectangle(cornerRadius: wide ? 24 : 0))
                if wide {
                    Lesson(maxWidth: 560) {
                        Text("Current example").font(.title2.bold())
                        Text("Students → Enrollments → Courses").foregroundStyle(.secondary)
                        SQLCodeView(sql: multi.generatedSQL)
                        trace
                    }
                }
            }
            .padding(wide ? 20 : 0)
            .background(DS.surface)
        }
        .navigationTitle("Tutor")
        .onChange(of: vm.showKeyEntry) { open in if open { draftKey = vm.apiKey } }
    }

    private var trace: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Trace Carol’s row").font(.headline)
            DataTable(headers: ["Step", "Result"], rows: multi.carolTrace)
            Button("Open in 3 Tables") { navigate(.advanced) }
                .buttonStyle(.borderedProminent).controlSize(.large)
        }
    }

    private func conversation(wide: Bool) -> some View {
        VStack(spacing: 0) {
            HStack {
                Text(vm.apiKey.isEmpty ? "Offline simulation" : "Claude API")
                    .foregroundStyle(.secondary)
                Spacer()
                Button(join.rawValue) { navigate(.exploration) }
                    .accessibilityHint("Open this example in Explore")
            }.font(.subheadline).padding()
            Divider()
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: DS.section) {
                        if vm.messages.isEmpty {
                            Text("What would you like to understand?").font(.title2.bold())
                            if let quest = vm.context.lastFailedQuest {
                                Button("Review \(quest.title)") { vm.explainFailedQuest(quest) }
                            }
                            VStack(alignment: .leading, spacing: 8) {
                                ForEach(vm.suggestions, id: \.label) { suggestion in
                                    Button { vm.sendSuggestion(suggestion.prompt) } label: {
                                        Label(suggestion.label, systemImage: suggestion.icon)
                                            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                                            .contentShape(Rectangle())
                                    }
                                    Divider()
                                }
                            }.buttonStyle(.plain)
                        }
                        ForEach(vm.messages) { message in
                            TutorMessage(message: message)
                            if let rows = message.trace, !wide || rows != multi.carolTrace {
                                DataTable(headers: ["Step", "Carol’s row"], rows: rows)
                                Button("Open in 3 Tables") { navigate(.advanced) }
                                    .buttonStyle(.borderedProminent)
                            }
                            if message.isError && vm.messages.last?.id == message.id {
                                Button("Retry") { vm.retry() }.disabled(vm.isLoading)
                            }
                        }
                        if !wide && !vm.messages.isEmpty && !vm.isLoading && vm.messages.last?.trace == nil {
                            DisclosureGroup("Trace the three-table example") { trace.padding(.vertical) }
                        }
                        if vm.isLoading { ProgressView("Preparing a reply…") }
                        Color.clear.frame(height: 1).id("end")
                    }
                    .padding().frame(maxWidth: 720).frame(maxWidth: .infinity)
                }
                .onAppear { if !vm.messages.isEmpty { proxy.scrollTo("end") } }
                .onChange(of: vm.messages.count) { _ in proxy.scrollTo("end") }
                .onChange(of: vm.isLoading) { _ in proxy.scrollTo("end") }
            }
            HStack(alignment: .bottom) {
                TextField("Ask about this query", text: $vm.inputText, axis: .vertical)
                    .textFieldStyle(.plain).lineLimit(1...5).padding(.vertical, 12)
                    .onSubmit { vm.send() }
                Button { vm.send() } label: {
                    Image(systemName: "arrow.up.circle.fill").font(.title2).frame(width: 44, height: 44)
                }
                .buttonStyle(.plain).foregroundStyle(.tint)
                .accessibilityLabel("Send question")
                .disabled(vm.isLoading || vm.inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            .padding(.leading, 18).padding(.trailing, 4).padding(.vertical, 4)
            .background(DS.surface, in: RoundedRectangle(cornerRadius: 27))
            .overlay(RoundedRectangle(cornerRadius: 27).stroke(.secondary.opacity(0.18)))
            .padding().frame(maxWidth: 740)
        }
        .toolbar {
            Menu {
                Button("New practice scenario") { vm.generateCustomScenario() }.disabled(vm.isLoading)
                if let quest = vm.context.lastFailedQuest {
                    Button("Review \(quest.title)") { vm.explainFailedQuest(quest) }.disabled(vm.isLoading)
                }
                Button("Configure API key") { draftKey = vm.apiKey; vm.showKeyEntry = true }.disabled(vm.isLoading)
                Button("Clear chat", role: .destructive) { clear = true }.disabled(vm.isLoading || vm.messages.isEmpty)
            } label: { Label("Tutor options", systemImage: "ellipsis.circle") }
        }
        .confirmationDialog("Clear this conversation?", isPresented: $clear, titleVisibility: .visible) {
            Button("Clear chat", role: .destructive) { vm.clearChat() }
        }
        .sheet(isPresented: $vm.showKeyEntry, onDismiss: { draftKey = "" }) {
            NavigationStack {
                Form {
                    Section("Anthropic API key") {
                        SecureField("API key", text: $draftKey)
                        Text("The key stays in memory for this session. Live questions send chat history and learning context to Anthropic. Clear the chat first to keep earlier messages offline.")
                            .font(.footnote)
                        Button("Use offline simulation") { vm.apiKey = ""; vm.showKeyEntry = false }
                    }
                }
                #if os(macOS)
                .padding().frame(minWidth: 420, minHeight: 320)
                #endif
                .navigationTitle("Tutor settings")
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel") { vm.showKeyEntry = false }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Save") {
                            vm.apiKey = draftKey.trimmingCharacters(in: .whitespacesAndNewlines)
                            vm.showKeyEntry = false
                        }
                    }
                }
            }
        }
    }
}

private struct TutorMessage: View {
    let message: ChatMessage
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if message.role != "user" {
                Text("SQLQuest Tutor").font(.subheadline.bold()).foregroundStyle(.tint)
            }
            if message.isError {
                Label(message.content, systemImage: "exclamationmark.triangle")
            } else if message.role == "user" {
                Text(message.content).textSelection(.enabled)
                    .padding(14).foregroundStyle(.white)
                    .background(DS.deepBlue, in: RoundedRectangle(cornerRadius: 20))
                    .padding(.leading, 42).frame(maxWidth: .infinity, alignment: .trailing)
                    .accessibilityLabel("You: " + message.content)
            } else {
                let parts = message.content.components(separatedBy: "```")
                ForEach(parts.indices, id: \.self) { i in
                    if i % 2 == 1 {
                        let code = parts[i].trimmingCharacters(in: .whitespacesAndNewlines)
                        SQLCodeView(sql: code.lowercased().hasPrefix("sql\n") ? String(code.dropFirst(4)) : code)
                    } else if !parts[i].isEmpty {
                        Text(LocalizedStringKey(parts[i])).textSelection(.enabled)
                    }
                }
            }
        }
    }
}
