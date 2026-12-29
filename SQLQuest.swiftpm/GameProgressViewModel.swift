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

    // MARK: Level — SF Symbol names instead of emoji

    struct LevelInfo {
        let title  : String
        let icon   : String   // SF Symbol name
    }

    var levelInfo: LevelInfo {
        switch totalXP {
        case 0..<100:
            return LevelInfo(title: "SQL Newbie",        icon: "leaf.fill")
        case 100..<300:
            return LevelInfo(title: "JOIN Explorer",     icon: "magnifyingglass")
        case 300..<600:
            return LevelInfo(title: "Query Craftsman",   icon: "wrench.and.screwdriver.fill")
        case 600..<1000:
            return LevelInfo(title: "Schema Architect",  icon: "building.columns.fill")
        default:
            return LevelInfo(title: "Database Sensei",   icon: "crown.fill")
        }
    }

    var level      : String { levelInfo.title }

    var levelProgress: Double {
        let thresholds = [0, 100, 300, 600, 1000, 1500]
        for i in 0..<thresholds.count - 1 {
            if totalXP < thresholds[i + 1] {
                let lo = Double(thresholds[i]);  let hi = Double(thresholds[i + 1])
                return min((Double(totalXP) - lo) / (hi - lo), 1.0)
            }
        }
        return 1.0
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
