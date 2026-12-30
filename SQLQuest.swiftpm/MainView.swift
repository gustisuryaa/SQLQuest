import SwiftUI

struct MainView: View {
    @StateObject private var join = JoinViewModel()
    @StateObject private var multi = MultiTableViewModel()
    @StateObject private var tutor = AITutorViewModel()
    @StateObject private var quests = QuestViewModel()
    @StateObject private var progress = GameProgressViewModel()
    @State private var configureTutor = false
    @State private var settings = false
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
                    sidebar
                    .navigationSplitViewColumnWidth(min: 180, ideal: 224, max: 300)
                    .navigationTitle("SQLQuest")
                    .safeAreaInset(edge: .bottom) {
                        VStack(alignment: .leading, spacing: 10) {
                            if section != .quest {
                                Text(progress.level).font(.headline)
                                Text("\(progress.totalXP) XP").font(.subheadline).foregroundStyle(.secondary)
                                ProgressView(value: progress.levelProgress).accessibilityLabel("Level progress")
                            }
                            Button { settings = true } label: {
                                Label { Text("Settings") } icon: {
                                    Color.secondary.frame(width: 18, height: 20).mask(Image(systemName: "gearshape"))
                                }
                                    .frame(minHeight: 44)
                            }.buttonStyle(.plain)
                        }.padding(.horizontal, 20).padding(.bottom, 10)
                    }
                } detail: {
                    screen(section)
                }
            }
        }
        .sheet(isPresented: $settings, onDismiss: {
            if configureTutor { configureTutor = false; tutor.showKeyEntry = true }
        }) {
            DetailSheet(title: "Settings") {
                Text("Tutor").font(.headline)
                Text(tutor.apiKey.isEmpty ? "Offline simulation" : "Claude API")
                Button("Tutor settings") { section = .ai; configureTutor = true; settings = false }
                    .disabled(tutor.isLoading)
                Divider()
                Text("Practice").font(.headline)
                Text("\(progress.level) · \(progress.totalXP) XP")
                Button("Manage progress") { section = .quest; settings = false }
            }
        }
        .onAppear {
            tutor.context.multi = multi
            tutor.context.activeJoin = join.selectedJoin
            updateTimer()
        }
        .onChange(of: section) { _ in updateTimer() }
        .onChange(of: quests.pendingSwitch) { _ in updateTimer() }
        .onChange(of: settings) { _ in updateTimer() }
        .onChange(of: scenePhase) { _ in updateTimer() }
        .onDisappear { quests.stopTimer() }
        .onChange(of: join.selectedJoin) { tutor.context.activeJoin = $0 }
        .transaction { if reduced { $0.disablesAnimations = true; $0.animation = nil } }
    }

    @ViewBuilder private var sidebar: some View {
        #if os(macOS)
        ScrollView {
            VStack(alignment: .leading, spacing: 6) {
                Text("SQLQuest").font(.title.bold()).padding(.horizontal, 12).padding(.bottom, 24)
                Text("Learn").font(.subheadline.weight(.semibold)).foregroundStyle(.secondary).padding(.horizontal, 12)
                ForEach(AppSection.allCases) { item in
                    Button { section = item } label: {
                        HStack(spacing: 8) {
                            (section == item ? Color.white : Color.blue)
                                .frame(width: 18, height: 20)
                                .mask(Image(systemName: item.icon))
                                .accessibilityHidden(true)
                            Text(item.rawValue)
                        }
                            .font(.system(size: 15, weight: section == item ? .semibold : .regular))
                            .foregroundColor(section == item ? .white : .primary)
                            .padding(.horizontal, 12).frame(maxWidth: .infinity, minHeight: 36, alignment: .leading)
                            .background(section == item ? Color.accentColor : .clear, in: RoundedRectangle(cornerRadius: 10))
                            .contentShape(Rectangle())
                    }.buttonStyle(.plain)
                        .accessibilityAddTraits(section == item ? .isSelected : [])
                }
            }.padding(12)
        }.background(DS.canvas)
        #else
        List(selection: sidebarSelection) {
            Section("Learn") {
                ForEach(AppSection.allCases) { item in
                    NavigationLink(value: item) { Label(item.rawValue, systemImage: item.icon) }
                }
            }
        }.listStyle(.sidebar)
        #endif
    }

    private func updateTimer() {
        if section == .quest && scenePhase == .active && !settings {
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
            QuestView(questVM: quests, progressVM: progress, isActive: section == .quest) { quest in
                section = .ai
                tutor.explainFailedQuest(quest)
            }
        case .ai:
            AITutorView(vm: tutor, join: join.selectedJoin, multi: multi) { section = $0 }
        }
    }
}
