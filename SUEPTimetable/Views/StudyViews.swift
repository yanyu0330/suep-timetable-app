import SwiftUI

struct PlanGeneratorSheet: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    @State private var courseName = ""
    @State private var title = ""
    @State private var examDate = Date().addingTimeInterval(21 * 24 * 3600)

    private var canGenerate: Bool {
        !courseName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        NavigationStack {
            ZStack {
                ThemeBackground(theme: store.theme, customImage: nil)
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 15) {
                        intro
                        formCard
                        stagesPreview
                        Button {
                            generate()
                        } label: {
                            Text("生成复习路线")
                        }
                        .buttonStyle(PrimaryButtonStyle(accent: store.theme.accent))
                        .disabled(!canGenerate)
                        .opacity(canGenerate ? 1 : 0.55)
                    }
                    .padding(16)
                    .padding(.bottom, 20)
                }
            }
            .navigationTitle("制定复习路线")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("取消") { dismiss() }
                }
            }
        }
        .preferredColorScheme(store.theme.isDark ? .dark : .light)
    }

    private var intro: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("把大目标拆成每天能完成的小步")
                .font(.system(size: 20, weight: .heavy, design: .rounded))
                .foregroundStyle(store.theme.ink)
            Text("根据考试日期自动均分为 4 个阶段，并生成 4 条可勾选的待办任务。")
                .font(.system(size: 11.5))
                .foregroundStyle(store.theme.secondaryInk)
                .lineSpacing(3)
        }
    }

    private var formCard: some View {
        GlassCard(theme: store.theme) {
            VStack(alignment: .leading, spacing: 13) {
                ThemedField(title: "复习课程", placeholder: "例：高等数学 A(上)", text: $courseName, theme: store.theme)

                if !store.courseNames.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(store.courseNames.prefix(10), id: \.self) { name in
                                Button {
                                    courseName = name
                                } label: {
                                    Text(name)
                                        .font(.system(size: 9.5, weight: .semibold))
                                        .foregroundStyle(courseName == name ? .white : store.theme.ink.opacity(0.8))
                                        .padding(.horizontal, 9)
                                        .padding(.vertical, 5)
                                        .background(
                                            Capsule().fill(courseName == name ? store.theme.accent : store.theme.fieldFill)
                                        )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }

                ThemedField(title: "路线名称（可选）", placeholder: "默认使用「课程 · 复习路线」", text: $title, theme: store.theme)

                VStack(alignment: .leading, spacing: 6) {
                    Text("考试日期")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(store.theme.secondaryInk)
                    DatePicker("", selection: $examDate, displayedComponents: .date)
                        .labelsHidden()
                        .datePickerStyle(.compact)
                        .tint(store.theme.accent)
                }
            }
        }
    }

    private var stagesPreview: some View {
        GlassCard(theme: store.theme) {
            VStack(alignment: .leading, spacing: 11) {
                Text("将自动生成")
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundStyle(store.theme.ink)
                ForEach(Array(StudyPlanTemplate.stages.enumerated()), id: \.offset) { index, stage in
                    HStack(spacing: 10) {
                        Image(systemName: stage.1)
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(store.theme.accent)
                            .frame(width: 27, height: 27)
                            .background(Circle().fill(store.theme.accent.opacity(0.11)))
                        VStack(alignment: .leading, spacing: 2) {
                            Text(stage.0)
                                .font(.system(size: 11.5, weight: .bold, design: .rounded))
                                .foregroundStyle(store.theme.ink)
                            Text(stage.2)
                                .font(.system(size: 9.5))
                                .foregroundStyle(store.theme.secondaryInk)
                                .lineLimit(2)
                        }
                        Spacer()
                        Text("第 \(index + 1) 阶段")
                            .font(.system(size: 8.5, weight: .medium))
                            .foregroundStyle(store.theme.secondaryInk)
                    }
                }
                Text("每个阶段结束时会生成一条待办，截止时间为当天 21:00。")
                    .font(.system(size: 9))
                    .foregroundStyle(store.theme.secondaryInk)
            }
        }
    }

    private func generate() {
        let clean = courseName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return }
        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        _ = store.generatePlan(courseName: clean, examDate: examDate, title: cleanTitle.isEmpty ? nil : cleanTitle)
        dismiss()
    }
}

enum StudyPlanTemplate {
    static let stages: [(String, String, String)] = [
        ("诊断", "stethoscope", "用一套真题定位薄弱章节，整理错题清单。"),
        ("基础回顾", "books.vertical.fill", "按章节过一遍核心概念、公式与典型例题。"),
        ("专题突破", "target", "针对高频考点做专题练习，每个专题至少 20 题。"),
        ("模拟冲刺", "flag.checkered", "隔天一套模拟卷，严格计时并复盘。")
    ]
}

// MARK: - Plan detail

struct PlanDetailView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    let plan: StudyPlan
    @State private var showDeleteAlert = false

    private var current: StudyPlan {
        store.plans.first { $0.id == plan.id } ?? plan
    }

    private var tasks: [TodoItem] {
        store.tasks(for: current)
    }

    private var completed: Int {
        tasks.filter(\.isDone).count
    }

    private var progress: Double {
        tasks.isEmpty ? 0 : Double(completed) / Double(tasks.count)
    }

    private var daysLeft: Int {
        Calendar.current.dateComponents([.day], from: Calendar.current.startOfDay(for: Date()), to: Calendar.current.startOfDay(for: current.examDate)).day ?? 0
    }

    var body: some View {
        ZStack {
            ThemeBackground(theme: store.theme, customImage: store.customBackgroundForTheme)
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 15) {
                    hero
                    ForEach(Array(current.stages.enumerated()), id: \.element.id) { index, stage in
                        stageCard(stage, index: index)
                    }
                    Button {
                        showDeleteAlert = true
                    } label: {
                        Text("删除这条复习路线")
                            .font(.system(size: 12.5, weight: .semibold))
                            .foregroundStyle(Color(hex: "E05252"))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .fill(Color(hex: "E05252").opacity(0.10))
                            )
                    }
                    .buttonStyle(.plain)
                }
                .padding(16)
                .padding(.bottom, 24)
            }
        }
        .navigationTitle("复习路线")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.hidden, for: .navigationBar)
        .alert("删除这条复习路线？", isPresented: $showDeleteAlert) {
            Button("删除", role: .destructive) {
                store.deletePlan(current)
                dismiss()
            }
            Button("取消", role: .cancel) {}
        } message: {
            Text("路线下的 4 条待办也会一并删除。")
        }
    }

    private var hero: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(current.title)
                        .font(.system(size: 22, weight: .heavy, design: .rounded))
                        .foregroundStyle(store.theme.ink)
                    Text("\(current.courseName) · 考试 \(dateText(current.examDate))")
                        .font(.system(size: 11))
                        .foregroundStyle(store.theme.secondaryInk)
                }
                Spacer()
                VStack(spacing: 1) {
                    Text(daysLeft >= 0 ? "\(daysLeft)" : "0")
                        .font(.system(size: 26, weight: .heavy, design: .rounded))
                        .foregroundStyle(daysLeft <= 7 ? Color(hex: "E05252") : store.theme.accent)
                    Text("天后考试")
                        .font(.system(size: 8.5, weight: .medium))
                        .foregroundStyle(store.theme.secondaryInk)
                }
            }

            HStack(spacing: 10) {
                ProgressRing(value: progress, color: store.theme.accent, lineWidth: 5, size: 48)
                VStack(alignment: .leading, spacing: 3) {
                    Text("已完成 \(completed)/\(tasks.count) 项")
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(store.theme.ink)
                    Text(progress >= 1 ? "全部完成，去考试吧。" : "按阶段推进，不要把所有任务留到最后。")
                        .font(.system(size: 9.5))
                        .foregroundStyle(store.theme.secondaryInk)
                }
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 23, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [store.theme.accent.opacity(store.theme.isDark ? 0.26 : 0.14), store.theme.cardFill],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 23, style: .continuous)
                        .stroke(store.theme.accent.opacity(0.20), lineWidth: 1)
                )
        )
    }

    private func stageCard(_ stage: StudyStage, index: Int) -> some View {
        let stageTasks = tasks.filter { $0.stageTitle == stage.title }
        let done = stageTasks.filter(\.isDone).count
        return HStack(alignment: .top, spacing: 11) {
            VStack(spacing: 0) {
                ZStack {
                    Circle()
                        .fill(done == stageTasks.count && !stageTasks.isEmpty ? Color(hex: "22A67A") : store.theme.accent)
                        .frame(width: 27, height: 27)
                    if done == stageTasks.count && !stageTasks.isEmpty {
                        Image(systemName: "checkmark")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(.white)
                    } else {
                        Text("\(index + 1)")
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                    }
                }
                Rectangle()
                    .fill(store.theme.ink.opacity(0.10))
                    .frame(width: 2)
                    .frame(maxHeight: .infinity)
            }
            .frame(width: 27)

            VStack(alignment: .leading, spacing: 9) {
                HStack(spacing: 6) {
                    Image(systemName: stage.symbol)
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(store.theme.accent)
                    Text(stage.title)
                        .font(.system(size: 13.5, weight: .bold, design: .rounded))
                        .foregroundStyle(store.theme.ink)
                    Spacer()
                    Text("\(dateText(stage.startDate)) - \(dateText(stage.endDate))")
                        .font(.system(size: 8.5))
                        .foregroundStyle(store.theme.secondaryInk)
                }
                Text(stage.detail)
                    .font(.system(size: 10.5))
                    .foregroundStyle(store.theme.secondaryInk)
                    .lineSpacing(2)

                ForEach(stageTasks) { task in
                    Button {
                        withAnimation(.easeInOut(duration: 0.18)) {
                            store.toggleTodo(task)
                        }
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: task.isDone ? "checkmark.circle.fill" : "circle")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(task.isDone ? Color(hex: "22A67A") : store.theme.secondaryInk)
                            Text(task.title)
                                .font(.system(size: 10.5, weight: .medium))
                                .foregroundStyle(task.isDone ? store.theme.secondaryInk : store.theme.ink)
                                .strikethrough(task.isDone, color: store.theme.secondaryInk)
                                .lineLimit(1)
                            Spacer()
                            if let due = task.dueDate {
                                Text(dateText(due))
                                    .font(.system(size: 8.5))
                                    .foregroundStyle(task.isOverdue ? Color(hex: "E05252") : store.theme.secondaryInk)
                            }
                        }
                        .padding(.horizontal, 9)
                        .padding(.vertical, 7)
                        .background(
                            RoundedRectangle(cornerRadius: 9, style: .continuous)
                                .fill(store.theme.fieldFill)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(12)
            .background(
                RoundedRectangle(cornerRadius: 17, style: .continuous)
                    .fill(store.theme.cardFill)
                    .overlay(
                        RoundedRectangle(cornerRadius: 17, style: .continuous)
                            .stroke(store.theme.cardStroke, lineWidth: 1)
                    )
            )
            .padding(.bottom, 4)
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    private func dateText(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "M/d"
        return formatter.string(from: date)
    }
}
