import SwiftUI

enum DS {
    static let gutter: CGFloat = 16
    static let section: CGFloat = 24
    static let radius: CGFloat = 12
    static let code = Font.system(.subheadline, design: .monospaced)
    static let student = Color.blue
    static let club = Color.orange
}

struct Lesson<Content: View>: View {
    @ViewBuilder let content: () -> Content
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: DS.section, content: content)
                .frame(maxWidth: 920, alignment: .leading)
                .padding(DS.gutter)
                .frame(maxWidth: .infinity)
        }
    }
}

struct SQLCodeView: View {
    let sql: String
    @State private var copied = false

    private var highlighted: Text {
        let words = ["SELECT", "FROM", "ON", "JOIN", "LEFT", "INNER", "RIGHT", "AS"]
        var text = AttributedString(sql)
        for word in words + ["Students", "Clubs", "Courses", "Enrollments"] {
            var start = text.startIndex
            while let range = text[start...].range(of: word) {
                let color: Color = words.contains(word) ? .cyan :
                    (word == "Students" ? Color(red: 0.59, green: 0.78, blue: 1) :
                    (word == "Enrollments" ? .mint : .yellow))
                text[range].foregroundColor = color
                start = range.upperBound
            }
        }
        return Text(text)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text("SQL").font(.headline)
                Spacer()
                Button {
                    #if os(iOS)
                    UIPasteboard.general.string = sql
                    #else
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(sql, forType: .string)
                    #endif
                    copied = true
                } label: {
                    Label(copied ? "Copied" : "Copy", systemImage: copied ? "checkmark" : "doc.on.doc")
                        .frame(minHeight: 44)
                }
                .buttonStyle(.plain)
                .onChange(of: sql) { _ in copied = false }
            }
            ScrollView(.horizontal) {
                highlighted.font(DS.code).lineSpacing(5).textSelection(.enabled)
                    .fixedSize().padding(.bottom, DS.gutter)
            }
        }
        .padding(.horizontal, DS.gutter)
        .foregroundColor(.white)
        .background(Color(red: 0.08, green: 0.12, blue: 0.17), in: RoundedRectangle(cornerRadius: DS.radius))
    }
}

struct DataTable: View {
    let headers: [String]
    let rows: [[String]]
    var selected: [String]? = nil
    var onSelect: ((Int) -> Void)? = nil
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        if rows.isEmpty {
            Text("No matches. Change the JOIN to include unmatched rows.")
        } else if typeSize.isAccessibilitySize {
            ForEach(Array(rows.enumerated()), id: \.element) { index, row in
                VStack(alignment: .leading) {
                    ForEach(headers.indices, id: \.self) { i in
                        Text(headers[i]).font(.caption).foregroundStyle(.secondary)
                        cell(index, i)
                    }
                }
                Divider()
            }
        } else if headers.count > 3 {
            ScrollView(.horizontal) {
                grid.fixedSize(horizontal: true, vertical: false).padding(.bottom, 6)
            }
        } else {
            ViewThatFits(in: .horizontal) {
                grid
                ScrollView(.horizontal) { grid.fixedSize(horizontal: true, vertical: false).padding(.bottom, 6) }
            }
        }
    }

    private var grid: some View {
        Grid(alignment: .leading, horizontalSpacing: 0, verticalSpacing: 0) {
            GridRow {
                ForEach(headers.indices, id: \.self) { i in
                    Text(headers[i]).font(.subheadline.weight(.semibold))
                        .fixedSize().padding(.horizontal, 10).padding(.vertical, 8)
                        .frame(maxWidth: headers.count > 3 || i == 0 ? nil : .infinity, alignment: .leading)
                }
            }
            .background(.quaternary)
            ForEach(Array(rows.enumerated()), id: \.element) { index, row in
                GridRow {
                    ForEach(headers.indices, id: \.self) { i in cell(index, i) }
                }
                .background(selected == row ? Color.accentColor.opacity(0.14) : Color.clear)
                .transition(.opacity)
                Divider().gridCellUnsizedAxes(.horizontal)
            }
        }
    }

    @ViewBuilder private func cell(_ index: Int, _ i: Int) -> some View {
        let row = rows[index]
        let value = row[i]
        let label = Text(value)
            .font(value == "NULL" ? DS.code : .body)
            .foregroundColor(value == "NULL" ? .secondary : .primary)
            .fixedSize(horizontal: !typeSize.isAccessibilitySize, vertical: true)
            .padding(.horizontal, 10)
            .frame(minWidth: 44)
            .frame(maxWidth: headers.count > 3 || i == 0 ? nil : .infinity, minHeight: 44, alignment: .leading)
            .contentShape(Rectangle())
        if let onSelect {
            Button { onSelect(index) } label: { label }
                .buttonStyle(.plain)
                .frame(maxWidth: i == 0 ? nil : .infinity, alignment: .leading)
                .accessibilityLabel(headers[i] + ", " + value + ", show source")
                .accessibilityAddTraits(selected == row ? .isSelected : [])
        } else {
            label.accessibilityLabel(headers[i] + ", " + value)
        }
    }
}

extension JoinedResult {
    var cells: [String] { [studentId, studentName, clubName] }
    static let headers = ["ID", "Student", "Club"]
}
