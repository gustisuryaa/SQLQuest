import SwiftUI

// MARK: - Quest Phase State Machine

enum QuestPhase: Equatable {
    case hub
    case challenge
    case feedback
    case summary
}

// MARK: - QuestViewModel

@MainActor
final class QuestViewModel: ObservableObject {

    // MARK: - Phase
    @Published var currentPhase: QuestPhase = .hub
    @Published var pendingSwitch: Int?
    @Published var currentQuestIndex: Int   = 0

    // MARK: - Multiple Choice / SQL Builder state
    @Published var selectedToken: JoinType? = nil

    // MARK: - Sequence Order state
    // The user's current arrangement of SQL clauses (by their index in quest.sqlClauses)
    @Published var arrangedIndices: [Int] = []

    // MARK: - Common challenge state
    @Published var isCorrect : Bool  = false
    @Published var showHint  : Bool  = false
    @Published var hintsUsed : Int   = 0
    @Published var xpEarned  : Int   = 0

    // MARK: - Session stats
    @Published var sessionXP       : Int = 0
    @Published var questsAttempted : Int = 0
    @Published var questsCorrect   : Int = 0

    // MARK: - Timer
    @Published var timeRemaining: Double = 60.0
    private var timerTask: Task<Void, Never>?
    private var deadline: TimeInterval?
    private weak var progress: GameProgressViewModel?

    // MARK: - Data
    let quests = questData

    // MARK: - Computed

    var currentQuest: Quest? {
        guard currentQuestIndex < quests.count else { return nil }
        return quests[currentQuestIndex]
    }

    var accuracy: Int {
        guard questsAttempted > 0 else { return 0 }
        return Int((Double(questsCorrect) / Double(questsAttempted)) * 100)
    }

    // Sequence Order: the correct order of indices (0, 1, 2, 3)
    var correctSequence: [Int] {
        guard let quest = currentQuest,
              let clauses = quest.sqlClauses else { return [] }
        // Correct SQL order: SELECT → FROM → JOIN → ON
        let correctOrder = ["SELECT *", "FROM Students", "\(quest.correctJoin.rawValue) Clubs", "ON Students.id = Clubs.id"]
        return correctOrder.compactMap { target in clauses.firstIndex(of: target) }
    }

    var sequenceIsCorrect: Bool {
        arrangedIndices == correctSequence
    }

    // MARK: - Actions

    func requestSwitch(to index: Int) {
        guard currentPhase == .challenge, quests.indices.contains(index), index != currentQuestIndex else { return }
        stopTimer()
        if currentPhase == .challenge { pendingSwitch = index }
    }

    func startQuest(at index: Int) {
        guard quests.indices.contains(index) else { return }
        stopTimer()
        pendingSwitch = nil
        currentQuestIndex = index
        selectedToken     = nil
        arrangedIndices   = []
        showHint          = false
        hintsUsed         = 0
        timeRemaining     = currentQuest?.difficulty.timeLimit ?? 45

        withAnimation(.easeInOut(duration: 0.3)) { currentPhase = .challenge }
        startTimer()
    }

    func revealHint() {
        guard currentPhase == .challenge, !showHint else { return }
        withAnimation(.easeInOut(duration: 0.2)) {
            showHint  = true
            hintsUsed += 1
        }
    }

    // MARK: Sequence Order mechanic actions

    func appendToSequence(index: Int) {
        guard currentPhase == .challenge, currentQuest?.sqlClauses?.indices.contains(index) == true, !arrangedIndices.contains(index) else { return }
        withAnimation(.easeInOut(duration: 0.2)) {
            arrangedIndices.append(index)
        }
    }

    func removeFromSequence(index: Int) {
        withAnimation(.easeInOut(duration: 0.2)) {
            arrangedIndices.removeAll { $0 == index }
        }
    }

    func resetSequence() {
        withAnimation { arrangedIndices = [] }
    }

    // MARK: Submission

    func submitAnswer(progressVM: GameProgressViewModel) {
        guard currentPhase == .challenge, canSubmit, let quest = currentQuest else { return }

        stopTimer()
        guard currentPhase == .challenge else { return }

        switch quest.mechanic {
        case .multipleChoice, .sqlBuilder, .reverseEngineer:
            guard let answer = selectedToken else { return }
            isCorrect = (answer == quest.correctJoin)

        case .sequenceOrder:
            isCorrect = sequenceIsCorrect
        }

        questsAttempted += 1

        if isCorrect {
            let fast = timeRemaining > (quest.difficulty.timeLimit * 0.5)
            let xp   = progressVM.awardXP(hintsUsed: hintsUsed, answeredFast: fast)
            xpEarned      = xp
            sessionXP    += xp
            questsCorrect += 1
            progressVM.markCompleted(quest)
        } else {
            xpEarned = 0
            progressVM.penalizeWrongAnswer()
        }

        withAnimation(.easeInOut(duration: 0.2)) {
            currentPhase = .feedback
        }
    }

    var canSubmit: Bool {
        guard let quest = currentQuest else { return false }
        switch quest.mechanic {
        case .multipleChoice, .sqlBuilder, .reverseEngineer: return selectedToken != nil
        case .sequenceOrder: return arrangedIndices.count == (quest.sqlClauses?.count ?? 0)
        }
    }

    func nextQuest() {
        guard currentPhase == .feedback else { return }
        let next = currentQuestIndex + 1
        if next < quests.count {
            startQuest(at: next)
        } else {
            withAnimation { currentPhase = .summary }
        }
    }

    func returnToHub() {
        stopTimer()
        pendingSwitch = nil
        sessionXP       = 0
        questsAttempted = 0
        questsCorrect   = 0
        withAnimation { currentPhase = .hub }
    }

    // MARK: - Timer

    func startTimer(progress: GameProgressViewModel? = nil) {
        if let progress { self.progress = progress }
        guard currentPhase == .challenge, pendingSwitch == nil, deadline == nil else { return }
        deadline = ProcessInfo.processInfo.systemUptime + timeRemaining
        timerTask = Task { @MainActor [weak self] in
            while !Task.isCancelled {
                do { try await Task.sleep(for: .milliseconds(100)) } catch { return }
                guard let self, self.deadline != nil else { return }
                self.refreshTime()
            }
        }
    }

    private func refreshTime() {
        guard let deadline else { return }
        timeRemaining = max(0, deadline - ProcessInfo.processInfo.systemUptime)
        if timeRemaining == 0 {
            self.deadline = nil
            handleTimeout()
        }
    }

    private func handleTimeout() {
        guard currentPhase == .challenge else { return }
        progress?.penalizeWrongAnswer()
        isCorrect       = false
        xpEarned        = 0
        questsAttempted += 1
        withAnimation(.easeInOut(duration: 0.2)) {
            currentPhase = .feedback
        }
    }

    func stopTimer() {
        timerTask?.cancel()
        timerTask = nil
        refreshTime()
        deadline = nil
    }
}
