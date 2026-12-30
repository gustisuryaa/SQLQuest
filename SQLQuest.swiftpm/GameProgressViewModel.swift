import SwiftUI

// MARK: - GameProgressViewModel

@MainActor
final class GameProgressViewModel: ObservableObject {

    @AppStorage private(set) var totalXP: Int
    @AppStorage private(set) var currentStreak: Int
    @AppStorage private var completedIDsRaw: String

    init(store: UserDefaults = .standard) {
        _totalXP = AppStorage(wrappedValue: 0, "sqlquest_totalXP", store: store)
        _currentStreak = AppStorage(wrappedValue: 0, "sqlquest_streak", store: store)
        _completedIDsRaw = AppStorage(wrappedValue: "", "sqlquest_completedIDs", store: store)
    }

    private static let levels: [(xp: Int, title: String)] = [
        (xp: 0, title: "SQL Newbie"), (100, "JOIN Explorer"), (300, "Query Craftsman"),
        (600, "Schema Architect"), (1000, "Database Sensei")
    ]
    private var currentLevel: Int {
        Self.levels.lastIndex { totalXP >= $0.xp } ?? 0
    }
    var level: String { Self.levels[currentLevel].title }
    var levelCaption: String {
        guard currentLevel + 1 < Self.levels.count else { return "Highest level reached" }
        let next = Self.levels[currentLevel + 1]
        return "\(next.xp - totalXP) XP to \(next.title)"
    }
    var levelProgress: Double {
        guard currentLevel + 1 < Self.levels.count else { return 1 }
        let start = Self.levels[currentLevel].xp
        return Double(totalXP - start) / Double(Self.levels[currentLevel + 1].xp - start)
    }

    // MARK: Quest Tracking

    var completedIDs: Set<String> {
        get { Set(completedIDsRaw.split(separator: ",").map(String.init)) }
        set { completedIDsRaw = newValue.joined(separator: ",") }
    }

    func isCompleted(_ quest: Quest) -> Bool { completedIDs.contains(quest.id) }

    func markCompleted(_ quest: Quest) {
        var ids = completedIDs; ids.insert(quest.id); completedIDs = ids
    }

    // MARK: XP

    func awardXP(hintsUsed: Int, answeredFast: Bool) -> Int {
        var xp = 100
        xp -= hintsUsed * 20
        if answeredFast { xp += 30 }
        xp = max(xp, 10)
        objectWillChange.send()
        totalXP += xp;  currentStreak += 1
        return xp
    }

    func penalizeWrongAnswer() { objectWillChange.send(); currentStreak = 0 }

    func resetProgress() { objectWillChange.send(); totalXP = 0; currentStreak = 0; completedIDs = [] }
}
