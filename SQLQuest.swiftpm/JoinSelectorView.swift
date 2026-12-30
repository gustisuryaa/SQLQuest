import SwiftUI

struct JoinSelectorView: View {
    let label: String
    @Binding var selection: JoinType
    @Environment(\.dynamicTypeSize) private var typeSize

    @Environment(\.colorScheme) private var scheme

    var body: some View {
        if typeSize.isAccessibilitySize {
            Picker(label, selection: $selection) {
                ForEach(JoinType.allCases, id: \.self) { join in
                    Text(join.rawValue).tag(join)
                }
            }.pickerStyle(.menu)
        } else {
            HStack(spacing: 0) {
                ForEach(JoinType.allCases, id: \.self) { join in
                    Button { selection = join } label: {
                        Text(join.rawValue.replacingOccurrences(of: " JOIN", with: ""))
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity, minHeight: 32)
                            .background(selection == join ? (scheme == .dark ? Color.white.opacity(0.24) : DS.surface) : .clear, in: Capsule())
                            .frame(minHeight: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(label + ", " + join.rawValue)
                    .accessibilityAddTraits(selection == join ? .isSelected : [])
                }
            }
            .padding(.horizontal, 2)
            .background(Capsule().fill(.secondary.opacity(0.14)).padding(.vertical, 4))
        }
    }
}
