import SwiftUI

struct RawDataView: View {
    @ObservedObject var model: JoinViewModel
    @Binding var key: Int?
    var inspector = false
    @Environment(\.dynamicTypeSize) private var type

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            if inspector { Text("Source data").font(.title2.bold()) }
            let columns = inspector || type.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 20))
                : AnyLayout(HStackLayout(alignment: .top, spacing: 12))
            columns {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Students").font(.headline).foregroundStyle(.blue)
                    let students = model.students.map { [String($0.id), $0.name] }
                    DataTable(headers: ["id", "name"], rows: students, selected: selected(students)) {
                        key = model.students[$0].id
                    }
                }
                VStack(alignment: .leading, spacing: 10) {
                    Text("Clubs").font(.headline).foregroundStyle(DS.deepOrange)
                    let clubs = model.clubs.map { [String($0.id), $0.clubName] }
                    DataTable(headers: ["id", "club_name"], rows: clubs, selected: selected(clubs), selectionTint: DS.deepOrange) {
                        key = model.clubs[$0].id
                    }
                }
            }
            Text("Students.id = Clubs.id").font(DS.code)
            if let key {
                let student = model.students.first { $0.id == key }
                let club = model.clubs.first { $0.id == key }
                if let row = model.focusedResult(for: key) {
                    DataFlowOverlay(row: row)
                    Text(row.matched ? "Both records match ID \(key)." : row.explanation)
                } else {
                    Text(student?.name ?? club?.clubName ?? "No match").font(.headline)
                    Text("ID \(key) is excluded by \(model.selectedJoin.rawValue).")
                }
            } else {
                Text("Choose a row to find the same ID in the other table.")
            }
        }
    }

    private func selected(_ rows: [[String]]) -> [String]? {
        rows.first { Int($0[0]) == key }
    }
}
