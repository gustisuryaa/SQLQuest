import SwiftUI

// MARK: - JoinViewModel
// Drives the two-table Exploration tab.
// Handles join computation, NLP parsing, and accessibility descriptions.

@MainActor
final class JoinViewModel: ObservableObject {

    @Published var selectedJoin: JoinType = .left

    @Published var input = ""
    @Published var feedback = ""

    // MARK: - Source Data

    let students: [Student] = [
        Student(id: 1, name: "Alice"),
        Student(id: 2, name: "Bob"),
        Student(id: 3, name: "Carol")
    ]

    let clubs: [Club] = [
        Club(id: 1, clubName: "iOS Club"),
        Club(id: 2, clubName: "Robotics"),
        Club(id: 4, clubName: "Chess Club")   // id=4 intentionally unmatched
    ]

    // MARK: - SQL String

    var generatedSQL: String {
        "SELECT s.id, s.name, c.club_name\nFROM Students s\n\(selectedJoin.rawValue) Clubs c\nON s.id = c.id;"
    }

    // MARK: - Join Computation

    var joinResults: [JoinedResult] {
        switch selectedJoin {
        case .inner:
            return students.compactMap { student in
                guard let club = clubs.first(where: { $0.id == student.id }) else { return nil }
                return JoinedResult(id: student.id, student: student.name, club: club.clubName)
            }

        case .left:
            return students.map { student in
                let club = clubs.first(where: { $0.id == student.id })
                return JoinedResult(id: student.id, student: student.name, club: club?.clubName)
            }

        case .right:
            return clubs.map { club in
                let student = students.first(where: { $0.id == club.id })
                return JoinedResult(id: club.id, student: student?.name, club: club.clubName)
            }
        }
    }

    func focusedResult(for key: Int?) -> JoinedResult? {
        if let key { return joinResults.first { $0.id == key } }
        return joinResults.first { !$0.matched }
    }

    // MARK: - NLP Processing
    // Keyword-based intent parser. Expands to AI-driven in AITutorViewModel.

    func processNaturalLanguage(query: String) -> Bool {
        let q = query.lowercased().split { !$0.isLetter }.joined(separator: " ")

        let leftSignals  = ["all students", "every student", "left", "include unmatched student", "student without", "students without"]
        let rightSignals = ["all clubs", "every club", "right", "include unmatched club", "club without", "clubs without"]
        let innerSignals = ["inner", "only matched", "intersection", "both tables", "matching", "only members"]

        let choices: [(JoinType, [String])] = [(.left, leftSignals), (.right, rightSignals), (.inner, innerSignals)]
        let matches = choices.filter { choice in
            choice.1.contains { (" " + q + " ").contains(" " + $0 + " ") }
        }
        guard matches.count == 1 else { return false }
        selectedJoin = matches[0].0
        return true
    }

    // MARK: - Accessibility

    var vennAccessibilityDescription: String {
        let count = joinResults.count
        switch selectedJoin {
        case .inner:
            return "Venn Diagram: INNER JOIN active. Only the overlapping intersection is highlighted — \(count) matching rows returned."
        case .left:
            return "Venn Diagram: LEFT JOIN active. The entire Students circle is highlighted — \(count) rows returned, including those with NULL club data."
        case .right:
            return "Venn Diagram: RIGHT JOIN active. The entire Clubs circle is highlighted — \(count) rows returned, including clubs with no student match."
        }
    }
}
