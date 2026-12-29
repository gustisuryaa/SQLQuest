import SwiftUI

struct RawDataView: View {
    @ObservedObject var model: JoinViewModel
    @Binding var key: Int?
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section("Students · id / name") {
                    ForEach(model.students) { student in
                        source(student.id, student.name, DS.student)
                    }
                }
                Section("Clubs · id / club_name") {
                    ForEach(model.clubs) { club in
                        source(club.id, club.clubName, DS.club)
                    }
                }
                Section("Students.id = Clubs.id") {
                    if let key {
                        let student = model.students.first { $0.id == key }
                        let club = model.clubs.first { $0.id == key }
                        Text("\(student?.name ?? "No student") → \(club?.clubName ?? "No club")")
                        Text(model.joinResults.contains { $0.id == key }
                             ? "Included by \(model.selectedJoin.rawValue)." : "Excluded by \(model.selectedJoin.rawValue).")
                    } else {
                        Text("Tap a row to find the same ID in the other table.")
                    }
                }
            }
            .navigationTitle("Source data")
            .toolbar { Button("Done") { dismiss() } }
        }
    }

    private func source(_ id: Int, _ name: String, _ color: Color) -> some View {
        Button { key = id } label: {
            HStack {
                Image(systemName: "tablecells").foregroundColor(color).accessibilityHidden(true)
                Text(String(id)).monospacedDigit()
                Text(name)
                Spacer()
                if key == id { Image(systemName: "checkmark") }
            }
            .frame(minHeight: 44).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(key == id ? .isSelected : [])
    }
}
