import SwiftUI

struct TodoScreen: View {
    @EnvironmentObject private var store: AppStore

    @State private var filter: TodoFilter = .all
    @State private var showNewTodo = false
    @State private var editingTodo: TodoItem?
    @State private var showClearAlert = false

    private var visibleTodos: [TodoItem] {
        switch filter {
        case .all: return store.pendingTodos.sorted(by: sortByDue)
        case .today: return store.todayTodos.sorted(by: sortByDue)
        case .overdue: return store.overdueTodos.sorted(by: sortByDue)
        case .done: return store.completedTodos
        }
    }

    private var sections: [(String, [TodoItem])] {
        switch filter {
        case .all:
            return [
                ("已逾期", store.overdueTodos.sorted(by: sortByDue)),
                ("今天", store.pendingTodos.filter { isToday($0.dueDate) }.sorted(by: sortByDue)),
                ("接下来", upcoming),
                ("未安排日期", store.pendingTodos.filter { $0.dueDate == nil })
            ].filter { !$0.1.isEmpty }
        case .today, .overdue:
            return []
        case .done:
            return []
        }
    }

    private var upcoming: [TodoItem] {
        store.pendingTodos
            .filter { todo in
                guard let due = todo.dueDate else { return false }
                return !isToday(due) && due >= Calendar.current.startOfDay(for: Date()) && !todo.isOverdue
            }
            .sorted(by: sortByDue)
    }

    var body: some View {
        NavigationStack {
            ZStack {
                ThemeBackground(theme: store.theme, customImage: store.customBackgroundForTheme)
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 16) {
                        header
                        hero
                        filterRow
                        if visibleTodos.isEmpty {
                            EmptyState(
                                symbol: filter == .done ? "checkmark.seal" : "checklist",
                                title: emptyTitle,
                                message: emptyMessage,
                                theme: store.theme,
                                actionTitle: filter == .done ? nil : "添加待办",
                                action: filter == .done ? nil : { showNewTodo = true }
                            )
                        } else if filter == .done {
                            doneList
                        } else if filter == .today || filter == .overdue {
                            VStack(spacing: 9) {
                                ForEach(visibleTodos) { todo in
                                    todoRow(todo)
                                }
                            }
                        } else {
                            ForEach(Array(sections.enumerated()), id: \.offset) { _, section in
                                todoSection(title: section.0, items: section.1)
                            }
                        }
                        summaryFooter
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 10)
                    .padding(.bottom, 24)
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar(.hidden, for: .navigationBar)
            .sheet(isPresented: $showNewTodo) {
                TodoEditorView(todo: nil)
                    .environmentObject(store)
            }
            .sheet(item: $editingTodo) { todo in
                TodoEditorView(todo: todo)
                    .environmentObject(store)
            }
            .alert("清除已完成？", isPresented: $showClearAlert) {
                Button("清除", role: .destructive) { store.clearCompletedTodos() }
                Button("取消", role: .cancel) {}
            } message: {
                Text("已完成的待办会从列表中移除，此操作不可撤销。")
            }
        }
        .preferredColorScheme(store.theme.isDark ? .dark : .light)
    }

    private var header: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text("待办清单")
                    .font(.system(size: 26, weight: .heavy, design: .rounded))
                    .foregroundStyle(store.theme.ink)
                Text("今天也要一件一件完成")
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundStyle(store.theme.secondaryInk)
            }
            Spacer()
            Button {
                showNewTodo = true
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 38, height: 38)
                    .background(Circle().fill(store.theme.accent))
            }
            .buttonStyle(.plain)
        }
    }

    private var hero: some View {
        let todayTotal = store.todos.filter { isToday($0.dueDate) }.count
        let todayDone = store.todos.filter { isToday($0.dueDate) && $0.isDone }.count
        let ratio = todayTotal == 0 ? 0.0 : Double(todayDone) / Double(todayTotal)
        return HStack(spacing: 15) {
            ProgressRing(value: ratio, color: store.theme.accent, lineWidth: 7, size: 64)
            VStack(alignment: .leading, spacing: 4) {
                Text(todayTotal == 0 ? "今天还没有安排" : "今天完成 \(todayDone)/\(todayTotal)")
                    .font(.system(size: 16, weight: .heavy, design: .rounded))
                    .foregroundStyle(store.theme.ink)
                Text(store.overdueTodos.isEmpty ? "没有逾期任务，节奏很好。" : "有 \(store.overdueTodos.count) 项已逾期，优先处理。")
                    .font(.system(size: 10.5))
                    .foregroundStyle(store.overdueTodos.isEmpty ? store.theme.secondaryInk : Color(hex: "E05252"))
                HStack(spacing: 8) {
                    metric("\(store.pendingTodos.count)", "待完成")
                    metric("\(store.overdueTodos.count)", "逾期")
                    metric("\(store.completedTodos.count)", "已完成")
                }
                .padding(.top, 2)
            }
            Spacer(minLength: 0)
        }
        .padding(15)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [store.theme.accent.opacity(store.theme.isDark ? 0.24 : 0.13), store.theme.cardFill],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .stroke(store.theme.accent.opacity(0.16), lineWidth: 1)
                )
        )
    }

    private func metric(_ value: String, _ label: String) -> some View {
        HStack(spacing: 3) {
            Text(value)
                .font(.system(size: 11, weight: .bold, design: .rounded))
                .foregroundStyle(store.theme.ink)
            Text(label)
                .font(.system(size: 9))
                .foregroundStyle(store.theme.secondaryInk)
        }
    }

    private var filterRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 7) {
                ForEach(TodoFilter.allCases) { item in
                    Chip(text: item.title, isSelected: filter == item, theme: store.theme) {
                        withAnimation(.easeInOut(duration: 0.18)) { filter = item }
                    }
                }
            }
            .padding(.vertical, 2)
        }
    }

    private func todoSection(title: String, items: [TodoItem]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Text(title)
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundStyle(store.theme.ink)
                Text("\(items.count)")
                    .font(.system(size: 9.5, weight: .bold, design: .rounded))
                    .foregroundStyle(store.theme.secondaryInk)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Capsule().fill(store.theme.fieldFill))
                Spacer()
            }
            VStack(spacing: 8) {
                ForEach(items) { todo in
                    todoRow(todo)
                }
            }
        }
    }

    private func todoRow(_ todo: TodoItem) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Button {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                    store.toggleTodo(todo)
                }
            } label: {
                Image(systemName: todo.isDone ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 20, weight: .medium))
                    .foregroundStyle(todo.isDone ? Color(hex: "22A67A") : Color(hex: todo.priority.tintHex).opacity(0.75))
                    .padding(.top, 1)
            }
            .buttonStyle(.plain)

            Button {
                editingTodo = todo
            } label: {
                VStack(alignment: .leading, spacing: 4) {
                    Text(todo.title)
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .foregroundStyle(todo.isDone ? store.theme.secondaryInk : store.theme.ink)
                        .strikethrough(todo.isDone, color: store.theme.secondaryInk)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)

                    HStack(spacing: 5) {
                        if !todo.courseName.isEmpty {
                            Text(todo.courseName)
                                .font(.system(size: 8.5, weight: .semibold))
                                .foregroundStyle(store.theme.accent)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Capsule().fill(store.theme.accent.opacity(0.10)))
                        }
                        if let stage = todo.stageTitle {
                            Text(stage)
                                .font(.system(size: 8.5, weight: .medium))
                                .foregroundStyle(Color(hex: "22A67A"))
                        }
                        if let due = todo.dueDate {
                            Label(dueText(due), systemImage: "clock")
                                .font(.system(size: 8.5, weight: todo.isOverdue ? .semibold : .regular))
                                .foregroundStyle(todo.isOverdue ? Color(hex: "E05252") : store.theme.secondaryInk)
                        }
                        if todo.estimatedMinutes > 0 {
                            Text("\(todo.estimatedMinutes) 分钟")
                                .font(.system(size: 8.5))
                                .foregroundStyle(store.theme.secondaryInk)
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            Menu {
                Button {
                    editingTodo = todo
                } label: {
                    Label("编辑", systemImage: "pencil")
                }
                Button {
                    store.toggleTodo(todo)
                } label: {
                    Label(todo.isDone ? "标记为未完成" : "标记为完成", systemImage: todo.isDone ? "arrow.uturn.backward" : "checkmark")
                }
                Divider()
                Button(role: .destructive) {
                    store.deleteTodo(todo)
                } label: {
                    Label("删除", systemImage: "trash")
                }
            } label: {
                Image(systemName: "ellipsis")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(store.theme.secondaryInk)
                    .frame(width: 24, height: 28)
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(store.theme.cardFill)
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .stroke(todo.isOverdue ? Color(hex: "E05252").opacity(0.22) : store.theme.cardStroke, lineWidth: 1)
                )
        )
        .opacity(todo.isDone ? 0.75 : 1)
        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
            Button(role: .destructive) {
                store.deleteTodo(todo)
            } label: {
                Label("删除", systemImage: "trash")
            }
        }
    }

    private var doneList: some View {
        VStack(spacing: 9) {
            ForEach(visibleTodos) { todo in
                todoRow(todo)
            }
            if !store.completedTodos.isEmpty {
                Button {
                    showClearAlert = true
                } label: {
                    Text("清除全部已完成")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(Color(hex: "E05252"))
                        .padding(.vertical, 9)
                        .frame(maxWidth: .infinity)
                        .background(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(Color(hex: "E05252").opacity(0.08))
                        )
                }
                .buttonStyle(.plain)
                .padding(.top, 3)
            }
        }
    }

    private var summaryFooter: some View {
        HStack(spacing: 7) {
            Image(systemName: "lightbulb")
                .font(.system(size: 10, weight: .semibold))
            Text("小提示：在「学习」里制定复习路线，会自动把 4 个阶段加入这里。")
                .font(.system(size: 9.5))
                .lineSpacing(2)
        }
        .foregroundStyle(store.theme.secondaryInk)
        .padding(.horizontal, 3)
        .padding(.top, 2)
    }

    private var emptyTitle: String {
        switch filter {
        case .all: return "待办清空了"
        case .today: return "今天没有任务"
        case .overdue: return "没有逾期任务"
        case .done: return "还没有完成记录"
        }
    }

    private var emptyMessage: String {
        switch filter {
        case .all: return "添加作业、考试复习或生活琐事，完成后勾选即可。"
        case .today: return "给自己留一点缓冲，或者提前开始明天的任务。"
        case .overdue: return "节奏保持得不错，继续按计划推进。"
        case .done: return "完成任务后会出现在这里。"
        }
    }

    private func sortByDue(_ lhs: TodoItem, _ rhs: TodoItem) -> Bool {
        let left = lhs.dueDate ?? Date.distantFuture
        let right = rhs.dueDate ?? Date.distantFuture
        if left == right { return lhs.priority.rawValue > rhs.priority.rawValue }
        return left < right
    }

    private func isToday(_ date: Date?) -> Bool {
        guard let date else { return false }
        return Calendar.current.isDateInToday(date)
    }

    private func dueText(_ date: Date) -> String {
        let calendar = Calendar.current
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        if calendar.isDateInToday(date) {
            formatter.dateFormat = "今天 HH:mm"
        } else if calendar.isDateInTomorrow(date) {
            formatter.dateFormat = "明天 HH:mm"
        } else if calendar.isDateInYesterday(date) {
            formatter.dateFormat = "昨天 HH:mm"
        } else {
            formatter.dateFormat = "M/d HH:mm"
        }
        return formatter.string(from: date)
    }
}

enum TodoFilter: String, CaseIterable, Identifiable {
    case all
    case today
    case overdue
    case done

    var id: String { rawValue }

    var title: String {
        switch self {
        case .all: return "全部"
        case .today: return "今天"
        case .overdue: return "逾期"
        case .done: return "已完成"
        }
    }
}

// MARK: - Editor

struct TodoEditorView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    private let original: TodoItem?
    @State private var title: String
    @State private var detail: String
    @State private var hasDueDate: Bool
    @State private var dueDate: Date
    @State private var priority: TodoPriority
    @State private var courseName: String
    @State private var estimatedMinutes: Int

    init(todo: TodoItem?) {
        original = todo
        _title = State(initialValue: todo?.title ?? "")
        _detail = State(initialValue: todo?.detail ?? "")
        _hasDueDate = State(initialValue: todo?.dueDate != nil || todo == nil)
        _dueDate = State(initialValue: todo?.dueDate ?? Calendar.current.date(bySettingHour: 21, minute: 0, second: 0, of: Date()) ?? Date())
        _priority = State(initialValue: todo?.priority ?? .normal)
        _courseName = State(initialValue: todo?.courseName ?? "")
        _estimatedMinutes = State(initialValue: todo?.estimatedMinutes ?? 30)
    }

    private var isNew: Bool { original == nil }

    var body: some View {
        NavigationStack {
            ZStack {
                ThemeBackground(theme: store.theme, customImage: nil)
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 14) {
                        GlassCard(theme: store.theme) {
                            VStack(alignment: .leading, spacing: 13) {
                                ThemedField(title: "要做什么", placeholder: "例：完成高数第 5 章习题", text: $title, theme: store.theme)
                                ThemedTextEditor(title: "详细说明", placeholder: "可选的补充信息…", text: $detail, theme: store.theme, minHeight: 72)

                                Toggle(isOn: $hasDueDate) {
                                    Text("设置截止时间")
                                        .font(.system(size: 12.5, weight: .semibold, design: .rounded))
                                        .foregroundStyle(store.theme.ink)
                                }
                                .tint(store.theme.accent)

                                if hasDueDate {
                                    DatePicker("截止时间", selection: $dueDate, displayedComponents: [.date, .hourAndMinute])
                                        .font(.system(size: 12.5))
                                        .datePickerStyle(.compact)
                                        .tint(store.theme.accent)
                                }

                                VStack(alignment: .leading, spacing: 7) {
                                    Text("优先级")
                                        .font(.system(size: 10, weight: .semibold))
                                        .foregroundStyle(store.theme.secondaryInk)
                                    HStack(spacing: 7) {
                                        ForEach(TodoPriority.allCases) { item in
                                            Button {
                                                priority = item
                                            } label: {
                                                HStack(spacing: 4) {
                                                    Circle()
                                                        .fill(Color(hex: item.tintHex))
                                                        .frame(width: 6, height: 6)
                                                    Text(item.name)
                                                        .font(.system(size: 11, weight: .semibold))
                                                }
                                                .foregroundStyle(priority == item ? .white : store.theme.ink)
                                                .frame(maxWidth: .infinity)
                                                .padding(.vertical, 8)
                                                .background(
                                                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                                                        .fill(priority == item ? Color(hex: item.tintHex) : store.theme.fieldFill)
                                                )
                                            }
                                            .buttonStyle(.plain)
                                        }
                                    }
                                }

                                ThemedField(title: "关联课程", placeholder: "可选", text: $courseName, theme: store.theme)

                                if !store.courseNames.isEmpty {
                                    ScrollView(.horizontal, showsIndicators: false) {
                                        HStack(spacing: 6) {
                                            ForEach(store.courseNames.prefix(8), id: \.self) { name in
                                                Button {
                                                    courseName = name
                                                } label: {
                                                    Text(name)
                                                        .font(.system(size: 9, weight: .medium))
                                                        .foregroundStyle(courseName == name ? .white : store.theme.ink.opacity(0.75))
                                                        .padding(.horizontal, 8)
                                                        .padding(.vertical, 4)
                                                        .background(Capsule().fill(courseName == name ? store.theme.accent : store.theme.fieldFill))
                                                }
                                                .buttonStyle(.plain)
                                            }
                                        }
                                    }
                                }

                                Stepper(value: $estimatedMinutes, in: 5...480, step: 5) {
                                    HStack {
                                        Text("预计用时")
                                            .font(.system(size: 12, weight: .semibold, design: .rounded))
                                            .foregroundStyle(store.theme.ink)
                                        Spacer()
                                        Text("\(estimatedMinutes) 分钟")
                                            .font(.system(size: 11, weight: .medium))
                                            .foregroundStyle(store.theme.secondaryInk)
                                    }
                                }
                            }
                        }

                        Button {
                            save()
                        } label: {
                            Text(isNew ? "添加待办" : "保存修改")
                        }
                        .buttonStyle(PrimaryButtonStyle(accent: store.theme.accent))
                        .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty)
                        .opacity(title.trimmingCharacters(in: .whitespaces).isEmpty ? 0.55 : 1)
                    }
                    .padding(16)
                    .padding(.bottom, 20)
                }
            }
            .navigationTitle(isNew ? "新建待办" : "编辑待办")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("保存") { save() }
                        .fontWeight(.semibold)
                }
            }
        }
        .preferredColorScheme(store.theme.isDark ? .dark : .light)
    }

    private func save() {
        let clean = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return }
        let due = hasDueDate ? dueDate : nil
        if var todo = original {
            todo.title = clean
            todo.detail = detail.trimmingCharacters(in: .whitespacesAndNewlines)
            todo.dueDate = due
            todo.priority = priority
            todo.courseName = courseName.trimmingCharacters(in: .whitespacesAndNewlines)
            todo.estimatedMinutes = estimatedMinutes
            store.updateTodo(todo)
        } else {
            store.addTodo(TodoItem(
                title: clean,
                detail: detail.trimmingCharacters(in: .whitespacesAndNewlines),
                dueDate: due,
                priority: priority,
                courseName: courseName.trimmingCharacters(in: .whitespacesAndNewlines),
                estimatedMinutes: estimatedMinutes
            ))
        }
        dismiss()
    }
}
