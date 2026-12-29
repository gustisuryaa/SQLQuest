import SwiftUI

struct VennDiagramView: View {
    let join: JoinType
    let students: String
    let clubs: String
    let rows: [JoinedResult]
    private var matched: Int { rows.filter(\.matched).count }

    var body: some View {
        VStack(spacing: 8) {
            Canvas { context, size in
                let d = min(size.width / 1.6, size.height) - 4
                let left = Path(ellipseIn: CGRect(x: size.width / 2 - 0.8*d, y: 2, width: d, height: d))
                let right = Path(ellipseIn: CGRect(x: size.width / 2 - 0.2*d, y: 2, width: d, height: d))
                var fill = context
                if join == .inner { fill.clip(to: right) }
                let tint: Color = join == .right ? DS.club : DS.student
                fill.fill(join == .right ? right : left, with: .color(tint.opacity(0.26)))
                context.stroke(left, with: .color(DS.student), lineWidth: 2)
                context.stroke(right, with: .color(DS.club), lineWidth: 2)
                for (offset, name) in [(-0.48, students), (0.0, String(matched)), (0.48, clubs)] {
                    context.draw(Text(name).font(.system(size: min(15, d * 0.085), weight: .semibold)),
                                 at: CGPoint(x: size.width / 2 + d * offset, y: 2 + d / 2))
                }
            }
            .aspectRatio(1.6, contentMode: .fit)
            .overlay { JoinParticles(rows: rows).id(join) }
            .frame(maxWidth: 300)
            Text("\(matched) matching pairs").font(.footnote).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(students) \(join.rawValue) \(clubs). \(matched) matching pairs. \(join.sqlDescription)")
    }
}
