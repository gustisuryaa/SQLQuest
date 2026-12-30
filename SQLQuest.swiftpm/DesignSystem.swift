import SwiftUI

enum DS {
    static let gutter: CGFloat = 20
    static let section: CGFloat = 24
    static let radius: CGFloat = 17
    #if os(macOS)
    static let code = Font.system(size: 14, design: .monospaced)
    static let tableFont = Font.system(size: 14)
    #else
    static let code = Font.system(.subheadline, design: .monospaced)
    static let tableFont = Font.subheadline
    #endif
    static let student = Color(red: 0.13, green: 0.61, blue: 1)
    static let deepBlue = Color(red: 0.08, green: 0.25, blue: 0.81)
    static let club = Color(red: 1, green: 0.57, blue: 0.17)
    static let deepOrange = Color(red: 0.84, green: 0.26, blue: 0.04)
    #if os(iOS)
    static let surface = Color(uiColor: .secondarySystemGroupedBackground)
    static let canvas = Color(uiColor: .systemGroupedBackground)
    #else
    static let surface = Color(nsColor: .textBackgroundColor)
    static let canvas = Color(nsColor: NSColor(name: nil) { appearance in
        appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
            ? .windowBackgroundColor
            : NSColor(srgbRed: 0.953, green: 0.961, blue: 0.98, alpha: 1)
    })
    #endif
}

struct Lesson<Content: View>: View {
    var maxWidth: CGFloat = 1160
    @ViewBuilder let content: () -> Content
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: DS.section, content: content)
                .frame(maxWidth: maxWidth, alignment: .leading)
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
                let color: Color = ["INNER", "LEFT", "RIGHT", "JOIN"].contains(word) ? Color(red: 1, green: 0.75, blue: 0.48) : words.contains(word) ? .cyan :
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
            highlighted.font(DS.code).lineSpacing(6).textSelection(.enabled)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.bottom, DS.gutter)
        }
        .padding(.horizontal, DS.gutter)
        .padding(.top, 6)
        .foregroundColor(.white)
        .background(Color(red: 0.08, green: 0.12, blue: 0.17), in: RoundedRectangle(cornerRadius: DS.radius))
    }
}

struct DataTable: View {
    let headers: [String]
    let rows: [[String]]
    var selected: [String]? = nil
    var selectionTint: Color = .accentColor
    var onSelect: ((Int) -> Void)? = nil
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        contents
            .background(DS.surface)
            .clipShape(RoundedRectangle(cornerRadius: DS.radius))
            .overlay(RoundedRectangle(cornerRadius: DS.radius).stroke(.secondary.opacity(0.16)))
    }

    @ViewBuilder private var contents: some View {
        if rows.isEmpty {
            Text("No matches. Change the JOIN to include unmatched rows.")
        } else if typeSize.isAccessibilitySize {
            VStack(alignment: .leading) {
                ForEach(rows.indices, id: \.self) { index in
                    VStack(alignment: .leading) {
                        ForEach(headers.indices, id: \.self) { i in
                            Text(headers[i]).font(.caption).foregroundStyle(.secondary)
                            cell(index, i)
                        }
                    }
                    Divider()
                }
            }.padding()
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
                        .frame(maxWidth: i == 0 ? nil : .infinity, alignment: .leading)
                }
            }
            .foregroundStyle(.secondary)
            ForEach(rows.indices, id: \.self) { index in
                let row = rows[index]
                GridRow {
                    ForEach(headers.indices, id: \.self) { i in cell(index, i) }
                }
                .background(selected == row ? selectionTint.opacity(0.13) : Color.clear)
                .transition(.opacity)
                Divider().gridCellUnsizedAxes(.horizontal)
            }
        }
    }

    @ViewBuilder private func cell(_ index: Int, _ i: Int) -> some View {
        let row = rows[index]
        let value = row[i]
        let label = Text(value)
            .font(value == "NULL" ? DS.code : DS.tableFont)
            .fontWeight(selected == row ? .semibold : .regular)
            .foregroundColor(value == "NULL" ? .secondary : selected == row ? selectionTint : .primary)
            .fixedSize(horizontal: !typeSize.isAccessibilitySize, vertical: true)
            .padding(.horizontal, 10)
            .frame(minWidth: 44)
            .frame(maxWidth: i == 0 ? nil : .infinity, minHeight: 44, alignment: .leading)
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

struct DetailSheet<Content: View>: View {
    let title: String
    @ViewBuilder let content: () -> Content
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Lesson(content: content)
                .navigationTitle(title)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Done") { dismiss() }
                    }
                }
        }
        #if os(macOS)
        .frame(minWidth: 480, minHeight: 540)
        #else
        .presentationDragIndicator(.visible)
        #endif
    }
}
