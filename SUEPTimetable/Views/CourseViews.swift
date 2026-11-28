import SwiftUI

// MARK: - Detail

struct CourseDetailView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss
    @State private var course: Course
    @State private var showEditor = false
    @State private var showDeleteAlert = false

    init(course: Course) {
        _course = State(initialValue: course)
    }

    private var color: Color { Color(hex: course.colorHex) }

    var body: some View {
        NavigationStack {
            ZStack {
                ThemeBackground(theme: store.theme, customImage: nil)
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 14) {
                        hero
                        infoGrid
                        weekCard
                        if !course.notes.isEmpty {
                            notesCard
                        }
                        otherSessions
                        actions
                    }
                    .padding(16)
                    .padding(.bottom, 24)
                }
            }
            .navigationTitle("课程详情")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("关闭") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showEditor = true
                    } label: {
                        Text("编辑")
                            .font(.system(size: 13, weight: .semibold))
                    }
                }
            }
            .sheet(isPresented: $showEditor) {
                CourseEditorView(course: course) { updated in
                    course = updated
                }
                .environmentObject(store)
            }
            .alert("删除这门课程？", isPresented: $showDeleteAlert) {
                Button("删除", role: .destructive) {
                    store.deleteCourse(course)
                    dismiss()
                }
                Button("取消", role: .cancel) {}
            } message: {
                Text("删除后不可恢复，但不会影响其他课程。")
            }
        }
        .preferredColorScheme(store.theme.isDark ? .dark : .light)
    }

    private var hero: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                IconBadge(symbol: "book.closed.fill", tint: color, size: 44)
                Spacer()
                PillTag(text: course.weeksText, color: color)
            }
            Text(course.name)
                .font(.system(size: 26, weight: .heavy, design: .rounded))
                .foregroundStyle(store.theme.ink)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 12) {
                Label(course.fullTimeText, systemImage: "clock.fill")
                if !course.classroom.isEmpty {
                    Label(course.classroom, systemImage: "mappin.and.ellipse")
                }
            }
            .font(.system(size: 11.5, weight: .medium))
            .foregroundStyle(store.theme.secondaryInk)
            .lineLimit(1)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [color.opacity(store.theme.isDark ? 0.28 : 0.16), store.theme.cardFill],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .stroke(color.opacity(0.22), lineWidth: 1)
                )
        )
    }

    private var infoGrid: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
            infoTile(title: "教师", value: course.teacher.isEmpty ? "待补充" : course.teacher, symbol: "person.fill", tint: Color(hex: "2F6BFF"))
            infoTile(title: "教室", value: course.classroom.isEmpty ? "待补充" : course.classroom, symbol: "mappin.circle.fill", tint: Color(hex: "FF7A59"))
            infoTile(title: "学分", value: course.credits > 0 ? String(format: "%.1f", course.credits) : "—", symbol: "rosette", tint: Color(hex: "22A67A"))
            infoTile(title: "考试", value: examText, symbol: "calendar.badge.clock", tint: Color(hex: "8B5CF6"))
        }
    }

    private var examText: String {
        guard let examDate = course.examDate else { return "未设置" }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "M月d日"
        return formatter.string(from: examDate)
    }

    private func infoTile(title: String, value: String, symbol: String, tint: Color) -> some View {
        GlassCard(theme: store.theme, padding: 13) {
            HStack(spacing: 9) {
                Image(systemName: symbol)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(tint)
                    .frame(width: 26, height: 26)
                    .background(Circle().fill(tint.opacity(0.12)))
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 9.5, weight: .medium))
                        .foregroundStyle(store.theme.secondaryInk)
                    Text(value)
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .foregroundStyle(store.theme.ink)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                }
                Spacer(minLength: 0)
            }
        }
    }

    private var weekCard: some View {
        GlassCard(theme: store.theme) {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("上课周次")
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .foregroundStyle(store.theme.ink)
                    Spacer()
                    Text("共 \(course.weeks.count) 周")
                        .font(.system(size: 10))
                        .foregroundStyle(store.theme.secondaryInk)
                }
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 5), count: 10), spacing: 5) {
                    ForEach(1...max(1, store.settings.totalWeeks), id: \.self) { value in
                        Text("\(value)")
                            .font(.system(size: 9, weight: .semibold, design: .rounded))
                            .foregroundStyle(course.weeks.contains(value) ? .white : store.theme.secondaryInk)
                            .frame(maxWidth: .infinity)
                            .frame(height: 25)
                            .background(
                                RoundedRectangle(cornerRadius: 7, style: .continuous)
                                    .fill(course.weeks.contains(value) ? color : store.theme.fieldFill)
                            )
                    }
                }
            }
        }
    }

    private var notesCard: some View {
        GlassCard(theme: store.theme) {
            VStack(alignment: .leading, spacing: 7) {
                Text("课程笔记")
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundStyle(store.theme.ink)
                Text(course.notes)
                    .font(.system(size: 12.5))
                    .foregroundStyle(store.theme.secondaryInk)
                    .lineSpacing(4)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    @ViewBuilder
    private var otherSessions: some View {
        let others = store.courses.filter { $0.name == course.name && $0.id != course.id }
        if !others.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                SectionTitle(title: "其他时段", theme: store.theme)
                ForEach(others) { item in
                    HStack(spacing: 10) {
                        RoundedRectangle(cornerRadius: 2)
                            .fill(Color(hex: item.colorHex))
                            .frame(width: 4, height: 32)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(item.fullTimeText)
                                .font(.system(size: 12, weight: .semibold, design: .rounded))
                                .foregroundStyle(store.theme.ink)
                            Text([item.classroom, item.teacher].filter { !$0.isEmpty }.joined(separator: " · "))
                                .font(.system(size: 10.5))
                                .foregroundStyle(store.theme.secondaryInk)
                        }
                        Spacer()
                        Text(item.weeksText)
                            .font(.system(size: 9.5))
                            .foregroundStyle(store.theme.secondaryInk)
                    }
                    .padding(11)
                    .background(
                        RoundedRectangle(cornerRadius: 15, style: .continuous)
                            .fill(store.theme.cardFill)
                    )
                }
            }
        }
    }

    private var actions: some View {
        VStack(spacing: 10) {
            Button {
                showEditor = true
            } label: {
                Label("编辑课程详情", systemImage: "slider.horizontal.3")
            }
            .buttonStyle(PrimaryButtonStyle(accent: store.theme.accent))

            Button {
                showDeleteAlert = true
            } label: {
                Text("删除课程")
                    .font(.system(size: 13, weight: .semibold))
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
        .padding(.top, 4)
    }
}

// MARK: - Editor

struct CourseEditorView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    private let original: Course?
    private let onSave: ((Course) -> Void)?
    private let isNew: Bool

    @State private var draft: Course
    @State private var showConflictAlert = false
    @State private var conflictMessage = ""

    init(course: Course?, onSave: ((Course) -> Void)? = nil) {
        self.original = course
        self.onSave = onSave
        self.isNew = course == nil
        _draft = State(initialValue: course ?? Course(
            name: "",
            weekday: 1,
            startPeriod: 1,
            endPeriod: 2,
            weeks: Array(1...20)
        ))
    }

    private var totalWeeks: Int { max(1, store.settings.totalWeeks) }

    private var trimmedName: String {
        draft.name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        NavigationStack {
            ZStack {
                ThemeBackground(theme: store.theme, customImage: nil)
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 14) {
                        basicCard
                        timeCard
                        detailCard
                        Button {
                            save()
                        } label: {
                            Text(isNew ? "添加课程" : "保存修改")
                        }
                        .buttonStyle(PrimaryButtonStyle(accent: store.theme.accent))
                        .disabled(trimmedName.isEmpty)
                        .opacity(trimmedName.isEmpty ? 0.55 : 1)
                        .padding(.top, 2)
                    }
                    .padding(16)
                    .padding(.bottom, 28)
                }
            }
            .navigationTitle(isNew ? "添加课程" : "编辑课程")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("保存") { save() }
                        .fontWeight(.semibold)
                        .disabled(trimmedName.isEmpty)
                }
            }
            .alert("时间冲突", isPresented: $showConflictAlert) {
                Button("仍然保存") { commit() }
                Button("返回修改", role: .cancel) {}
            } message: {
                Text(conflictMessage)
            }
            .onAppear {
                if isNew {
                    draft.weeks = Array(1...totalWeeks)
                }
            }
        }
        .preferredColorScheme(store.theme.isDark ? .dark : .light)
    }

    private var basicCard: some View {
        GlassCard(theme: store.theme) {
            VStack(alignment: .leading, spacing: 13) {
                cardTitle("基本信息", symbol: "square.and.pencil")
                ThemedField(title: "课程名称", placeholder: "例：高等数学 A(上)", text: $draft.name, theme: store.theme)
                ThemedField(title: "教师姓名", placeholder: "例：张明", text: $draft.teacher, theme: store.theme)
                ThemedField(title: "上课教室", placeholder: "例：一教 A101", text: $draft.classroom, theme: store.theme)
                FieldRow(title: "学分", theme: store.theme) {
                    HStack(spacing: 8) {
                        TextField("0", value: $draft.credits, format: .number)
                            .keyboardType(.decimalPad)
                            .font(.system(size: 15, weight: .medium))
                            .foregroundStyle(store.theme.ink)
                        Text("学分")
                            .font(.system(size: 10))
                            .foregroundStyle(store.theme.secondaryInk)
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 12)
                    .background(
                        RoundedRectangle(cornerRadius: 13, style: .continuous)
                            .fill(store.theme.fieldFill)
                            .overlay(
                                RoundedRectangle(cornerRadius: 13, style: .continuous)
                                    .stroke(store.theme.cardStroke, lineWidth: 1)
                            )
                    )
                }
            }
        }
    }

    private var timeCard: some View {
        GlassCard(theme: store.theme) {
            VStack(alignment: .leading, spacing: 13) {
                cardTitle("上课时间", symbol: "clock")
                FieldRow(title: "星期", theme: store.theme) {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 5), count: 7), spacing: 5) {
                        ForEach(1...7, id: \.self) { day in
                            let selected = draft.weekday == day
                            Button {
                                draft.weekday = day
                            } label: {
                                Text(["一", "二", "三", "四", "五", "六", "日"][day - 1])
                                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                                    .foregroundStyle(selected ? .white : store.theme.ink)
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 36)
                                    .background(
                                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                                            .fill(selected ? store.theme.accent : store.theme.fieldFill)
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                HStack(spacing: 9) {
                    periodMenu(title: "开始", value: $draft.startPeriod, isStart: true)
                    Image(systemName: "arrow.right")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(store.theme.secondaryInk)
                    periodMenu(title: "结束", value: $draft.endPeriod, isStart: false)
                }

                Divider().overlay(store.theme.ink.opacity(0.08))

                HStack {
                    Text("周次")
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .foregroundStyle(store.theme.secondaryInk)
                    Spacer()
                    Text("已选 \(draft.weeks.count) 周")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(store.theme.accent)
                }

                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 5), count: 7), spacing: 6) {
                    ForEach(1...totalWeeks, id: \.self) { value in
                        let selected = draft.weeks.contains(value)
                        Button {
                            toggleWeek(value)
                        } label: {
                            Text("\(value)")
                                .font(.system(size: 11, weight: .semibold, design: .rounded))
                                .foregroundStyle(selected ? .white : store.theme.secondaryInk)
                                .frame(maxWidth: .infinity)
                                .frame(height: 30)
                                .background(
                                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                                        .fill(selected ? store.theme.accent : store.theme.fieldFill)
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }

                HStack(spacing: 7) {
                    quickWeek("全选") { draft.weeks = Array(1...totalWeeks) }
                    quickWeek("单周") { draft.weeks = Array(stride(from: 1, through: totalWeeks, by: 2)) }
                    quickWeek("双周") { draft.weeks = Array(stride(from: 2, through: totalWeeks, by: 2)) }
                    quickWeek("清空") { draft.weeks = [] }
                }
            }
        }
    }

    private func quickWeek(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 10.5, weight: .semibold))
                .foregroundStyle(store.theme.ink.opacity(0.8))
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(Capsule().fill(store.theme.fieldFill))
        }
        .buttonStyle(.plain)
    }

    private func periodMenu(title: String, value: Binding<Int>, isStart: Bool) -> some View {
        Menu {
            ForEach(ClassPeriod.all) { period in
                Button("第\(period.id)节 · \(period.timeRange)") {
                    if isStart {
                        value.wrappedValue = period.id
                        if draft.endPeriod < period.id { draft.endPeriod = min(13, period.id + 1) }
                    } else {
                        value.wrappedValue = period.id
                        if draft.startPeriod > period.id { draft.startPeriod = max(1, period.id - 1) }
                    }
                }
            }
        } label: {
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.system(size: 9.5, weight: .medium))
                    .foregroundStyle(store.theme.secondaryInk)
                HStack(spacing: 4) {
                    Text("第\(value.wrappedValue)节")
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .foregroundStyle(store.theme.ink)
                    Image(systemName: "chevron.down")
                        .font(.system(size: 8, weight: .bold))
                        .foregroundStyle(store.theme.secondaryInk)
                }
                if let period = ClassPeriod.at(value.wrappedValue) {
                    Text(period.timeRange)
                        .font(.system(size: 9))
                        .foregroundStyle(store.theme.secondaryInk)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(store.theme.fieldFill)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .stroke(store.theme.cardStroke, lineWidth: 1)
                    )
            )
        }
    }

    private var detailCard: some View {
        GlassCard(theme: store.theme) {
            VStack(alignment: .leading, spacing: 13) {
                cardTitle("更多详情", symbol: "slider.horizontal.3")

                Toggle(isOn: Binding(
                    get: { draft.examDate != nil },
                    set: { enabled in draft.examDate = enabled ? Date() : nil }
                )) {
                    Text("设置考试日期")
                        .font(.system(size: 12.5, weight: .semibold, design: .rounded))
                        .foregroundStyle(store.theme.ink)
                }
                .tint(store.theme.accent)

                if draft.examDate != nil {
                    DatePicker(
                        "考试日期",
                        selection: Binding(
                            get: { draft.examDate ?? Date() },
                            set: { draft.examDate = $0 }
                        ),
                        displayedComponents: .date
                    )
                    .font(.system(size: 12.5))
                    .datePickerStyle(.compact)
                    .tint(store.theme.accent)
                }

                FieldRow(title: "课程颜色", theme: store.theme) {
                    HStack(spacing: 9) {
                        ForEach(CoursePalette.colors, id: \.self) { hex in
                            let selected = draft.colorHex == hex
                            Button {
                                draft.colorHex = hex
                            } label: {
                                Circle()
                                    .fill(Color(hex: hex))
                                    .frame(width: 27, height: 27)
                                    .overlay(
                                        Circle()
                                            .stroke(Color.white, lineWidth: selected ? 2 : 0)
                                    )
                                    .overlay(
                                        Circle()
                                            .stroke(Color(hex: hex).opacity(0.4), lineWidth: selected ? 1 : 0)
                                            .padding(-3)
                                    )
                                    .overlay {
                                        if selected {
                                            Image(systemName: "checkmark")
                                                .font(.system(size: 10, weight: .bold))
                                                .foregroundStyle(.white)
                                        }
                                    }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                ThemedTextEditor(
                    title: "备注",
                    placeholder: "考试范围、作业要求、需要带的材料…",
                    text: $draft.notes,
                    theme: store.theme,
                    minHeight: 86
                )
            }
        }
    }

    private func cardTitle(_ title: String, symbol: String) -> some View {
        HStack(spacing: 7) {
            Image(systemName: symbol)
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(store.theme.accent)
            Text(title)
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .foregroundStyle(store.theme.ink)
            Spacer()
        }
    }

    private func toggleWeek(_ value: Int) {
        if let index = draft.weeks.firstIndex(of: value) {
            draft.weeks.remove(at: index)
        } else {
            draft.weeks.append(value)
            draft.weeks.sort()
        }
    }

    private func save() {
        guard !trimmedName.isEmpty else { return }
        var value = draft
        value.name = trimmedName
        value.teacher = value.teacher.trimmingCharacters(in: .whitespacesAndNewlines)
        value.classroom = value.classroom.trimmingCharacters(in: .whitespacesAndNewlines)
        if value.endPeriod < value.startPeriod { value.endPeriod = value.startPeriod }
        if value.weeks.isEmpty { value.weeks = Array(1...totalWeeks) }

        let conflicts = store.courses.filter { $0.id != value.id && $0.conflicts(with: value) }
        if !conflicts.isEmpty {
            conflictMessage = "与「\(conflicts.map(\.name).joined(separator: "、"))」在时间上重叠。仍然保存吗？"
            showConflictAlert = true
            return
        }
        commit(value)
    }

    private func commit(_ value: Course? = nil) {
        let final = value ?? draft
        if original == nil {
            store.addCourse(final)
        } else {
            store.updateCourse(final)
        }
        onSave?(final)
        dismiss()
    }
}
