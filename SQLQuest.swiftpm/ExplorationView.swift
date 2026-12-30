import SwiftUI

struct ExplorationView: View {
    @ObservedObject var model: JoinViewModel
    @Environment(\.colorScheme) private var scheme
    @State private var details = false
    @State private var inspectorVisible = true
    @State private var describing = false
    @State private var key: Int?
    @Environment(\.accessibilityReduceMotion) private var reduced
    @Environment(\.dynamicTypeSize) private var type

    private var focus: JoinedResult? {
        model.focusedResult(for: key)
    }

    private var selection: Binding<Int?> {
        Binding(get: { key ?? focus?.id }, set: { key = $0 })
    }

    var body: some View {
        GeometryReader { proxy in
            let wide = proxy.size.width >= 720 && !type.isAccessibilitySize
            let inspector = proxy.size.width >= 1060 && !type.isAccessibilitySize
            HStack(spacing: 0) {
                Lesson {
                    JoinSelectorView(label: "JOIN type", selection: Binding(
                        get: { model.selectedJoin },
                        set: { model.selectedJoin = $0; model.feedback = "" }
                    ))
                    let layout = wide ? AnyLayout(HStackLayout(alignment: .top, spacing: 28))
                                      : AnyLayout(VStackLayout(alignment: .leading, spacing: 18))
                    layout {
                        VennDiagramView(join: model.selectedJoin, model: model).frame(maxWidth: .infinity)
                        VStack(alignment: .leading, spacing: 8) {
                            Text(model.selectedJoin.heading).font(wide ? .title.bold() : .title2.bold())
                            Text(model.selectedJoin.lesson).font(wide ? .title3 : .body).foregroundStyle(.secondary)
                            if wide { SQLCodeView(sql: model.generatedSQL).padding(.top, 14) }
                        }.frame(maxWidth: .infinity, alignment: .leading)
                    }
                    results(inspector: inspector)
                    if !wide {
                        let actions = type.isAccessibilitySize ? AnyLayout(VStackLayout()) : AnyLayout(HStackLayout())
                        actions {
                            Button { details = true } label: {
                                Label("Show SQL", systemImage: "chevron.left.forwardslash.chevron.right")
                                    .frame(maxWidth: .infinity, minHeight: 44)
                            }.background(DS.surface, in: Capsule())
                            Button { describing.toggle() } label: {
                                Text("Describe a join").frame(maxWidth: .infinity, minHeight: 44)
                            }.background(DS.surface, in: Capsule())
                        }.buttonStyle(.plain).foregroundStyle(.tint).font(.subheadline.weight(.semibold))
                    }
                    if wide || describing { descriptionInput }
                }
                if inspector && inspectorVisible {
                    Divider()
                    ScrollView {
                        RawDataView(model: model, key: selection, inspector: true).padding(22)
                    }.frame(width: 311)
                }
            }
            .background(wide ? DS.surface : DS.canvas)
            .navigationTitle(wide ? "Explore joins" : "Explore")
            .toolbar {
                Button(inspector && inspectorVisible ? "Hide data" : "View data") {
                    if inspector { inspectorVisible.toggle() } else { details = true }
                }
            }
        }
        .sheet(isPresented: $details) {
            DetailSheet(title: "Query details") {
                SQLCodeView(sql: model.generatedSQL)
                RawDataView(model: model, key: selection, inspector: false)
            }
        }
        .onChange(of: model.selectedJoin) { _ in key = nil }
    }

    private func results(inspector: Bool) -> some View {
        let rows = model.joinResults
        return VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Results").font(.title3.bold())
                Spacer()
                Text("\(rows.count) rows").font(.subheadline).foregroundStyle(.secondary)
            }
            DataTable(headers: JoinedResult.headers, rows: rows.map(\.cells), selected: focus?.cells,
                      selectionTint: model.selectedJoin == .right ? (scheme == .dark ? DS.club : DS.deepOrange) : .accentColor) { index in
                key = rows[index].id
                if inspector { inspectorVisible = true } else { details = true }
            }
            if key != nil && !inspector, let focus {
                Text(focus.explanation).foregroundStyle(.secondary)
            }
        }.animation(reduced ? nil : .easeInOut(duration: 0.2), value: model.selectedJoin)
    }


    private var descriptionInput: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                TextField("Describe a join in plain English…", text: $model.input)
                    .textFieldStyle(.plain).onSubmit(apply)
                Button(action: apply) { Image(systemName: "arrow.up.circle.fill").font(.title2).frame(width: 44, height: 44) }
                    .buttonStyle(.plain).accessibilityLabel("Apply description")
                    .disabled(model.input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }.padding(.leading, 18).background(.quaternary, in: Capsule())
            Text(model.feedback.isEmpty ? "Try “all students”, “all clubs” or “only matched”." : model.feedback)
                .font(.subheadline).foregroundStyle(.secondary)
        }
    }

    private func apply() {
        guard model.processNaturalLanguage(query: model.input) else {
            model.feedback = "Try “all students”, “all clubs” or “only matched”."
            return
        }
        model.feedback = "Applied “" + model.input + "” as " + model.selectedJoin.rawValue
        model.input = ""
    }
}

private extension JoinType {
    var heading: String {
        switch self {
        case .inner: "Only matching pairs"
        case .left: "Keep every student"
        case .right: "Keep every club"
        }
    }
    var lesson: String {
        switch self {
        case .inner: "Alice and Bob each have a matching club."
        case .left: "Carol stays even without a club."
        case .right: "Chess Club stays without a student."
        }
    }
}

struct AdvancedExplorationView: View {
    @ObservedObject var model: MultiTableViewModel
    @Environment(\.dynamicTypeSize) private var type
    @State private var details = false

    var body: some View {
        GeometryReader { proxy in
            let wide = proxy.size.width >= 880 && !type.isAccessibilitySize
            Lesson {
                let layout = wide ? AnyLayout(HStackLayout(alignment: .top, spacing: 30))
                                  : AnyLayout(VStackLayout(alignment: .leading, spacing: 18))
                layout {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("1   Students + Enrollments").font(.headline)
                        JoinSelectorView(label: "First JOIN", selection: $model.joinAB)
                        Text("Intermediate result · \(model.intermediate.count) rows").foregroundStyle(.secondary)
                        DataTable(headers: ["ID", "Student", "Course ID"],
                                  rows: model.intermediate.map { [$0.studentId, $0.studentName, $0.courseId] },
                                  selected: model.intermediate.first(where: { $0.courseId == "NULL" }).map { [$0.studentId, $0.studentName, $0.courseId] })
                        Text("2   Match with Courses").font(.headline).padding(.top, 14)
                        JoinSelectorView(label: "Second JOIN", selection: $model.joinBC)
                        if wide { source(model.courses) }
                    }.frame(maxWidth: .infinity, alignment: .leading)
                    VStack(alignment: .leading, spacing: 14) {
                        if wide {
                            Text("Generated query").font(.title3.bold())
                            SQLCodeView(sql: model.generatedSQL)
                        }
                        Text("Results · \(model.joinResults.count) rows").font(.headline)
                        DataTable(headers: ["ID", "Student", "Course", "Title"], rows: model.joinResults.map { row in
                            row.columns.map { row.values[$0] ?? "NULL" }
                        })
                        Text(model.insightText).foregroundStyle(.secondary)
                        DisclosureGroup("Table relationships") {
                            ThreeWayVennView(first: model.joinAB, second: model.joinBC)
                        }
                        if !wide { Button("Source tables") { details = true } }
                    }.frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .background(wide ? DS.surface : DS.canvas)
            .navigationTitle(wide ? "Three-table joins" : "3 Tables")
            .toolbar { Button(wide ? "Source tables" : "View SQL") { details = true } }
        }
        .sheet(isPresented: $details) {
            DetailSheet(title: "Generated SQL") {
                SQLCodeView(sql: model.generatedSQL)
                Text(model.insightText)
                ForEach([model.students, model.enrollments, model.courses]) { table in source(table) }
            }
        }
    }

    private func source(_ table: DBTable) -> some View {
        VStack(alignment: .leading) {
            Text(table.name).font(.headline)
            DataTable(headers: table.columns.map { column in
                column.name + (column.isPrimaryKey ? " (PK)" : column.isForeignKey ? " (FK)" : "")
            }, rows: table.rows.map { row in table.columns.map { row.cells[$0.name] ?? "NULL" } })
        }
    }
}
