import SwiftUI

struct VennDiagramView: View {
    let join: JoinType
    let model: JoinViewModel
    @Environment(\.colorScheme) private var scheme
    @Environment(\.dynamicTypeSize) private var type
    @Environment(\.accessibilityReduceMotion) private var reduced

    var body: some View {
        let rows = model.joinResults
        let matches = rows.filter(\.matched)
        let student = model.students.first { s in !model.clubs.contains { $0.id == s.id } }
        let club = model.clubs.first { c in !model.students.contains { $0.id == c.id } }
        VStack(spacing: 10) {
            GeometryReader { proxy in
                let d = proxy.size.width * 180 / 362
                let offset = d * 0.356
                let size = min(1.2, d / 180)
                ZStack {
                    Canvas { ctx, bounds in
                        for column in 0...20 {
                            for row in 0...10 where column < 2 || column > 18 || row == 0 || row == 10 {
                                let point = CGRect(x: (CGFloat(column) + 0.6) * bounds.width / 21.2,
                                                   y: (CGFloat(row) + 0.6) * bounds.height / 11.2,
                                                   width: 1.6, height: 1.6)
                                ctx.fill(Path(ellipseIn: point), with: .color(.secondary.opacity(0.32)))
                            }
                        }
                    }
                    circle(active: join == .left, colors: [DS.student, DS.deepBlue], d: d)
                        .offset(x: -offset)
                    circle(active: join == .right, colors: [DS.club, DS.deepOrange], d: d)
                        .offset(x: offset)
                    Circle().fill(LinearGradient(colors: [.cyan, DS.deepBlue], startPoint: .top, endPoint: .bottom))
                        .frame(width: d, height: d).offset(x: -offset)
                        .mask(Circle().frame(width: d, height: d).offset(x: offset))
                    side("Students", student?.name, student?.id, join == .left, size).offset(x: -d * 0.49)
                    side("Clubs", club?.clubName, club?.id, join == .right, size).offset(x: d * 0.49)
                    VStack(spacing: 8 * size) {
                        ForEach(matches) { row in
                            Text(String(row.id)).font(.system(size: 14 * size, weight: .bold))
                                .foregroundColor(DS.deepBlue).frame(width: 28 * size, height: 28 * size)
                                .background(.white, in: Circle())
                        }
                    }
                    if !reduced { JoinParticles(rows: rows).id(join) }
                }
                .frame(width: proxy.size.width, height: proxy.size.height)
            }
            .aspectRatio(362 / 220, contentMode: .fit)
            .background(LinearGradient(colors: scheme == .dark
                ? [Color(red: 0.09, green: 0.17, blue: 0.27), Color(red: 0.22, green: 0.17, blue: 0.14)]
                : [Color(red: 0.89, green: 0.95, blue: 1), Color(red: 1, green: 0.96, blue: 0.91)],
                startPoint: .topLeading, endPoint: .bottomTrailing))
            .clipShape(RoundedRectangle(cornerRadius: 22))
            .animation(reduced ? nil : .easeInOut(duration: 0.2), value: join)
            if type.isAccessibilitySize {
                Text("Matching IDs: " + matches.map(\.studentId).joined(separator: ", "))
            }
        }
        .frame(maxWidth: 480)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(model.vennAccessibilityDescription + " Matching IDs: " + matches.map(\.studentId).joined(separator: ", "))
    }

    private func circle(active: Bool, colors: [Color], d: CGFloat) -> some View {
        Circle().fill(LinearGradient(colors: active ? colors : [.white.opacity(scheme == .dark ? 0.05 : 0.43)],
                                      startPoint: .topLeading, endPoint: .bottomTrailing))
            .overlay(Circle().stroke(colors[0], lineWidth: 1.5))
            .frame(width: d, height: d)
    }

    private func side(_ title: String, _ name: String?, _ id: Int?, _ active: Bool, _ scale: CGFloat) -> some View {
        VStack(spacing: 4 * scale) {
            Text(title).font(.system(size: 17 * scale, weight: .bold)).padding(.bottom, 7 * scale)
            if let name, let id {
                Text(name).font(.system(size: 13 * scale, weight: .medium))
                Text("ID \(id)").font(.system(size: 11 * scale, weight: .medium))
            }
        }
        .foregroundColor(active ? .white : .primary)
    }
}
