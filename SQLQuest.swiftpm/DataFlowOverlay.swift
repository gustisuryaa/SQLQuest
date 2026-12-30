import SwiftUI

struct DataFlowOverlay: View {
    let row: JoinedResult
    @Environment(\.accessibilityReduceMotion) private var reduced
    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack {
                Text(row.studentName)
                Image(systemName: "arrow.right").foregroundStyle(.secondary)
                Text(row.clubName)
            }
            VStack { Text(row.studentName); Image(systemName: "arrow.down"); Text(row.clubName) }
        }
        .font(.headline)
        .id(row.id)
        .transition(reduced ? .identity : .opacity.combined(with: .offset(y: 5)))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(row.studentName) joins to \(row.clubName)")
    }
}

// Each matching pair converges in the overlap. Unmatched rows stay on their source side.
struct JoinParticles: View {
    let rows: [JoinedResult]
    @State private var settled = false
    @Environment(\.accessibilityReduceMotion) private var reduced

    var body: some View {
        GeometryReader { proxy in
            let center = proxy.size.width / 2
            ForEach(Array(rows.enumerated()), id: \.element.id) { index, row in
                let y = proxy.size.height * (0.66 + CGFloat(index) * 0.07)
                let distance = center * (settled || reduced ? (row.matched ? 0.035 : 0.56) : 0.73)
                if row.student != nil {
                    Circle().fill(DS.student).frame(width: 8, height: 8).position(x: center - distance, y: y)
                }
                if row.club != nil {
                    Circle().fill(DS.club).frame(width: 8, height: 8).position(x: center + distance, y: y)
                }
            }
        }
        .opacity(settled ? 0 : 1)
        .onAppear { withAnimation(reduced ? nil : .easeOut(duration: 0.35)) { settled = true } }
        .allowsHitTesting(false).accessibilityHidden(true)
    }
}
