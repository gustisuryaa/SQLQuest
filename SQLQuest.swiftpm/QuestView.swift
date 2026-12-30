import SwiftUI

struct QuestView: View {
    @ObservedObject var questVM: QuestViewModel
    @ObservedObject var progressVM: GameProgressViewModel
    let isActive: Bool
    let onQuestFailed: (Quest) -> Void
    @State private var reset = false
    @State private var collapsed: Set<QuestDifficulty> = []

    @Environment(\.dynamicTypeSize) private var type

    var body: some View {
        GeometryReader { proxy in
            let wide = proxy.size.width >= 780 && !type.isAccessibilitySize
            HStack(spacing: 0) {
                if wide || questVM.currentPhase == .hub {
                    hub.frame(maxWidth: wide ? 396 : .infinity)
                }
                if wide { Divider() }
                if wide && questVM.currentPhase == .hub {
                    Lesson(maxWidth: 540) {
                        if let next = questVM.quests.firstIndex(where: { !progressVM.isCompleted($0) }) {
                            let item = questVM.quests[next]
                            Text("Quest \(next + 1) of \(questVM.quests.count)").foregroundStyle(.secondary)
                            Text(item.title).font(.title.bold())
                            Text(item.scenario).font(.title3)
                            Label("\(Int(item.difficulty.timeLimit)) seconds", systemImage: "timer")
                            Button("Start quest") { questVM.startQuest(at: next) }.buttonStyle(.borderedProminent)
                        } else {
                            Text("All quests complete").font(.title.bold())
                            Text("Choose a quest to play again.")
                        }
                    }
                } else if questVM.currentPhase == .summary {
                    summary
                } else if questVM.currentPhase != .hub, let quest = questVM.currentQuest {
                    QuestChallengeView(model: questVM, progress: progressVM, quest: quest)
                        .id(quest.id)
                        .disabled(questVM.currentPhase != .challenge)
                }
            }
            .background(DS.canvas)
            .navigationTitle("Practice")
        }
        .sheet(isPresented: Binding(get: { isActive && questVM.currentPhase == .feedback }, set: { _ in })) {
            feedback.interactiveDismissDisabled()
        }
        .confirmationDialog("Leave the current question?", isPresented: Binding(
            get: { questVM.pendingSwitch != nil }, set: { if !$0 { questVM.pendingSwitch = nil } }
        ), presenting: questVM.pendingSwitch) { index in
            Button("Start another quest") { questVM.startQuest(at: index) }
            Button("Cancel", role: .cancel) {}
        }
    }

    private var level: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(progressVM.level).font(.title2.bold())
            Text("\(progressVM.totalXP) XP · \(progressVM.currentStreak) correct in a row").font(.subheadline)
            ProgressView(value: progressVM.levelProgress).tint(.white).accessibilityLabel("Level progress")
                .padding(.top, 10)
            Text(progressVM.levelCaption).font(.footnote.weight(.medium))
        }
        .foregroundStyle(.white).padding(20)
        .background(alignment: .trailing) {
            ZStack {
                ForEach(0..<6) { index in
                    let size = CGFloat(100 + index * 31)
                    Circle().stroke(.white.opacity(0.22), lineWidth: 1.5).frame(width: size, height: size)
                }
            }.offset(x: 69).accessibilityHidden(true)
        }
        .background(LinearGradient(colors: [DS.deepBlue, Color(red: 0, green: 0.42, blue: 0.8)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing))
        .clipShape(RoundedRectangle(cornerRadius: 23))
    }

    private var hub: some View {
        List {
            Section {
                level.listRowInsets(EdgeInsets()).listRowBackground(Color.clear)
            }
            Section(questVM.currentPhase == .challenge ? "Current quest" : "Continue practice") {
                if questVM.currentPhase == .challenge, let current = questVM.currentQuest {
                    questButton(current, recommended: true)
                } else if let next = questVM.quests.first(where: { !progressVM.isCompleted($0) }) {
                    questButton(next, recommended: true)
                } else {
                    Text("All quests complete. Choose any question to practice again.")
                }

            }
            ForEach(questVM.quests.grouped(), id: \.0) { difficulty, group in
                Section {
                    if !collapsed.contains(difficulty) {
                        ForEach(group) { quest in questButton(quest, recommended: false) }
                    }
                } header: {
                    Button {
                        if !collapsed.insert(difficulty).inserted { collapsed.remove(difficulty) }
                    } label: {
                        HStack {
                            Text(difficulty.rawValue)
                            Spacer()
                            Text("\(group.filter { progressVM.isCompleted($0) }.count)/\(group.count)")
                            Image(systemName: collapsed.contains(difficulty) ? "chevron.right" : "chevron.down")
                        }.frame(minHeight: 44).contentShape(Rectangle())
                    }.buttonStyle(.plain)
                }
            }
        }
        .scrollContentBackground(.hidden)
        .textCase(nil)
        #if os(iOS)
        .listStyle(.insetGrouped)
        #endif
        .toolbar {
            Menu {
                Button("Reset progress", role: .destructive) { reset = true }.disabled(questVM.currentPhase != .hub)
            } label: { Label("Practice settings", systemImage: "gearshape") }
        }
        .confirmationDialog("Reset practice progress?", isPresented: $reset, titleVisibility: .visible) {
            Button("Erase progress", role: .destructive) { progressVM.resetProgress() }
            Button("Cancel", role: .cancel) {}
        } message: { Text("This removes your XP, streak and completed quests on this device.") }
    }

    private func questButton(_ quest: Quest, recommended: Bool) -> some View {
        let done = progressVM.isCompleted(quest)
        let active = questVM.currentPhase == .challenge && questVM.currentQuest?.id == quest.id
        return Button {
            if let index = questVM.quests.firstIndex(where: { $0.id == quest.id }) {
                if questVM.currentPhase == .challenge {
                    questVM.requestSwitch(to: index)
                } else {
                    if questVM.currentPhase == .summary { questVM.returnToHub() }
                    questVM.startQuest(at: index)
                }
            }
        } label: {
            HStack(spacing: 12) {
                Image(systemName: recommended ? "play.circle.fill" : (done ? "checkmark.circle.fill" : "circle"))
                    .foregroundColor(done ? .green : (recommended ? .accentColor : .secondary))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 4) {
                    Text(quest.title).font(.body.weight(.medium))
                    Text(quest.mechanic.rawValue)
                        .font(.subheadline).foregroundColor(recommended ? .accentColor : .secondary)
                }
                Spacer()
                if !active { Image(systemName: "chevron.right").font(.caption).foregroundStyle(.secondary) }
            }
            .padding(.vertical, 6).frame(minHeight: 44).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .listRowBackground(recommended ? Color.accentColor.opacity(0.1) : DS.surface)
        .accessibilityAddTraits(active ? .isSelected : [])
        .accessibilityValue(done ? "Completed" : "Not completed")
    }

    private var feedback: some View {
        Lesson(maxWidth: 540) {
            if let quest = questVM.currentQuest {
                Label(questVM.isCorrect ? "Correct" : (questVM.timeRemaining == 0 ? "Time’s up" : "Review your answer"),
                      systemImage: questVM.isCorrect ? "checkmark.circle" : "arrow.counterclockwise")
                    .font(.title2.bold())
                if questVM.isCorrect {
                    Text("+\(questVM.xpEarned) XP").font(.largeTitle.bold()).foregroundStyle(.green)
                    Text("\(progressVM.currentStreak) correct in a row")
                }
                if let clauses = quest.sqlClauses {
                    SQLCodeView(sql: questVM.correctSequence.map { clauses[$0] }.joined(separator: "\n"))
                } else {
                    Text(quest.correctJoin.rawValue).font(DS.code.bold())
                }
                Text(quest.explanation)
                if !questVM.isCorrect {
                    Button("Ask Tutor to explain") { onQuestFailed(quest) }
                    Button("Try again") { questVM.startQuest(at: questVM.currentQuestIndex) }
                        .buttonStyle(.borderedProminent)
                }
                Divider()
                Button(questVM.currentQuestIndex + 1 == questVM.quests.count ? "View results" : "Next quest") {
                    questVM.nextQuest()
                }.buttonStyle(.bordered)
                Button("Back to practice") { questVM.returnToHub() }
            }
        }
        #if os(macOS)
        .frame(minWidth: 460, minHeight: 540)
        #else
        .presentationDetents([.fraction(0.61), .large])
        .presentationDragIndicator(.visible)
        #endif
    }

    private var summary: some View {
        Lesson {
            Text("Session complete").font(.title2.bold())
            LabeledContent("Correct", value: "\(questVM.questsCorrect) of \(questVM.questsAttempted)")
            LabeledContent("Accuracy", value: "\(questVM.accuracy)%")
            LabeledContent("Earned", value: "\(questVM.sessionXP) XP")
            Divider()
            level
            Button("Back to practice") { questVM.returnToHub() }.buttonStyle(.borderedProminent)
        }.navigationTitle("Results")
    }
}
