import SwiftUI

struct ThreeWayVennView: View {
    @Environment(\.colorScheme) private var scheme
    let first: JoinType
    let second: JoinType

    var body: some View {
        VStack(spacing: 12) {
            Canvas { ctx, size in
                let d = min(size.width / 1.75, size.height / 1.6) - 4
                let x = size.width / 2
                for (dx, dy, name, color) in [(-0.36, 0.0, "Students", DS.student),
                                               (0.36, 0.0, "Enrollments", Color.teal),
                                               (0.0, 0.58, "Courses", DS.club)] {
                    let rect = CGRect(x: x + (dx - 0.5) * d, y: 2 + dy * d, width: d, height: d)
                    let path = Path(ellipseIn: rect)
                    ctx.fill(path, with: .color(color.opacity(0.08)))
                    ctx.stroke(path, with: .color(color), lineWidth: 2)
                    ctx.draw(Text(name).font(.system(size: min(15, d * 0.095), weight: .medium)),
                             at: CGPoint(x: rect.midX + dx * 0.18 * d, y: rect.midY + (dy == 0 ? -0.21 : 0.16) * d))
                }
                for (step, join, offset) in [(1, first, 0.54), (2, second, 0.82)] {
                    let label = "\(step)  " + join.rawValue
                    let area = CGRect(x: x - 0.35*d, y: 2 + (offset - 0.068)*d, width: 0.7*d, height: 0.136*d)
                    ctx.fill(Path(roundedRect: area, cornerRadius: 4), with: .color(scheme == .dark ? .black : .white))
                    ctx.draw(Text(label).font(.system(size: min(13, d * 0.085), weight: .semibold, design: .monospaced)),
                             at: CGPoint(x: x, y: 2 + offset * d))
                }
            }
            .aspectRatio(1.1, contentMode: .fit).frame(maxWidth: 300).accessibilityHidden(true)
            Text("Students \(first.rawValue) Enrollments, then \(second.rawValue) Courses.")
                .font(.subheadline).fixedSize(horizontal: false, vertical: true)
            Text("The circles show table relationships. Follow the two steps for actual row counts.")
                .font(.footnote).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
        }
    }
}
