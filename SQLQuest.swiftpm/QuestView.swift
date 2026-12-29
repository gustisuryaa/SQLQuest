import SwiftUI

struct QuestView: View {
    @ObservedObject var questVM: QuestViewModel
    @ObservedObject var progressVM: GameProgressViewModel
    let onQuestFailed: (Quest) -> Void
    @State private var reset = false
    @State private var collapsed: Set<QuestDifficulty> = []

    var body: some View {
        Group {
            switch questVM.currentPhase {
            case .hub: hub
            case .challenge:
                if let quest = questVM.currentQuest {
                    QuestChallengeView(model: questVM, progress: progressVM, quest: quest)
                }
            case .feedback: feedback
            case .summary: summary
            }
        }
    }

    private var level: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(progressVM.level, systemImage: progressVM.levelInfo.icon).font(.headline)
            ProgressView(value: progressVM.levelProgress).accessibilityLabel("Level progress")
            Text("\(progressVM.totalXP) XP · \(progressVM.currentStreak) correct in a row")
                .font(.subheadline).foregroundStyle(.secondary)
        }
        .padding(.vertical, 8)
    }

    private var hub: some View {
        List {
            Section {
                level
                if let next = questVM.quests.first(where: { !progressVM.isCompleted($0) }) {
                    questButton(next, recommended: true)
                } else {
                    Text("All quests complete. Choose any question to practice again.")
                }
            } header: {
                Text("\(questVM.quests.filter { progressVM.isCompleted($0) }.count) of \(questVM.quests.count) completed")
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
        .navigationTitle("Practice")
        .toolbar {
            Menu {
                Button("Reset progress", role: .destructive) { reset = true }
            } label: { Label("Practice settings", systemImage: "gearshape") }
        }
        .confirmationDialog("Reset practice progress?", isPresented: $reset, titleVisibility: .visible) {
            Button("Erase progress", role: .destructive) { progressVM.resetProgress() }
            Button("Cancel", role: .cancel) {}
        } message: { Text("This removes your XP, streak and completed quests on this device.") }
    }

    private func questButton(_ quest: Quest, recommended: Bool) -> some View {
        let done = progressVM.isCompleted(quest)
        return Button {
            if let index = questVM.quests.firstIndex(where: { $0.id == quest.id }) {
                questVM.startQuest(at: index)
            }
        } label: {
            HStack(spacing: 12) {
                Image(systemName: recommended ? "play.circle.fill" : (done ? "checkmark.circle.fill" : "circle"))
                    .foregroundColor(done ? .green : (recommended ? .accentColor : .secondary))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 4) {
                    Text(quest.title).font(.body.weight(.medium))
                    Text(recommended ? "Continue practice" : quest.mechanic.rawValue)
                        .font(.subheadline).foregroundColor(recommended ? .accentColor : .secondary)
                }
                Spacer()
                Image(systemName: "chevron.right").font(.caption).foregroundStyle(.secondary)
            }
            .padding(.vertical, 6).frame(minHeight: 44).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityValue(done ? "Completed" : "Not completed")
    }

    private var feedback: some View {
        Lesson {
            if let quest = questVM.currentQuest {
                Label(questVM.isCorrect ? "Correct" : (questVM.timeRemaining == 0 ? "Time’s up" : "Review your answer"),
                      systemImage: questVM.isCorrect ? "checkmark.circle" : "arrow.counterclockwise")
                    .font(.title2.bold())
                if questVM.isCorrect {
                    Text("+\(questVM.xpEarned) XP · \(progressVM.currentStreak) correct in a row")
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
        }.navigationTitle("Feedback")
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
