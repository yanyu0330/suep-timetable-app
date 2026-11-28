import SwiftUI
import UIKit

struct ProfileScreen: View {
    @EnvironmentObject private var store: AppStore
    @EnvironmentObject private var credentials: CredentialStore
    @ObservedObject private var reminders = ClassReminderManager.shared

    @State private var showThemes = false
    @State private var showCredentials = false
    @State private var showResetAlert = false
    @State private var showDeleteAlert = false

    private var totalCredits: Double {
        store.courses.reduce(0) { $0 + $1.credits }
    }

    private var version: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
    }

    private var exportText: String {
        guard let data = store.exportData(), let text = String(data: data, encoding: .utf8) else { return "" }
        return text
    }

    var body: some View {
        NavigationStack {
            ZStack {
                ThemeBackground(theme: store.theme, customImage: store.customBackgroundForTheme)
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 16) {
                        profileHeader
                        statsRow
                        widgetCard
                        reminderCard
                        semesterCard
                        appearanceCard
                        credentialsCard
                        dataCard
                        aboutCard
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 10)
                    .padding(.bottom, 24)
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar(.hidden, for: .navigationBar)
            .sheet(isPresented: $showThemes) {
                ThemeSheet()
                    .environmentObject(store)
            }
            .sheet(isPresented: $showCredentials) {
                CredentialSettingsView()
                    .environmentObject(store)
                    .environmentObject(credentials)
            }
            .alert("恢复示例数据？", isPresented: $showResetAlert) {
                Button("恢复", role: .destructive) { store.resetToDemo() }
                Button("取消", role: .cancel) {}
            } message: {
                Text("当前课表、资源、待办和复习路线会被示例数据替换。")
            }
            .alert("清空所有数据？", isPresented: $showDeleteAlert) {
                Button("全部清空", role: .destructive) {
                    store.deleteAllData()
                    try? credentials.deleteAll()
                }
                Button("取消", role: .cancel) {}
            } message: {
                Text("课表、学习资源、待办、复习路线、自定义背景和已保存的平台密码都会被删除，且不可恢复。")
            }
        }
        .preferredColorScheme(store.theme.isDark ? .dark : .light)
    }

    private var profileHeader: some View {
        HStack(spacing: 13) {
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [store.theme.accent, store.theme.accent.opacity(0.55)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 58, height: 58)
                Text(String(store.settings.studentName.prefix(1)))
                    .font(.system(size: 23, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)
            }
            .overlay(
                Circle().stroke(Color.white.opacity(0.4), lineWidth: 2)
            )

            VStack(alignment: .leading, spacing: 3) {
                Text(store.settings.studentName.isEmpty ? "上电同学" : store.settings.studentName)
                    .font(.system(size: 20, weight: .heavy, design: .rounded))
                    .foregroundStyle(store.theme.ink)
                Text(store.settings.studentID.isEmpty ? "还没有填写学号" : store.settings.studentID)
                    .font(.system(size: 10.5, design: .monospaced))
                    .foregroundStyle(store.theme.secondaryInk)
                Text(store.settings.semesterName)
                    .font(.system(size: 9.5, weight: .medium))
                    .foregroundStyle(store.theme.accent)
            }
            Spacer()
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 23, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [store.theme.accent.opacity(store.theme.isDark ? 0.24 : 0.13), store.theme.cardFill],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 23, style: .continuous)
                        .stroke(store.theme.accent.opacity(0.17), lineWidth: 1)
                )
        )
    }

    private var statsRow: some View {
        HStack(spacing: 8) {
            statTile(value: "\(store.courses.count)", label: "门课程", symbol: "calendar")
            statTile(value: String(format: "%.1f", totalCredits), label: "总学分", symbol: "rosette")
            statTile(value: "\(store.resources.count)", label: "个资源", symbol: "books.vertical")
            statTile(value: "\(store.completedTodos.count)", label: "项完成", symbol: "checkmark.seal")
        }
    }

    private func statTile(value: String, label: String, symbol: String) -> some View {
        VStack(spacing: 5) {
            Image(systemName: symbol)
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(store.theme.accent)
            Text(value)
                .font(.system(size: 16, weight: .heavy, design: .rounded))
                .foregroundStyle(store.theme.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(label)
                .font(.system(size: 8.5))
                .foregroundStyle(store.theme.secondaryInk)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 11)
        .background(
            RoundedRectangle(cornerRadius: 15, style: .continuous)
                .fill(store.theme.cardFill)
                .overlay(
                    RoundedRectangle(cornerRadius: 15, style: .continuous)
                        .stroke(store.theme.cardStroke, lineWidth: 1)
                )
        )
    }

    private var reminderCard: some View {
        GlassCard(theme: store.theme) {
            VStack(alignment: .leading, spacing: 11) {
                HStack {
                    cardHeader("上课提醒", symbol: "bell.badge.fill")
                    Spacer()
                    Text(reminderStatusText)
                        .font(.system(size: 9, weight: .semibold))
                        .foregroundStyle(reminderStatusColor)
                        .multilineTextAlignment(.trailing)
                }

                Toggle(isOn: reminderToggle) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("上课前自动提醒")
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundStyle(store.theme.ink)
                        Text("按教务课表每周自动安排，离线也能收到")
                            .font(.system(size: 8.8))
                            .foregroundStyle(store.theme.secondaryInk)
                    }
                }
                .tint(store.theme.accent)

                HStack {
                    Text("提前时间")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(store.theme.ink)
                    Spacer()
                    Menu {
                        ForEach(ClassReminderManager.leadOptions, id: \.self) { minutes in
                            Button {
                                store.updateSettings { $0.classReminderLeadMinutes = minutes }
                                Task { await ClassReminderManager.shared.sync(store: store) }
                            } label: {
                                if reminderLead == minutes {
                                    Label(leadTitle(minutes), systemImage: "checkmark")
                                } else {
                                    Text(leadTitle(minutes))
                                }
                            }
                        }
                    } label: {
                        HStack(spacing: 5) {
                            Text(leadTitle(reminderLead))
                                .font(.system(size: 11, weight: .semibold))
                            Image(systemName: "chevron.up.chevron.down")
                                .font(.system(size: 8, weight: .bold))
                        }
                        .foregroundStyle(store.theme.accent)
                        .padding(.horizontal, 11)
                        .padding(.vertical, 7)
                        .background(Capsule().fill(store.theme.accent.opacity(0.10)))
                    }
                }
                .opacity((store.settings.classReminderEnabled ?? true) ? 1 : 0.45)
                .disabled(!(store.settings.classReminderEnabled ?? true))

                if reminders.authorization == .denied {
                    Button {
                        if let url = URL(string: UIApplication.openSettingsURLString) {
                            UIApplication.shared.open(url)
                        }
                    } label: {
                        Text("通知权限被关闭，去系统设置开启")
                            .font(.system(size: 9.5, weight: .semibold))
                            .foregroundStyle(store.theme.accent)
                    }
                    .buttonStyle(.plain)
                } else {
                    Text("课程或学期修改后会自动重排；系统最多保留 64 条待发提醒。")
                        .font(.system(size: 8.8))
                        .foregroundStyle(store.theme.secondaryInk.opacity(0.85))
                        .lineSpacing(2)
                }
            }
        }
    }

    private var reminderLead: Int {
        store.settings.classReminderLeadMinutes ?? 10
    }

    private func leadTitle(_ minutes: Int) -> String {
        minutes == 0 ? "上课时" : "提前 \(minutes) 分钟"
    }

    private var reminderToggle: Binding<Bool> {
        Binding(
            get: { store.settings.classReminderEnabled ?? true },
            set: { value in
                store.updateSettings { $0.classReminderEnabled = value }
                Task {
                    if value {
                        _ = await ClassReminderManager.shared.requestAuthorization()
                    }
                    await ClassReminderManager.shared.sync(store: store)
                }
            }
        )
    }

    private var reminderStatusText: String {
        switch reminders.authorization {
        case .authorized, .provisional:
            return reminders.scheduledCount > 0 ? "已安排 \(reminders.scheduledCount) 次" : "暂无待安排"
        case .denied:
            return "权限未开启"
        case .notDetermined:
            return "等待授权"
        default:
            return "暂不可用"
        }
    }

    private var reminderStatusColor: Color {
        switch reminders.authorization {
        case .authorized, .provisional:
            return reminders.scheduledCount > 0 ? Color(hex: "22A67A") : store.theme.secondaryInk
        default:
            return Color(hex: "E08A2E")
        }
    }

    private var semesterCard: some View {
        GlassCard(theme: store.theme) {
            VStack(alignment: .leading, spacing: 12) {
                cardHeader("学期与个人信息", symbol: "graduationcap.fill")

                fieldLabel("姓名")
                ThemedField(title: "姓名", placeholder: "你的名字", text: Binding(
                    get: { store.settings.studentName },
                    set: { value in store.updateSettings { $0.studentName = value } }
                ), theme: store.theme, showsTitle: false)

                fieldLabel("学号")
                ThemedField(title: "学号", placeholder: "2026xxxxxx", text: Binding(
                    get: { store.settings.studentID },
                    set: { value in store.updateSettings { $0.studentID = value } }
                ), theme: store.theme, keyboard: .numbersAndPunctuation, showsTitle: false)

                fieldLabel("学期名称")
                ThemedField(title: "学期名称", placeholder: "2026-2027 学年第一学期", text: Binding(
                    get: { store.settings.semesterName },
                    set: { value in store.updateSettings { $0.semesterName = value } }
                ), theme: store.theme, showsTitle: false)

                Divider().overlay(store.theme.ink.opacity(0.08))

                HStack {
                    Text("开学日期")
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(store.theme.ink)
                    Spacer()
                    DatePicker("", selection: Binding(
                        get: { store.settings.semesterStart },
                        set: { value in store.updateSettings { $0.semesterStart = value } }
                    ), displayedComponents: .date)
                    .labelsHidden()
                    .datePickerStyle(.compact)
                    .tint(store.theme.accent)
                }

                Stepper(value: Binding(
                    get: { store.settings.totalWeeks },
                    set: { value in store.updateSettings { $0.totalWeeks = max(1, min(30, value)) } }
                ), in: 1...30) {
                    HStack {
                        Text("学期总周数")
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundStyle(store.theme.ink)
                        Spacer()
                        Text("\(store.settings.totalWeeks) 周")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(store.theme.secondaryInk)
                    }
                }

                Toggle(isOn: Binding(
                    get: { store.settings.showWeekends },
                    set: { value in store.updateSettings { $0.showWeekends = value } }
                )) {
                    Text("课表显示周六、周日")
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(store.theme.ink)
                }
                .tint(store.theme.accent)

                Text("修改后自动保存，课表周次会同步更新。")
                    .font(.system(size: 9))
                    .foregroundStyle(store.theme.secondaryInk)
            }
        }
    }

    private var appearanceCard: some View {
        Button {
            showThemes = true
        } label: {
            GlassCard(theme: store.theme) {
                VStack(alignment: .leading, spacing: 11) {
                    HStack {
                        cardHeader("外观主题", symbol: "paintpalette.fill")
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(store.theme.secondaryInk)
                    }
                    HStack(spacing: 8) {
                        ForEach(ThemeCatalog.all) { theme in
                            Circle()
                                .fill(theme.gradient)
                                .frame(width: 25, height: 25)
                                .overlay(
                                    Circle().stroke(
                                        store.settings.themeID == theme.id ? store.theme.ink.opacity(0.75) : Color.clear,
                                        lineWidth: 2
                                    )
                                )
                        }
                        Spacer()
                        Text(store.theme.name)
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(store.theme.ink)
                    }
                    Text("内置 6 套主题，或从相册选择一张照片作为课表背景。")
                        .font(.system(size: 9.5))
                        .foregroundStyle(store.theme.secondaryInk)
                }
            }
        }
        .buttonStyle(.plain)
    }

    private var widgetCard: some View {
        GlassCard(theme: store.theme) {
            VStack(alignment: .leading, spacing: 11) {
                HStack {
                    cardHeader("桌面小组件", symbol: "square.grid.2x2.fill")
                    Spacer()
                    Text("\(store.courses.count) 门课 · \(store.pendingTodos.count) 项待办")
                        .font(.system(size: 9.5, weight: .semibold))
                        .foregroundStyle(store.theme.secondaryInk)
                }

                HStack(spacing: 8) {
                    widgetSizeChip("小", detail: "下一节")
                    widgetSizeChip("中", detail: "今日课程")
                    widgetSizeChip("大", detail: "一周课表")
                }

                Text("长按桌面空白处 → 左上角「+」→ 搜索「上电课表」→ 选择课表或待办，再挑小、中、大尺寸。")
                    .font(.system(size: 9.5))
                    .foregroundStyle(store.theme.secondaryInk)
                    .lineSpacing(3)

                Text("课表每 20 分钟、待办每 15 分钟自动刷新；点小组件会直接打开对应页面。")
                    .font(.system(size: 9))
                    .foregroundStyle(store.theme.secondaryInk.opacity(0.85))
                    .lineSpacing(2)

                Text("免费 Apple ID 签名不含 App Group，小组件可能显示空数据；完整数据需要付费开发者账号。")
                    .font(.system(size: 8.5))
                    .foregroundStyle(store.theme.secondaryInk.opacity(0.75))
                    .lineSpacing(2)
            }
        }
    }

    private func widgetSizeChip(_ title: String, detail: String) -> some View {
        VStack(spacing: 3) {
            Text(title)
                .font(.system(size: 12, weight: .heavy, design: .rounded))
                .foregroundStyle(store.theme.accent)
            Text(detail)
                .font(.system(size: 8.5))
                .foregroundStyle(store.theme.secondaryInk)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 9)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(store.theme.accent.opacity(0.08))
        )
    }

    private var credentialsCard: some View {
        Button {
            showCredentials = true
        } label: {
            GlassCard(theme: store.theme) {
                VStack(alignment: .leading, spacing: 11) {
                    HStack {
                        cardHeader("平台账号与自动登录", symbol: "lock.shield.fill")
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(store.theme.secondaryInk)
                    }

                    HStack(spacing: 10) {
                        ForEach(CredentialTarget.allCases) { target in
                            let saved = credentials.summary(for: target) != nil
                            ZStack(alignment: .bottomTrailing) {
                                Circle()
                                    .fill(Color(hex: target.tintHex).opacity(saved ? 0.18 : 0.07))
                                    .frame(width: 32, height: 32)
                                    .overlay(
                                        Image(systemName: target.icon)
                                            .font(.system(size: 12, weight: .semibold))
                                            .foregroundStyle(saved ? Color(hex: target.tintHex) : store.theme.secondaryInk.opacity(0.55))
                                    )
                                if saved {
                                    Image(systemName: "checkmark.circle.fill")
                                        .font(.system(size: 10, weight: .bold))
                                        .foregroundStyle(Color(hex: "22A67A"))
                                        .background(Circle().fill(store.theme.cardFill))
                                }
                            }
                        }
                        Spacer()
                        Text("\(credentials.savedCount)/\(CredentialTarget.allCases.count) 已保存")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(store.theme.secondaryInk)
                    }

                    Text("保存统一认证、智慧树、学习通、中国大学 MOOC 的账号，登录页会自动填写。密码只存在本机 Keychain。")
                        .font(.system(size: 9.5))
                        .foregroundStyle(store.theme.secondaryInk)
                        .lineSpacing(3)
                }
            }
        }
        .buttonStyle(.plain)
    }

    private var dataCard: some View {
        GlassCard(theme: store.theme) {
            VStack(alignment: .leading, spacing: 11) {
                cardHeader("数据管理", symbol: "externaldrive.fill")

                if !exportText.isEmpty {
                    ShareLink(item: exportText, preview: SharePreview("上电课表数据备份")) {
                        rowLabel(title: "导出数据备份", subtitle: "JSON 格式，包含课表、资源与待办", symbol: "square.and.arrow.up", tint: store.theme.accent)
                    }
                    .buttonStyle(.plain)
                    Divider().overlay(store.theme.ink.opacity(0.07))
                }

                Button {
                    showResetAlert = true
                } label: {
                    rowLabel(title: "恢复示例数据", subtitle: "用内置示例重新体验全部功能", symbol: "arrow.counterclockwise", tint: Color(hex: "F0A43A"))
                }
                .buttonStyle(.plain)

                Divider().overlay(store.theme.ink.opacity(0.07))

                Button {
                    showDeleteAlert = true
                } label: {
                    rowLabel(title: "清空所有数据", subtitle: "删除本机保存的全部内容", symbol: "trash", tint: Color(hex: "E05252"))
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var aboutCard: some View {
        GlassCard(theme: store.theme) {
            VStack(alignment: .leading, spacing: 11) {
                cardHeader("关于", symbol: "info.circle.fill")

                HStack(spacing: 11) {
                    Image(systemName: "calendar.badge.clock")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 42, height: 42)
                        .background(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(store.theme.accent)
                        )
                    VStack(alignment: .leading, spacing: 2) {
                        Text("上电课表")
                            .font(.system(size: 13, weight: .bold, design: .rounded))
                            .foregroundStyle(store.theme.ink)
                        Text("版本 \(version) · 为上海电力大学同学设计")
                            .font(.system(size: 9.5))
                            .foregroundStyle(store.theme.secondaryInk)
                    }
                }

                Text("这是一款非官方工具，课表数据来自你登录教务系统后手动导入。App 不会上传你的成绩、课表或邮箱内容。")
                    .font(.system(size: 9.5))
                    .foregroundStyle(store.theme.secondaryInk)
                    .lineSpacing(3)

                Divider().overlay(store.theme.ink.opacity(0.07))

                HStack(spacing: 7) {
                    linkButton("教务系统", url: "https://jw.shiep.edu.cn/eams/index.action")
                    linkButton("本科生院", url: "https://jwc.shiep.edu.cn/")
                    linkButton("统一认证", url: "https://ids.shiep.edu.cn/authserver/login")
                }
            }
        }
    }

    private func cardHeader(_ title: String, symbol: String) -> some View {
        HStack(spacing: 7) {
            Image(systemName: symbol)
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(store.theme.accent)
            Text(title)
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .foregroundStyle(store.theme.ink)
        }
    }

    private func fieldLabel(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 9.5, weight: .semibold))
            .foregroundStyle(store.theme.secondaryInk)
            .padding(.bottom, -6)
    }

    private func rowLabel(title: String, subtitle: String, symbol: String, tint: Color) -> some View {
        HStack(spacing: 11) {
            Image(systemName: symbol)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(tint)
                .frame(width: 30, height: 30)
                .background(Circle().fill(tint.opacity(0.11)))
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(store.theme.ink)
                Text(subtitle)
                    .font(.system(size: 9))
                    .foregroundStyle(store.theme.secondaryInk)
            }
            Spacer()
            Image(systemName: "chevron.right")
                .font(.system(size: 9, weight: .bold))
                .foregroundStyle(store.theme.secondaryInk.opacity(0.6))
        }
    }

    private func linkButton(_ title: String, url: String) -> some View {
        Button {
            if let target = URL(string: url) { UIApplication.shared.open(target) }
        } label: {
            Text(title)
                .font(.system(size: 9.5, weight: .semibold))
                .foregroundStyle(store.theme.accent)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 7)
                .background(
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .fill(store.theme.accent.opacity(0.09))
                )
        }
        .buttonStyle(.plain)
    }
}
