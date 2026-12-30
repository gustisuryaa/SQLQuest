// Run from the repository root with the command in README.md.
import Foundation
import SQLite3

func query(_ database: OpaquePointer, _ sql: String) -> [[String]] {
    var statement: OpaquePointer?
    precondition(sqlite3_prepare_v2(database, sql, -1, &statement, nil) == SQLITE_OK, sql)
    defer { sqlite3_finalize(statement) }
    var result: [[String]] = []
    while true {
        let status = sqlite3_step(statement)
        if status == SQLITE_DONE { return result }
        precondition(status == SQLITE_ROW)
        result.append((0..<sqlite3_column_count(statement)).map { column in
            sqlite3_column_text(statement, column).map { String(cString: $0) } ?? "NULL"
        })
    }
}

@main
struct Verify {
    @MainActor static func main() async {
        var db: OpaquePointer?
        precondition(sqlite3_open(":memory:", &db) == SQLITE_OK)
        defer { sqlite3_close(db) }
        let setup = """
        CREATE TABLE Students(id INTEGER, name TEXT);
        INSERT INTO Students VALUES (1,'Alice'), (2,'Bob'), (3,'Carol');
        CREATE TABLE Clubs(id INTEGER, club_name TEXT);
        INSERT INTO Clubs VALUES (1,'iOS Club'), (2,'Robotics'), (4,'Chess Club');
        CREATE TABLE Enrollments(student_id INTEGER, course_id INTEGER);
        INSERT INTO Enrollments VALUES (1,101), (1,102), (2,101);
        CREATE TABLE Courses(id INTEGER, title TEXT);
        INSERT INTO Courses VALUES (101,'Swift Fundamentals'), (102,'Database Design'), (103,'UI/UX Principles');
        """
        precondition(sqlite3_exec(db, setup, nil, nil, nil) == SQLITE_OK)
        let two = JoinViewModel()
        let three = MultiTableViewModel()
        precondition(two.selectedJoin == .left && three.joinAB == .left && three.joinBC == .inner)
        for first in JoinType.allCases {
            two.selectedJoin = first
            precondition(query(db!, two.generatedSQL) == two.joinResults.map { [$0.studentId, $0.studentName, $0.clubName] })
            precondition(two.focusedResult(for: nil)?.id == (first == .inner ? nil : first == .left ? 3 : 4))
            for id in 1...4 {
                precondition(two.focusedResult(for: id)?.id == two.joinResults.first { $0.id == id }?.id)
            }
            three.joinAB = first
            precondition(three.intermediate.count == (first == .left ? 4 : 3))
            for second in JoinType.allCases {
                three.joinBC = second
                let trace = three.carolTrace
                precondition(trace[0][1] == (first == .left ? "Carol · NULL" : "No match"))
                precondition(trace[1][1] == (first != .left ? "Already excluded" : second == .left ? "Carol · NULL" : "No match"))
                let actual = three.joinResults.map { row in row.columns.map { row.values[$0]! } }
                // SQL has no ORDER BY. Compare the full multiset, including duplicates.
                let expected = query(db!, three.generatedSQL)
                precondition(expected.sorted { $0.lexicographicallyPrecedes($1) } == actual.sorted { $0.lexicographicallyPrecedes($1) }, three.generatedSQL)
                precondition(Set(three.joinResults.map(\.id)).count == actual.count)
            }
        }
        precondition(two.processNaturalLanguage(query: "Show all students!") && two.selectedJoin == .left)
        precondition(!two.processNaturalLanguage(query: "left or right") && two.selectedJoin == .left)
        precondition(!two.processNaturalLanguage(query: "bright"))
        precondition(two.processNaturalLanguage(query: "all clubs") && two.selectedJoin == .right)
        precondition(two.processNaturalLanguage(query: "only matched") && two.selectedJoin == .inner)
        let practice = QuestViewModel()
        precondition(questData.count == 28 && Set(questData.map(\.id)).count == 28)
        for (index, quest) in questData.enumerated() {
            practice.startQuest(at: index)
            precondition(!practice.canSubmit)
            if let clauses = quest.sqlClauses {
                precondition(practice.correctSequence.count == clauses.count)
                for i in practice.correctSequence { practice.appendToSequence(index: i) }
                precondition(practice.sequenceIsCorrect)
            } else {
                practice.selectedToken = quest.correctJoin
            }
            if let snapshot = quest.resultSnapshot {
                two.selectedJoin = quest.correctJoin
                precondition(snapshot == two.joinResults)
            }
            precondition(practice.canSubmit)
            practice.returnToHub()
        }
        let suite = "SQLQuest.verify." + UUID().uuidString
        let store = UserDefaults(suiteName: suite)!
        defer { store.removePersistentDomain(forName: suite) }
        for (xp, title, fraction) in [(0, "SQL Newbie", 0.0), (100, "JOIN Explorer", 0.0),
                                      (420, "Query Craftsman", 0.4), (600, "Schema Architect", 0.0),
                                      (1000, "Database Sensei", 1.0)] {
            store.set(xp, forKey: "sqlquest_totalXP")
            let sample = GameProgressViewModel(store: store)
            precondition(sample.level == title && sample.levelProgress == fraction)
            if xp == 420 { precondition(sample.levelCaption == "180 XP to Schema Architect") }
        }
        store.set(0, forKey: "sqlquest_totalXP")
        let progress = GameProgressViewModel(store: store)
        practice.startQuest(at: 0)
        practice.selectedToken = questData[0].correctJoin
        practice.submitAnswer(progressVM: progress)
        practice.submitAnswer(progressVM: progress)
        precondition(practice.questsAttempted == 1 && progress.totalXP == 130 && progress.currentStreak == 1)
        let reopened = GameProgressViewModel(store: store)
        precondition(reopened.isCompleted(questData[0]) && reopened.totalXP == 130)
        practice.startQuest(at: 1)
        practice.requestSwitch(to: 1)
        precondition(practice.pendingSwitch == nil)
        practice.requestSwitch(to: 2)
        precondition(practice.pendingSwitch == 2 && practice.currentQuestIndex == 1)
        practice.startTimer(progress: progress)
        let paused = practice.timeRemaining
        try? await Task.sleep(for: .milliseconds(150))
        precondition(practice.timeRemaining == paused)
        practice.pendingSwitch = nil
        practice.revealHint()
        practice.revealHint()
        precondition(practice.hintsUsed == 1)
        practice.timeRemaining = 0.05
        practice.startTimer(progress: progress)
        try? await Task.sleep(for: .milliseconds(400))
        precondition(practice.currentPhase == .feedback && progress.currentStreak == 0)
        progress.resetProgress()
        precondition(progress.totalXP == 0 && progress.completedIDs.isEmpty)
        for (index, quest) in questData.enumerated() {
            practice.startQuest(at: index)
            if quest.mechanic == .sequenceOrder {
                practice.appendToSequence(index: -1)
                precondition(practice.arrangedIndices.isEmpty)
                for i in practice.correctSequence { practice.appendToSequence(index: i) }
            } else {
                practice.selectedToken = quest.correctJoin
            }
            practice.submitAnswer(progressVM: progress)
            precondition(practice.currentPhase == .feedback && practice.isCorrect && progress.isCompleted(quest))
        }
        practice.nextQuest()
        precondition(practice.currentPhase == .summary && progress.completedIDs.count == 28)
        practice.returnToHub()
        practice.startQuest(at: 0)
        practice.selectedToken = .right
        practice.submitAnswer(progressVM: progress)
        precondition(!practice.isCorrect && progress.currentStreak == 0 && practice.xpEarned == 0)
        practice.startQuest(at: 0)
        practice.stopTimer()
        practice.timeRemaining = 0.01
        practice.startTimer(progress: progress)
        practice.selectedToken = .inner
        try? await Task.sleep(for: .milliseconds(30))
        practice.submitAnswer(progressVM: progress)
        precondition(!practice.isCorrect && practice.questsAttempted == 2)
        let tutor = AITutorViewModel()
        tutor.inputText = "unsent draft"
        tutor.explainFailedQuest(questData[0])
        while tutor.isLoading { try? await Task.sleep(for: .milliseconds(50)) }
        precondition(tutor.messages.count == 2 && tutor.messages.last!.content.contains(questData[0].explanation))
        precondition(tutor.inputText == "unsent draft")
        tutor.generateCustomScenario()
        while tutor.isLoading { try? await Task.sleep(for: .milliseconds(50)) }
        let firstScenario = tutor.messages.last!.content
        tutor.generateCustomScenario()
        while tutor.isLoading { try? await Task.sleep(for: .milliseconds(50)) }
        precondition(firstScenario != tutor.messages.last!.content)
        tutor.sendSuggestion("RIGHT JOIN")
        while tutor.isLoading { try? await Task.sleep(for: .milliseconds(50)) }
        precondition(tutor.messages.last!.content.hasPrefix("Correct."))
        tutor.context.multi = three
        three.joinAB = .left
        three.joinBC = .left
        tutor.sendSuggestion("How do 3-table JOINs work?")
        while tutor.isLoading { try? await Task.sleep(for: .milliseconds(50)) }
        precondition(tutor.messages.last!.content.contains(three.insightText))
        let sentTrace = three.carolTrace
        three.joinBC = .inner
        precondition(tutor.messages.last?.trace == sentTrace && sentTrace != three.carolTrace)
        tutor.clearChat()
        precondition(tutor.context.lastFailedQuest == nil && tutor.messages.isEmpty)
        print("Passed: 12 SQL comparisons, parser, 28 quest configurations, XP, persistence, timeout, reset, offline tutor.")
    }
}
