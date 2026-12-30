import SwiftUI

struct QuestChallengeView: View {
    @ObservedObject var model: QuestViewModel
    @ObservedObject var progress: GameProgressViewModel
    let quest: Quest

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 14) {
                HStack {
                    Text("Quest \(model.currentQuestIndex + 1) of \(model.quests.count)")
                    Spacer()
                    let seconds = Int(ceil(model.timeRemaining))
                    Label(String(format: "%d:%02d", seconds / 60, seconds % 60), systemImage: "timer")
                        .monospacedDigit().foregroundStyle(.tint)
                }
                ProgressView(value: model.timeRemaining, total: quest.difficulty.timeLimit)
                    .tint(model.timeRemaining < 10 ? .orange : .accentColor)
                    .accessibilityHidden(true)

            }
            .padding(.horizontal, DS.gutter).padding(.top, 16).frame(maxWidth: 640)
            Lesson(maxWidth: 600) {
                Text("\(quest.difficulty.rawValue) · \(quest.mechanic.rawValue)").foregroundStyle(.secondary)
                Text(quest.title).font(.title.bold())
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
                    VStack(spacing: 10) {
                        ForEach(JoinType.allCases, id: \.self) { join in
                            answer(join.rawValue, selected: model.selectedToken == join) { model.selectedToken = join }
                        }
                    }
                }
                if model.showHint {
                    Label(quest.hint, systemImage: "lightbulb")
                } else {
                    Button("Show hint (−20 XP)") { model.revealHint() }
                        .buttonStyle(.plain).foregroundStyle(.tint).frame(maxWidth: .infinity, minHeight: 44)
                }
            }
            Button { model.submitAnswer(progressVM: progress) } label: {
                Text("Check answer").font(.headline).foregroundStyle(.white)
                    .frame(maxWidth: .infinity, minHeight: 52)
                    .background(model.canSubmit ? Color.accentColor : .secondary, in: Capsule())
                    .contentShape(Capsule())
            }
            .buttonStyle(.plain).disabled(!model.canSubmit || model.currentPhase != .challenge)
            .padding().frame(maxWidth: 640)
        }
        .background(DS.canvas)
        .toolbar { Button("Exit") { model.returnToHub() } }
    }

    private func answer(_ title: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Text(title).font(DS.code.weight(.medium)).multilineTextAlignment(.leading)
                Spacer()
                Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                    .font(.title2).foregroundColor(selected ? .accentColor : .secondary)
            }
            .padding(.horizontal, 16).padding(.vertical, 8)
            .frame(minHeight: 54)
            .background(selected ? Color.accentColor.opacity(0.1) : DS.surface)
            .clipShape(RoundedRectangle(cornerRadius: 15))
            .overlay(RoundedRectangle(cornerRadius: 15)
                .stroke(selected ? Color.accentColor : Color.secondary.opacity(0.22), lineWidth: selected ? 2 : 1))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    @ViewBuilder private var sequence: some View {
        if let clauses = quest.sqlClauses {
            if !model.arrangedIndices.isEmpty {
                SQLCodeView(sql: model.arrangedIndices.map { clauses[$0] }.joined(separator: "\n"))
            }
            Text("Tap clauses in order. Tap a selected clause to remove it.").font(.subheadline)
            VStack(spacing: 10) {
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
