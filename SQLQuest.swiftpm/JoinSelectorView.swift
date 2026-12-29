import SwiftUI

struct JoinSelectorView: View {
    let label: String
    @Binding var selection: JoinType
    @Environment(\.dynamicTypeSize) private var typeSize

    private var picker: some View {
        Picker(label, selection: $selection) {
            ForEach(JoinType.allCases, id: \.self) { join in
                Text(join.rawValue.replacingOccurrences(of: " JOIN", with: "")).tag(join)
            }
        }
    }

    var body: some View {
        if typeSize.isAccessibilitySize {
            picker.pickerStyle(.menu)
        } else {
            picker.labelsHidden().pickerStyle(.segmented).frame(minHeight: 44)
        }
    }
}
