import SwiftUI

struct WelcomeView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss
    @State private var page = 0
    let onFinish: () -> Void

    var body: some View {
        ZStack {
            ThemeBackground(theme: store.theme, customImage: nil)
            VStack(spacing: 0) {
                HStack {
                    HStack(spacing: 8) {
                        Image(systemName: "bolt.fill")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 24, height: 24)
                            .background(Circle().fill(store.theme.accent))
                        Text("SUEP · 上电课表")
                            .font(.system(size: 13, weight: .bold, design: .rounded))
                            .foregroundStyle(store.theme.ink)
                    }
                    Spacer()
                    Button("跳过") { finish() }
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(store.theme.secondaryInk)
                }
                .padding(.horizontal, 24)
                .padding(.top, 16)

                TabView(selection: $page) {
                    welcomePage(
                        icon: "calendar.badge.clock",
                        kicker: "01 · 课表",
                        title: "一周课程，\n一眼看清",
                        subtitle: "从教务系统导入，或手动添加。周次、教室、教师和单双周，都替你整理好。",
                        accent: store.theme.accent
                    ) {
                        MiniTimetableArt(theme: store.theme)
                    }
                    .tag(0)

                    welcomePage(
                        icon: "books.vertical.fill",
                        kicker: "02 · 学习",
                        title: "分散的平台，\n收进一个入口",
                        subtitle: "智慧树、学习通、中国大学MOOC，登录一次即可收藏课程页，随时回到学习现场。",
                        accent: Color(hex: "22A67A")
                    ) {
                        PlatformsArt(theme: store.theme)
                    }
                    .tag(1)

                    welcomePage(
                        icon: "point.topleft.down.to.point.bottomright.curvepath",
                        kicker: "03 · 规划",
                        title: "复习有路线，\n今天有重点",
                        subtitle: "按考试日期拆成诊断、回顾、突破、冲刺四段，自动生成待办，照着做就好。",
                        accent: Color(hex: "8B5CF6")
                    ) {
                        PlanArt(theme: store.theme)
                    }
                    .tag(2)
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .animation(.easeInOut, value: page)

                HStack(spacing: 7) {
                    ForEach(0..<3, id: \.self) { index in
                        Capsule()
                            .fill(index == page ? store.theme.accent : store.theme.ink.opacity(0.18))
                            .frame(width: index == page ? 24 : 7, height: 7)
                            .animation(.spring(response: 0.3, dampingFraction: 0.8), value: page)
                    }
                }
                .padding(.bottom, 18)

                Button {
                    if page < 2 {
                        withAnimation { page += 1 }
                    } else {
                        finish()
                    }
                } label: {
                    HStack(spacing: 8) {
                        Text(page == 2 ? "开始使用" : "继续")
                        Image(systemName: page == 2 ? "checkmark" : "arrow.right")
                            .font(.system(size: 13, weight: .bold))
                    }
                }
                .buttonStyle(PrimaryButtonStyle(accent: store.theme.accent))
                .padding(.horizontal, 24)
                .padding(.bottom, 14)

                if page < 2 {
                    Button("已经会用，直接进入") { finish() }
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(store.theme.secondaryInk)
                        .padding(.bottom, 10)
                } else {
                    Text("数据只保存在这台设备上")
                        .font(.system(size: 11))
                        .foregroundStyle(store.theme.secondaryInk)
                        .padding(.bottom, 10)
                }
            }
        }
        .interactiveDismissDisabled()
    }

    private func welcomePage<Content: View>(
        icon: String,
        kicker: String,
        title: String,
        subtitle: String,
        accent: Color,
        @ViewBuilder art: () -> Content
    ) -> some View {
        VStack(spacing: 0) {
            Spacer(minLength: 8)
            art()
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 24)
            Spacer(minLength: 18)
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 8) {
                    Image(systemName: icon)
                        .font(.system(size: 12, weight: .bold))
                    Text(kicker)
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .tracking(1.4)
                }
                .foregroundStyle(accent)
                Text(title)
                    .font(.system(size: 30, weight: .heavy, design: .rounded))
                    .foregroundStyle(store.theme.ink)
                    .lineSpacing(2)
                Text(subtitle)
                    .font(.system(size: 14))
                    .foregroundStyle(store.theme.secondaryInk)
                    .lineSpacing(5)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 28)
            Spacer(minLength: 8)
        }
    }

    private func finish() {
        store.updateSettings { $0.hasSeenWelcome = true }
        onFinish()
    }
}

private struct MiniTimetableArt: View {
    let theme: AppTheme
    private struct MiniBlock: Identifiable {
        let id: Int
        let day: Int
        let row: Int
        let span: Int
        let name: String
        let hex: String
    }
    private let blocks: [MiniBlock] = [
        MiniBlock(id: 1, day: 0, row: 0, span: 2, name: "高数", hex: "3E6BFF"),
        MiniBlock(id: 2, day: 1, row: 0, span: 1, name: "英语", hex: "E45C8C"),
        MiniBlock(id: 3, day: 2, row: 1, span: 2, name: "电路", hex: "FF7A59"),
        MiniBlock(id: 4, day: 3, row: 2, span: 1, name: "物理", hex: "2AA7C8"),
        MiniBlock(id: 5, day: 4, row: 3, span: 2, name: "制图", hex: "F0A43A"),
        MiniBlock(id: 6, day: 1, row: 2, span: 1, name: "体育", hex: "22A67A")
    ]

    var body: some View {
        GlassCard(theme: theme, padding: 12) {
            VStack(spacing: 8) {
                HStack {
                    Text("第 11 周")
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .foregroundStyle(theme.ink)
                    Spacer()
                    Text("11/16 - 11/22")
                        .font(.system(size: 9, weight: .medium))
                        .foregroundStyle(theme.secondaryInk)
                }
                HStack(spacing: 4) {
                    Text("").frame(width: 16)
                    ForEach(["一", "二", "三", "四", "五"], id: \.self) { day in
                        Text(day)
                            .font(.system(size: 9, weight: .semibold))
                            .foregroundStyle(theme.secondaryInk)
                            .frame(maxWidth: .infinity)
                    }
                }
                HStack(alignment: .top, spacing: 4) {
                    VStack(spacing: 0) {
                        ForEach(1...5, id: \.self) { index in
                            Text("\(index)")
                                .font(.system(size: 8, weight: .medium))
                                .foregroundStyle(theme.secondaryInk.opacity(0.7))
                                .frame(height: 34)
                        }
                    }
                    .frame(width: 16)
                    ForEach(0..<5, id: \.self) { day in
                        ZStack(alignment: .top) {
                            VStack(spacing: 0) {
                                ForEach(0..<5, id: \.self) { _ in
                                    Rectangle()
                                        .fill(theme.ink.opacity(0.05))
                                        .frame(height: 1)
                                        .frame(maxHeight: .infinity, alignment: .top)
                                }
                            }
                            ForEach(blocks.filter { $0.day == day }) { block in
                                RoundedRectangle(cornerRadius: 5, style: .continuous)
                                    .fill(Color(hex: block.hex).opacity(theme.isDark ? 0.38 : 0.18))
                                    .overlay(alignment: .topLeading) {
                                        Text(block.name)
                                            .font(.system(size: 7.5, weight: .bold))
                                            .foregroundStyle(Color(hex: block.hex))
                                            .padding(4)
                                    }
                                    .frame(height: CGFloat(block.span) * 34 - 4)
                                    .offset(y: CGFloat(block.row) * 34 + 2)
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 170)
                    }
                }
            }
        }
        .shadow(color: theme.isDark ? .black.opacity(0.3) : .black.opacity(0.08), radius: 24, x: 0, y: 16)
    }
}

private struct PlatformsArt: View {
    let theme: AppTheme
    private let items: [(String, String, String)] = [
        ("leaf.fill", "智慧树", "19B57A"),
        ("book.closed.fill", "学习通", "2F6BFF"),
        ("play.rectangle.fill", "MOOC", "E85D4A")
    ]

    var body: some View {
        VStack(spacing: 12) {
            HStack(spacing: 10) {
                ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                    VStack(spacing: 10) {
                        Image(systemName: item.0)
                            .font(.system(size: 22, weight: .semibold))
                            .foregroundStyle(Color(hex: item.2))
                            .frame(width: 48, height: 48)
                            .background(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .fill(Color(hex: item.2).opacity(0.12))
                            )
                        Text(item.1)
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                            .foregroundStyle(theme.ink)
                        Text("已登录")
                            .font(.system(size: 8.5, weight: .medium))
                            .foregroundStyle(Color(hex: item.2))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .fill(theme.cardFill)
                            .overlay(
                                RoundedRectangle(cornerRadius: 18, style: .continuous)
                                    .stroke(theme.cardStroke, lineWidth: 1)
                            )
                    )
                }
            }
            GlassCard(theme: theme, padding: 14) {
                HStack(spacing: 12) {
                    IconBadge(symbol: "bookmark.fill", tint: Color(hex: "22A67A"), size: 38)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("高等数学 · 同步辅导")
                            .font(.system(size: 13, weight: .bold, design: .rounded))
                            .foregroundStyle(theme.ink)
                        Text("智慧树 · 上次学到第 6 章")
                            .font(.system(size: 10.5))
                            .foregroundStyle(theme.secondaryInk)
                    }
                    Spacer()
                    Image(systemName: "arrow.up.right")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(theme.accent)
                }
            }
            GlassCard(theme: theme, padding: 14) {
                HStack(spacing: 12) {
                    ProgressRing(value: 0.62, color: Color(hex: "8B5CF6"), lineWidth: 5, size: 38)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("本周学习 5.2 小时")
                            .font(.system(size: 13, weight: .bold, design: .rounded))
                            .foregroundStyle(theme.ink)
                        Text("比上周多 48 分钟")
                            .font(.system(size: 10.5))
                            .foregroundStyle(theme.secondaryInk)
                    }
                    Spacer()
                }
            }
        }
    }
}

private struct PlanArt: View {
    let theme: AppTheme
    private let stages: [(String, String, Bool)] = [
        ("诊断", "整理错题与薄弱章节", true),
        ("基础回顾", "过一遍公式与例题", true),
        ("专题突破", "高频考点专项练习", false),
        ("模拟冲刺", "限时套卷 + 复盘", false)
    ]

    var body: some View {
        GlassCard(theme: theme, padding: 18) {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("高等数学 · 期末冲刺")
                            .font(.system(size: 14, weight: .bold, design: .rounded))
                            .foregroundStyle(theme.ink)
                        Text("距考试还有 45 天")
                            .font(.system(size: 10.5))
                            .foregroundStyle(theme.secondaryInk)
                    }
                    Spacer()
                    ProgressRing(value: 0.5, color: Color(hex: "8B5CF6"), lineWidth: 5, size: 42)
                }
                VStack(spacing: 0) {
                    ForEach(Array(stages.enumerated()), id: \.offset) { index, stage in
                        HStack(alignment: .top, spacing: 12) {
                            VStack(spacing: 0) {
                                ZStack {
                                    Circle()
                                        .fill(stage.2 ? Color(hex: "8B5CF6") : theme.ink.opacity(0.12))
                                        .frame(width: 18, height: 18)
                                    if stage.2 {
                                        Image(systemName: "checkmark")
                                            .font(.system(size: 8, weight: .bold))
                                            .foregroundStyle(.white)
                                    }
                                }
                                if index < stages.count - 1 {
                                    Rectangle()
                                        .fill(theme.ink.opacity(0.10))
                                        .frame(width: 1.5, height: 26)
                                }
                            }
                            VStack(alignment: .leading, spacing: 2) {
                                Text(stage.0)
                                    .font(.system(size: 12, weight: .bold, design: .rounded))
                                    .foregroundStyle(theme.ink)
                                Text(stage.1)
                                    .font(.system(size: 10))
                                    .foregroundStyle(theme.secondaryInk)
                            }
                            Spacer()
                            Text(stage.2 ? "已完成" : "待开始")
                                .font(.system(size: 9, weight: .semibold))
                                .foregroundStyle(stage.2 ? Color(hex: "8B5CF6") : theme.secondaryInk)
                        }
                    }
                }
                HStack(spacing: 8) {
                    PillTag(text: "今日 2 项待办", color: theme.accent)
                    PillTag(text: "预计 90 分钟", color: Color(hex: "22A67A"))
                }
            }
        }
        .shadow(color: theme.isDark ? .black.opacity(0.3) : .black.opacity(0.08), radius: 24, x: 0, y: 16)
    }
}