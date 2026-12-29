import SwiftUI

struct MainView: View {
    @StateObject private var join = JoinViewModel()
    @StateObject private var multi = MultiTableViewModel()
    @StateObject private var tutor = AITutorViewModel()
    @StateObject private var quests = QuestViewModel()
    @StateObject private var progress = GameProgressViewModel()
    @State private var section: AppSection = .exploration
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduced
    #if os(iOS)
    @Environment(\.horizontalSizeClass) private var width
    private var compact: Bool { width == .compact }
    #else
    private let compact = false
    #endif

    private var sidebarSelection: Binding<AppSection?> {
        Binding(get: { section }, set: { if let item = $0 { section = item } })
    }

    var body: some View {
        Group {
            if compact {
                TabView(selection: $section) {
                    ForEach(AppSection.allCases) { item in
                        NavigationStack { screen(item) }
                            .tabItem { Label(item.rawValue, systemImage: item.icon) }
                            .tag(item)
                    }
                }
            } else {
                NavigationSplitView {
                    List(AppSection.allCases, selection: sidebarSelection) { item in
                        NavigationLink(value: item) { Label(item.rawValue, systemImage: item.icon) }
                    }
                    .navigationTitle("SQLQuest")
                } detail: {
                    screen(section)
                }
            }
        }
        .onAppear {
            tutor.context.activeJoin = join.selectedJoin
            updateTimer()
        }
        .onChange(of: section) { _ in updateTimer() }
        .onChange(of: scenePhase) { _ in updateTimer() }
        .onDisappear { quests.stopTimer() }
        .onChange(of: join.selectedJoin) { tutor.context.activeJoin = $0 }
        .transaction { if reduced { $0.disablesAnimations = true; $0.animation = nil } }
    }

    private func updateTimer() {
        if section == .quest && scenePhase == .active {
            quests.startTimer(progress: progress)
        } else {
            quests.stopTimer()
        }
    }

    @ViewBuilder private func screen(_ item: AppSection) -> some View {
        switch item {
        case .exploration: ExplorationView(model: join)
        case .advanced: AdvancedExplorationView(model: multi)
        case .quest:
            QuestView(questVM: quests, progressVM: progress) { quest in
                section = .ai
                tutor.explainFailedQuest(quest)
            }
        case .ai:
            AITutorView(vm: tutor, join: join.selectedJoin) { section = .exploration }
        }
    }
}
