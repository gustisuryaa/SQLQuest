import SwiftUI

struct QuestChallengeView: View {
    @ObservedObject var model: QuestViewModel
    @ObservedObject var progress: GameProgressViewModel
    let quest: Quest

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                ProgressView(value: model.timeRemaining, total: quest.difficulty.timeLimit)
                    .tint(model.timeRemaining < 10 ? .orange : .accentColor)
                    .accessibilityHidden(true)
                Label("\(Int(ceil(model.timeRemaining)))s", systemImage: "timer")
                    .monospacedDigit().font(.subheadline)
            }
            .padding(.horizontal).frame(maxWidth: 760)
            Lesson {
                Text("\(quest.difficulty.rawValue) · \(quest.mechanic.rawValue)").foregroundStyle(.secondary)
                Text(quest.title).font(.title2.bold())
                Text(quest.scenario)
                if quest.mechanic == .sequenceOrder {
                    sequence
                } else {
                    if let snapshot = quest.resultSnapshot {
                        DataTable(headers: JoinedResult.headers, rows: snapshot.map(\.cells))
                    }
                    if quest.mechanic == .sqlBuilder {
                        let token = model.selectedToken?.rawValue ?? "_____ JOIN"
                        SQLCodeView(sql: "SELECT * FROM Students\n\(token) Clubs\nON Students.id = Clubs.id;")
                    } else if quest.mechanic == .multipleChoice {
                        Text(quest.tables).font(DS.code).foregroundStyle(.secondary)
                    }
                    VStack(spacing: 0) {
                        ForEach(JoinType.allCases, id: \.self) { join in
                            answer(join.rawValue, selected: model.selectedToken == join) { model.selectedToken = join }
                        }
                    }
                }
                if model.showHint {
                    Label(quest.hint, systemImage: "lightbulb")
                } else {
                    Button("Show hint (−20 XP)") { model.revealHint() }.frame(minHeight: 44)
                }
            }
            Button { model.submitAnswer(progressVM: progress) } label: {
                Text("Check answer").frame(maxWidth: .infinity, minHeight: 32)
            }
            .buttonStyle(.borderedProminent).disabled(!model.canSubmit)
            .padding().frame(maxWidth: 760)
        }
        .navigationTitle("Quest \(model.currentQuestIndex + 1) of \(model.quests.count)")
        .toolbar { Button("Exit") { model.returnToHub() } }
    }

    private func answer(_ title: String, selected: Bool, action: @escaping () -> Void) -> some View {
        VStack(spacing: 0) {
            Divider()
            Button(action: action) {
                HStack(spacing: 12) {
                    Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                        .foregroundColor(selected ? .accentColor : .secondary)
                    Text(title).font(DS.code)
                    Spacer()
                }
                .frame(minHeight: 50).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityAddTraits(selected ? .isSelected : [])
        }
    }

    @ViewBuilder private var sequence: some View {
        if let clauses = quest.sqlClauses {
            if !model.arrangedIndices.isEmpty {
                SQLCodeView(sql: model.arrangedIndices.map { clauses[$0] }.joined(separator: "\n"))
            }
            Text("Tap clauses in order. Tap a selected clause to remove it.").font(.subheadline)
            VStack(spacing: 0) {
                ForEach(clauses.indices, id: \.self) { index in
                    let placed = model.arrangedIndices.contains(index)
                    answer(clauses[index], selected: placed) {
                        if placed { model.removeFromSequence(index: index) }
                        else { model.appendToSequence(index: index) }
                    }
                }
            }
            Button("Clear sequence") { model.resetSequence() }.disabled(model.arrangedIndices.isEmpty)
        }
    }
}
