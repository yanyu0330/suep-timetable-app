import SwiftUI
import UIKit

enum AppTab: String, CaseIterable, Identifiable {
    case timetable
    case learning
    case todo
    case mail
    case profile

    var id: String { rawValue }

    var title: String {
        switch self {
        case .timetable: return "课表"
        case .learning: return "学习"
        case .todo: return "待办"
        case .mail: return "邮箱"
        case .profile: return "我的"
        }
    }

    var icon: String {
        switch self {
        case .timetable: return "calendar"
        case .learning: return "sparkles"
        case .todo: return "checklist"
        case .mail: return "envelope"
        case .profile: return "person.crop.circle"
        }
    }

    var filledIcon: String {
        switch self {
        case .timetable: return "calendar"
        case .learning: return "sparkles"
        case .todo: return "checklist"
        case .mail: return "envelope.fill"
        case .profile: return "person.crop.circle.fill"
        }
    }

    static var launchDefault: AppTab {
        let args = ProcessInfo.processInfo.arguments
        if let index = args.firstIndex(of: "-tab"), args.indices.contains(index + 1),
           let tab = AppTab(rawValue: args[index + 1]) {
            return tab
        }
        return .timetable
    }
}

struct RootTabView: View {
    @EnvironmentObject private var store: AppStore
    @State private var selectedTab: AppTab = AppTab.launchDefault
    @State private var showWelcome = false
    @State private var debugPreview: DebugPreviewItem? = DebugPreviewItem.launch

    var body: some View {
        ZStack {
            ThemeBackground(theme: store.theme, customImage: store.customBackgroundForTheme)

            VStack(spacing: 0) {
                Group {
                    switch selectedTab {
                    case .timetable:
                        TimetableScreen()
                    case .learning:
                        LearningScreen()
                    case .todo:
                        TodoScreen()
                    case .mail:
                        MailScreen()
                    case .profile:
                        ProfileScreen()
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                tabBar
            }
        }
        .preferredColorScheme(store.theme.isDark ? .dark : .light)
        .fullScreenCover(isPresented: $showWelcome) {
            WelcomeView {
                showWelcome = false
            }
            .environmentObject(store)
        }
        .fullScreenCover(item: $debugPreview) { item in
            DebugPreviewHost(kind: item.id)
                .environmentObject(store)
        }
        .onAppear {
            if !store.settings.hasSeenWelcome {
                showWelcome = true
            }
            consumePendingTab()
        }
        .onReceive(NotificationCenter.default.publisher(for: .suepOpenTab)) { note in
            guard let raw = note.object as? String, let tab = AppTab(rawValue: raw) else { return }
            withAnimation(.spring(response: 0.32, dampingFraction: 0.82)) {
                selectedTab = tab
            }
            UserDefaults.standard.removeObject(forKey: "suep.pendingTab")
        }
        .task {
            // 截图/脚本启动时可以用 -noReminders 跳过权限弹窗。
            guard !ProcessInfo.processInfo.arguments.contains("-noReminders") else { return }
            await ClassReminderManager.shared.sync(store: store)
        }
        .onChange(of: store.courses) { _, _ in
            Task { await ClassReminderManager.shared.sync(store: store) }
        }
        .onChange(of: store.settings.semesterStart) { _, _ in
            Task { await ClassReminderManager.shared.sync(store: store) }
        }
        .onChange(of: store.settings.totalWeeks) { _, _ in
            Task { await ClassReminderManager.shared.sync(store: store) }
        }
        .onChange(of: store.settings.classReminderEnabled) { _, _ in
            Task { await ClassReminderManager.shared.sync(store: store) }
        }
        .onChange(of: store.settings.classReminderLeadMinutes) { _, _ in
            Task { await ClassReminderManager.shared.sync(store: store) }
        }
    }

    private func consumePendingTab() {
        guard let raw = UserDefaults.standard.string(forKey: "suep.pendingTab"),
              let tab = AppTab(rawValue: raw) else { return }
        selectedTab = tab
        UserDefaults.standard.removeObject(forKey: "suep.pendingTab")
    }

    private var tabBar: some View {
        HStack(spacing: 2) {
            ForEach(AppTab.allCases) { tab in
                Button {
                    if selectedTab != tab {
                        UIImpactFeedbackGenerator(style: .soft).impactOccurred()
                        withAnimation(.spring(response: 0.32, dampingFraction: 0.82)) {
                            selectedTab = tab
                        }
                    }
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: selectedTab == tab ? tab.filledIcon : tab.icon)
                            .font(.system(size: 19, weight: selectedTab == tab ? .semibold : .regular))
                            .symbolRenderingMode(.hierarchical)
                            .frame(height: 22)
                        Text(tab.title)
                            .font(.system(size: 10, weight: selectedTab == tab ? .bold : .medium, design: .rounded))
                    }
                    .foregroundStyle(selectedTab == tab ? store.theme.accent : store.theme.ink.opacity(0.55))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 3)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 7)
        .background(
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .fill(.ultraThinMaterial)
                .overlay(
                    RoundedRectangle(cornerRadius: 26, style: .continuous)
                        .stroke(store.theme.cardStroke, lineWidth: 1)
                )
                .shadow(color: Color.black.opacity(store.theme.isDark ? 0.35 : 0.10), radius: 20, x: 0, y: 8)
        )
        .padding(.horizontal, 14)
        .padding(.bottom, 6)
    }
}

extension Notification.Name {
    static let suepOpenTab = Notification.Name("suep.openTab")
}
