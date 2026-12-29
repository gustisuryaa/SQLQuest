import SwiftUI

struct ExplorationView: View {
    @ObservedObject var model: JoinViewModel
    @State private var sourceOpen = false
    @State private var key: Int?
    @Environment(\.accessibilityReduceMotion) private var reduced

    private var focus: JoinedResult? {
        let rows = model.joinResults
        return rows.first { $0.id == key }
                ?? rows.first { !$0.matched } ?? rows.first
    }

    private var diagram: some View {
        VennDiagramView(join: model.selectedJoin, students: "Students", clubs: "Clubs",
                        rows: model.joinResults)
            .accessibilityLabel(model.vennAccessibilityDescription)
    }

    var body: some View {
        GeometryReader { proxy in
            workspace(wide: proxy.size.width >= 670)
        }
        .navigationTitle("Explore joins")
        .toolbar { Button("View data") { sourceOpen = true } }
        .sheet(isPresented: $sourceOpen) { RawDataView(model: model, key: $key) }
        .onChange(of: model.selectedJoin) { _ in key = nil }
    }

    private func workspace(wide: Bool) -> some View {
        Lesson {
            JoinSelectorView(label: "JOIN type", selection: Binding(
                get: { model.selectedJoin },
                set: { model.selectedJoin = $0; model.feedback = "" }
            ))
            if wide {
                HStack(spacing: DS.section) {
                    diagram.frame(minWidth: 240)
                    SQLCodeView(sql: model.generatedSQL).frame(minWidth: 350)
                }
            } else {
                diagram
            }
            VStack(alignment: .leading, spacing: 12) {
                Text(model.selectedJoin.sqlDescription).fixedSize(horizontal: false, vertical: true)
                Text("Results · \(model.joinResults.count) rows").font(.headline)
                let results = model.joinResults
                DataTable(headers: JoinedResult.headers, rows: results.map(\.cells), selected: focus?.cells) { index in
                    key = results[index].id
                    sourceOpen = true
                }
                if let focus {
                    DataFlowOverlay(row: focus)
                    Text(focus.explanation).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .animation(reduced ? nil : .easeInOut(duration: 0.2), value: model.selectedJoin)
            if !wide {
                DisclosureGroup("Show SQL") { SQLCodeView(sql: model.generatedSQL) }
            }
            Divider()
            DisclosureGroup("Choose a JOIN in plain English") {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Try “all students”, “all clubs” or “only matched”.").font(.subheadline)
                    TextField("Describe the rows to keep", text: $model.input)
                        .textFieldStyle(.roundedBorder).onSubmit(apply)
                    Button("Apply", action: apply).buttonStyle(.borderedProminent)
                        .disabled(model.input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    if !model.feedback.isEmpty { Text(model.feedback).font(.subheadline) }
                }
                .padding(.vertical, 8)
            }
        }
    }

    private func apply() {
        guard model.processNaturalLanguage(query: model.input) else {
            model.feedback = "I couldn’t identify one JOIN. Try one of the examples above."
            return
        }
        model.feedback = "Applied “" + model.input + "” as " + model.selectedJoin.rawValue
        model.input = ""
    }
}

struct AdvancedExplorationView: View {
    @ObservedObject var model: MultiTableViewModel

    var body: some View {
        Lesson {
            VStack(alignment: .leading, spacing: 8) {
                Text("1. Students and Enrollments").font(.headline)
                JoinSelectorView(label: "First JOIN", selection: $model.joinAB)
                DisclosureGroup("Intermediate result · \(model.intermediate.count) rows") {
                    DataTable(headers: ["ID", "Student", "Course ID"],
                              rows: model.intermediate.map { [$0.studentId, $0.studentName, $0.courseId] })
                }
            }
            Divider()
            VStack(alignment: .leading, spacing: 8) {
                Text("2. Match the result with Courses").font(.headline)
                JoinSelectorView(label: "Second JOIN", selection: $model.joinBC)
                Text("Results · \(model.joinResults.count) rows").font(.headline)
                DataTable(headers: ["ID", "Student", "Course ID", "Title"], rows: model.joinResults.map { row in
                    row.columns.map { row.values[$0] ?? "NULL" }
                })
                Text(model.insightText).foregroundStyle(.secondary)
            }
            SQLCodeView(sql: model.generatedSQL)
            DisclosureGroup("Table relationships") {
                ThreeWayVennView(first: model.joinAB, second: model.joinBC)
            }
            DisclosureGroup("Source data") {
                ForEach([model.students, model.enrollments, model.courses]) { table in
                    Label(table.name, systemImage: "tablecells").font(.headline).tint(table.accentColor)
                    DataTable(headers: table.columns.map { column in
                        column.name + (column.isPrimaryKey ? " (PK)" : column.isForeignKey ? " (FK)" : "")
                    }, rows: table.rows.map { row in
                        table.columns.map { row.cells[$0.name] ?? "NULL" }
                    })
                }
            }
        }
        .navigationTitle("Three-table joins")
    }
}
