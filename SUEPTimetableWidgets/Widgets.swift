import SwiftUI
import WidgetKit

// MARK: - Theme

struct WidgetTheme {
    let scheme: ColorScheme

    var background: LinearGradient {
        if scheme == .dark {
            return LinearGradient(
                colors: [Color(hex: "0B1220"), Color(hex: "131E30")],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
        return LinearGradient(
            colors: [Color(hex: "F4F8FF"), Color(hex: "EAF2FF")],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    var ink: Color { scheme == .dark ? .white : Color(hex: "17223A") }
    var secondary: Color { scheme == .dark ? .white.opacity(0.58) : Color(hex: "64718A") }
    var card: Color { scheme == .dark ? .white.opacity(0.08) : .white.opacity(0.82) }
    var stroke: Color { scheme == .dark ? .white.opacity(0.12) : .white.opacity(0.9) }
    var accent: Color { Color(hex: "2F6BFF") }
    var green: Color { Color(hex: "22A67A") }
    var orange: Color { Color(hex: "F0A43A") }
    var red: Color { Color(hex: "E45C8C") }
}

struct WidgetBackground: View {
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        WidgetTheme(scheme: scheme).background
    }
}

extension Color {
    init(hex: String) {
        let clean = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var value: UInt64 = 0
        Scanner(string: clean).scanHexInt64(&value)
        let r = Double((value >> 16) & 0xFF) / 255
        let g = Double((value >> 8) & 0xFF) / 255
        let b = Double(value & 0xFF) / 255
        self.init(red: r, green: g, blue: b)
    }
}

extension WidgetPeriod {
    var startMinutes: Int {
        let parts = start.split(separator: ":").compactMap { Int($0) }
        guard parts.count == 2 else { return 0 }
        return parts[0] * 60 + parts[1]
    }

    var endMinutes: Int {
        let parts = end.split(separator: ":").compactMap { Int($0) }
        guard parts.count == 2 else { return 0 }
        return parts[0] * 60 + parts[1]
    }
}

// MARK: - Entries

struct TimetableEntry: TimelineEntry {
    let date: Date
    let snapshot: WidgetSnapshot
}

struct TodoEntry: TimelineEntry {
    let date: Date
    let snapshot: WidgetSnapshot
}

struct TimetableProvider: TimelineProvider {
    func placeholder(in context: Context) -> TimetableEntry {
        TimetableEntry(date: Date(), snapshot: .empty)
    }

    func getSnapshot(in context: Context, completion: @escaping (TimetableEntry) -> Void) {
        completion(TimetableEntry(date: Date(), snapshot: WidgetShared.loadSnapshot()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<TimetableEntry>) -> Void) {
        let now = Date()
        let entry = TimetableEntry(date: now, snapshot: WidgetShared.loadSnapshot())
        completion(Timeline(entries: [entry], policy: .after(now.addingTimeInterval(20 * 60))))
    }
}

struct TodoProvider: TimelineProvider {
    func placeholder(in context: Context) -> TodoEntry {
        TodoEntry(date: Date(), snapshot: .empty)
    }

    func getSnapshot(in context: Context, completion: @escaping (TodoEntry) -> Void) {
        completion(TodoEntry(date: Date(), snapshot: WidgetShared.loadSnapshot()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<TodoEntry>) -> Void) {
        let now = Date()
        let entry = TodoEntry(date: now, snapshot: WidgetShared.loadSnapshot())
        completion(Timeline(entries: [entry], policy: .after(now.addingTimeInterval(15 * 60))))
    }
}

// MARK: - Schedule calculations

private func weekdayName(_ index: Int) -> String {
    let names = ["周一", "周二", "周三", "周四", "周五", "周六", "周日"]
    guard names.indices.contains(index - 1) else { return "周一" }
    return names[index - 1]
}

private func shortName(_ name: String) -> String {
    let compact = name.replacingOccurrences(of: " ", with: "")
    return compact.count > 6 ? String(compact.prefix(6)) : compact
}

private struct ScheduleSlice {
    let week: Int
    let weekday: Int
    let courses: [WidgetCourse]
    let nowMinutes: Int

    init(date: Date, snapshot: WidgetSnapshot) {
        let weekValue = WidgetShared.weekNumber(for: date, semesterStart: snapshot.semesterStart, totalWeeks: snapshot.totalWeeks)
        let weekdayValue = WidgetShared.weekdayIndex(for: date)
        let calendar = Calendar.current
        let minutesValue = calendar.component(.hour, from: date) * 60 + calendar.component(.minute, from: date)
        let filtered = snapshot.courses
            .filter { $0.weekday == weekdayValue && $0.isActive(in: weekValue) }
            .sorted { $0.startPeriod < $1.startPeriod }
        week = weekValue
        weekday = weekdayValue
        nowMinutes = minutesValue
        courses = filtered
    }

    var current: WidgetCourse? {
        courses.first { course in
            guard let start = WidgetPeriod.at(course.startPeriod), let end = WidgetPeriod.at(course.endPeriod) else { return false }
            return nowMinutes >= start.startMinutes && nowMinutes <= end.endMinutes
        }
    }

    var next: WidgetCourse? {
        courses.first { course in
            guard let start = WidgetPeriod.at(course.startPeriod) else { return false }
            return start.startMinutes > nowMinutes
        }
    }

    var featured: WidgetCourse? { current ?? next }
}

// MARK: - Timetable widget

struct TimetableWidget: Widget {
    let kind = "TimetableWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: TimetableProvider()) { entry in
            TimetableWidgetView(entry: entry)
                .widgetURL(URL(string: "sueptimetable://timetable"))
                .containerBackground(for: .widget) { WidgetBackground() }
        }
        .configurationDisplayName("课表")
        .description("查看本周课表、今天的课和下一节课。")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
        .contentMarginsDisabled()
    }
}

struct TimetableWidgetView: View {
    let entry: TimetableEntry
    @Environment(\.widgetFamily) private var family
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        switch family {
        case .systemSmall:
            SmallTimetableView(entry: entry, theme: WidgetTheme(scheme: scheme))
        case .systemLarge:
            LargeTimetableView(entry: entry, theme: WidgetTheme(scheme: scheme))
        default:
            MediumTimetableView(entry: entry, theme: WidgetTheme(scheme: scheme))
        }
    }
}

private struct SmallTimetableView: View {
    let entry: TimetableEntry
    let theme: WidgetTheme

    var body: some View {
        let slice = ScheduleSlice(date: entry.date, snapshot: entry.snapshot)
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("第\(slice.week)周")
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundStyle(theme.ink)
                Spacer()
                Text(weekdayName(slice.weekday))
                    .font(.system(size: 10, weight: .semibold, design: .rounded))
                    .foregroundStyle(theme.secondary)
            }

            if let course = slice.featured {
                VStack(alignment: .leading, spacing: 4) {
                    Text(slice.current == nil ? "下一节" : "正在上课")
                        .font(.system(size: 9, weight: .bold, design: .rounded))
                        .foregroundStyle(Color(hex: course.colorHex))
                    Text(course.name)
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundStyle(theme.ink)
                        .lineLimit(2)
                        .minimumScaleFactor(0.78)
                    Text(course.timeText)
                        .font(.system(size: 9.5, weight: .medium, design: .rounded))
                        .foregroundStyle(theme.secondary)
                        .lineLimit(1)
                    Text([course.classroom, course.teacher].filter { !$0.isEmpty }.joined(separator: " · "))
                        .font(.system(size: 9, weight: .medium, design: .rounded))
                        .foregroundStyle(theme.secondary)
                        .lineLimit(1)
                }
                .padding(9)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(theme.card)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            } else {
                VStack(alignment: .leading, spacing: 4) {
                    Image(systemName: "sun.max.fill")
                        .font(.system(size: 17))
                        .foregroundStyle(theme.orange)
                    Text("今天没有课")
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .foregroundStyle(theme.ink)
                    Text(slice.courses.isEmpty ? "适合整理笔记" : "下一节在明天")
                        .font(.system(size: 9.5, weight: .medium, design: .rounded))
                        .foregroundStyle(theme.secondary)
                }
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(theme.card)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            }

            Spacer(minLength: 0)
            HStack {
                Text("\(slice.courses.count) 节")
                    .font(.system(size: 9, weight: .semibold, design: .rounded))
                    .foregroundStyle(theme.secondary)
                Spacer()
                Image(systemName: "calendar")
                    .font(.system(size: 9, weight: .semibold))
                    .foregroundStyle(theme.accent)
            }
        }
        .padding(2)
    }
}

private struct MediumTimetableView: View {
    let entry: TimetableEntry
    let theme: WidgetTheme

    var body: some View {
        let slice = ScheduleSlice(date: entry.date, snapshot: entry.snapshot)
        VStack(alignment: .leading, spacing: 7) {
            HStack(alignment: .firstTextBaseline) {
                Text("第\(slice.week)周 · \(weekdayName(slice.weekday))")
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundStyle(theme.ink)
                Spacer()
                Text(WidgetShared.todayLabel(entry.date))
                    .font(.system(size: 9.5, weight: .medium, design: .rounded))
                    .foregroundStyle(theme.secondary)
            }

            if slice.courses.isEmpty {
                HStack(spacing: 8) {
                    Image(systemName: "sun.max.fill")
                        .foregroundStyle(theme.orange)
                    Text("今天没有课，适合推进一项复习任务。")
                        .font(.system(size: 11, weight: .medium, design: .rounded))
                        .foregroundStyle(theme.secondary)
                }
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(theme.card)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            } else {
                ForEach(slice.courses.prefix(3)) { course in
                    HStack(spacing: 8) {
                        RoundedRectangle(cornerRadius: 2, style: .continuous)
                            .fill(Color(hex: course.colorHex))
                            .frame(width: 3, height: 28)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(course.name)
                                .font(.system(size: 11.5, weight: .bold, design: .rounded))
                                .foregroundStyle(theme.ink)
                                .lineLimit(1)
                            Text("\(course.timeText) · \(course.classroom)")
                                .font(.system(size: 9, weight: .medium, design: .rounded))
                                .foregroundStyle(theme.secondary)
                                .lineLimit(1)
                        }
                        Spacer(minLength: 0)
                        Text(course.teacher)
                            .font(.system(size: 9, weight: .medium, design: .rounded))
                            .foregroundStyle(theme.secondary)
                            .lineLimit(1)
                    }
                    .padding(.vertical, 5)
                    .padding(.horizontal, 8)
                    .background(theme.card)
                    .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                }
            }
            Spacer(minLength: 0)
        }
        .padding(2)
    }
}

private struct LargeTimetableView: View {
    let entry: TimetableEntry
    let theme: WidgetTheme

    var body: some View {
        let slice = ScheduleSlice(date: entry.date, snapshot: entry.snapshot)
        VStack(alignment: .leading, spacing: 5) {
            HStack(alignment: .firstTextBaseline) {
                Text("第\(slice.week)周")
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundStyle(theme.ink)
                Text(weekdayName(slice.weekday))
                    .font(.system(size: 10.5, weight: .semibold, design: .rounded))
                    .foregroundStyle(theme.accent)
                Spacer()
                Text(entry.snapshot.semesterName)
                    .font(.system(size: 8.5, weight: .medium, design: .rounded))
                    .foregroundStyle(theme.secondary)
                    .lineLimit(1)
            }
            WeekGrid(
                courses: entry.snapshot.courses,
                week: slice.week,
                showWeekends: entry.snapshot.showWeekends,
                theme: theme
            )
        }
        .padding(2)
    }
}

private struct WeekGrid: View {
    let courses: [WidgetCourse]
    let week: Int
    let showWeekends: Bool
    let theme: WidgetTheme

    var body: some View {
        GeometryReader { geo in
            let dayCount = showWeekends ? 7 : 5
            let labelWidth: CGFloat = 30
            let headerHeight: CGFloat = 15
            let dayWidth = max(1, (geo.size.width - labelWidth) / CGFloat(dayCount))
            let rowHeight = max(1, (geo.size.height - headerHeight) / 13)
            let visibleCourses = courses.filter { course in
                course.isActive(in: week) && (showWeekends || course.weekday <= 5)
            }

            ZStack(alignment: .topLeading) {
                ForEach(1...13, id: \.self) { period in
                    let slot = WidgetPeriod.at(period)
                    VStack(spacing: 0) {
                        Text("\(period)")
                            .font(.system(size: 6, weight: .semibold, design: .rounded))
                            .foregroundStyle(theme.secondary.opacity(0.8))
                        if let slot {
                            Text(slot.start)
                                .font(.system(size: 4.1, weight: .medium, design: .rounded))
                                .foregroundStyle(theme.secondary.opacity(0.62))
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                            Text(slot.end)
                                .font(.system(size: 4.1, weight: .medium, design: .rounded))
                                .foregroundStyle(theme.secondary.opacity(0.62))
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                        }
                    }
                    .frame(width: labelWidth, height: rowHeight, alignment: .center)
                    .position(x: labelWidth / 2, y: headerHeight + rowHeight * (CGFloat(period) - 0.5))
                }

                ForEach(1...dayCount, id: \.self) { day in
                    Text(weekdayName(day))
                        .font(.system(size: 7.5, weight: .bold, design: .rounded))
                        .foregroundStyle(day == WidgetShared.weekdayIndex(for: Date()) ? theme.accent : theme.secondary)
                        .frame(width: dayWidth, height: headerHeight)
                        .position(x: labelWidth + dayWidth * (CGFloat(day) - 0.5), y: headerHeight / 2)
                }

                ForEach(0...13, id: \.self) { row in
                    Rectangle()
                        .fill(theme.secondary.opacity(0.10))
                        .frame(height: 0.5)
                        .position(x: geo.size.width / 2, y: headerHeight + rowHeight * CGFloat(row))
                }

                ForEach(1...dayCount, id: \.self) { day in
                    Rectangle()
                        .fill(theme.secondary.opacity(0.08))
                        .frame(width: 0.5, height: geo.size.height - headerHeight)
                        .position(x: labelWidth + dayWidth * CGFloat(day), y: headerHeight + (geo.size.height - headerHeight) / 2)
                }

                ForEach(visibleCourses) { course in
                    let span = max(1, course.endPeriod - course.startPeriod + 1)
                    let width = max(2, dayWidth - 2)
                    let height = max(5, rowHeight * CGFloat(span) - 2)
                    let x = labelWidth + dayWidth * (CGFloat(course.weekday) - 0.5)
                    let y = headerHeight + rowHeight * (CGFloat(course.startPeriod) - 0.5) + rowHeight * CGFloat(span - 1) / 2

                    RoundedRectangle(cornerRadius: 2.5, style: .continuous)
                        .fill(Color(hex: course.colorHex).opacity(0.18))
                        .overlay(alignment: .leading) {
                            RoundedRectangle(cornerRadius: 1.5, style: .continuous)
                                .fill(Color(hex: course.colorHex))
                                .frame(width: 2)
                        }
                        .frame(width: width, height: height)
                        .overlay {
                            Text(shortName(course.name))
                                .font(.system(size: 5.7, weight: .bold, design: .rounded))
                                .foregroundStyle(theme.ink)
                                .lineLimit(2)
                                .minimumScaleFactor(0.65)
                                .padding(.horizontal, 2)
                        }
                        .position(x: x, y: y)
                }
            }
        }
    }
}

// MARK: - Todo widget

struct TodoWidget: Widget {
    let kind = "TodoWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: TodoProvider()) { entry in
            TodoWidgetView(entry: entry)
                .widgetURL(URL(string: "sueptimetable://todo"))
                .containerBackground(for: .widget) { WidgetBackground() }
        }
        .configurationDisplayName("待办")
        .description("查看今天的任务、逾期任务和完成进度。")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
        .contentMarginsDisabled()
    }
}

struct TodoWidgetView: View {
    let entry: TodoEntry
    @Environment(\.widgetFamily) private var family
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let theme = WidgetTheme(scheme: scheme)
        switch family {
        case .systemSmall:
            SmallTodoView(entry: entry, theme: theme)
        case .systemLarge:
            LargeTodoView(entry: entry, theme: theme)
        default:
            MediumTodoView(entry: entry, theme: theme)
        }
    }
}

private struct TodoStats {
    let today: [WidgetTodo]
    let overdue: [WidgetTodo]
    let pending: [WidgetTodo]
    let doneToday: Int

    init(todos: [WidgetTodo], date: Date) {
        today = todos.filter { $0.isToday(asOf: date) }.sorted { ($0.dueDate ?? .distantFuture) < ($1.dueDate ?? .distantFuture) }
        overdue = todos.filter { $0.isOverdue(asOf: date) }.sorted { ($0.dueDate ?? .distantFuture) < ($1.dueDate ?? .distantFuture) }
        pending = todos.filter { !$0.isDone }.sorted { lhs, rhs in
            if lhs.isOverdue(asOf: date) != rhs.isOverdue(asOf: date) { return lhs.isOverdue(asOf: date) }
            if lhs.priority != rhs.priority { return lhs.priority > rhs.priority }
            return (lhs.dueDate ?? .distantFuture) < (rhs.dueDate ?? .distantFuture)
        }
        doneToday = today.filter(\.isDone).count
    }

    var todayTotal: Int { today.count }
    var todayDone: Int { doneToday }
    var progress: Double {
        guard todayTotal > 0 else { return 0 }
        return Double(todayDone) / Double(todayTotal)
    }
    var next: WidgetTodo? { pending.first }
}

private struct SmallTodoView: View {
    let entry: TodoEntry
    let theme: WidgetTheme

    var body: some View {
        let stats = TodoStats(todos: entry.snapshot.todos, date: entry.date)
        VStack(alignment: .leading, spacing: 7) {
            HStack {
                Text("待办")
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundStyle(theme.ink)
                Spacer()
                Text("今天 \(stats.todayDone)/\(stats.todayTotal)")
                    .font(.system(size: 9, weight: .semibold, design: .rounded))
                    .foregroundStyle(theme.secondary)
            }

            HStack(spacing: 10) {
                ZStack {
                    Circle()
                        .stroke(theme.secondary.opacity(0.16), lineWidth: 6)
                    Circle()
                        .trim(from: 0, to: stats.progress)
                        .stroke(theme.accent, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                    Text("\(Int(stats.progress * 100))%")
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .foregroundStyle(theme.ink)
                }
                .frame(width: 52, height: 52)

                VStack(alignment: .leading, spacing: 3) {
                    Text(stats.overdue.isEmpty ? "没有逾期" : "\(stats.overdue.count) 项逾期")
                        .font(.system(size: 10, weight: .bold, design: .rounded))
                        .foregroundStyle(stats.overdue.isEmpty ? theme.green : theme.red)
                    Text("\(stats.pending.count) 项待完成")
                        .font(.system(size: 9, weight: .medium, design: .rounded))
                        .foregroundStyle(theme.secondary)
                }
            }

            if let next = stats.next {
                Text(next.title)
                    .font(.system(size: 10, weight: .semibold, design: .rounded))
                    .foregroundStyle(theme.ink)
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)
                Text(next.dueText)
                    .font(.system(size: 8.5, weight: .medium, design: .rounded))
                    .foregroundStyle(theme.secondary)
            } else {
                Text("全部完成，休息一下。")
                    .font(.system(size: 10, weight: .medium, design: .rounded))
                    .foregroundStyle(theme.secondary)
            }
            Spacer(minLength: 0)
        }
        .padding(2)
    }
}

private struct MediumTodoView: View {
    let entry: TodoEntry
    let theme: WidgetTheme

    var body: some View {
        let stats = TodoStats(todos: entry.snapshot.todos, date: entry.date)
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("待办 · 今天")
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundStyle(theme.ink)
                Spacer()
                Text("\(stats.todayDone)/\(stats.todayTotal) 完成")
                    .font(.system(size: 9, weight: .semibold, design: .rounded))
                    .foregroundStyle(theme.secondary)
            }
            let items = stats.today.isEmpty ? Array(stats.pending.prefix(4)) : Array(stats.today.prefix(4))
            if items.isEmpty {
                Text("今天没有待办，适合整理一下复习路线。")
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .foregroundStyle(theme.secondary)
                    .padding(.top, 5)
            } else {
                ForEach(items) { todo in
                    TodoWidgetRow(todo: todo, theme: theme, date: entry.date)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(2)
    }
}

private struct LargeTodoView: View {
    let entry: TodoEntry
    let theme: WidgetTheme

    var body: some View {
        let stats = TodoStats(todos: entry.snapshot.todos, date: entry.date)
        VStack(alignment: .leading, spacing: 7) {
            HStack(alignment: .firstTextBaseline) {
                Text("待办清单")
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundStyle(theme.ink)
                Spacer()
                Text("今天 \(stats.todayDone)/\(stats.todayTotal)")
                    .font(.system(size: 9.5, weight: .semibold, design: .rounded))
                    .foregroundStyle(theme.secondary)
            }

            ProgressView(value: stats.progress)
                .tint(theme.accent)

            if stats.pending.isEmpty {
                Text("全部完成，休息一下。")
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .foregroundStyle(theme.secondary)
            } else {
                TodoGroup(title: "已逾期", items: Array(stats.overdue.prefix(2)), color: theme.red, theme: theme, date: entry.date)
                TodoGroup(title: "今天", items: Array(stats.today.filter { !$0.isDone }.prefix(3)), color: theme.orange, theme: theme, date: entry.date)
                TodoGroup(
                    title: "接下来",
                    items: Array(stats.pending.filter { !$0.isToday(asOf: entry.date) && !$0.isOverdue(asOf: entry.date) }.prefix(3)),
                    color: theme.accent,
                    theme: theme,
                    date: entry.date
                )
            }
            Spacer(minLength: 0)
        }
        .padding(2)
    }
}

private struct TodoGroup: View {
    let title: String
    let items: [WidgetTodo]
    let color: Color
    let theme: WidgetTheme
    let date: Date

    var body: some View {
        if !items.isEmpty {
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.system(size: 8.5, weight: .bold, design: .rounded))
                    .foregroundStyle(color)
                ForEach(items) { todo in
                    TodoWidgetRow(todo: todo, theme: theme, date: date)
                }
            }
        }
    }
}

private struct TodoWidgetRow: View {
    let todo: WidgetTodo
    let theme: WidgetTheme
    let date: Date

    var body: some View {
        HStack(spacing: 6) {
            Circle()
                .stroke(todo.isOverdue(asOf: date) ? theme.red : theme.accent.opacity(0.65), lineWidth: 1.5)
                .frame(width: 10, height: 10)
            VStack(alignment: .leading, spacing: 1) {
                Text(todo.title)
                    .font(.system(size: 10, weight: .semibold, design: .rounded))
                    .foregroundStyle(theme.ink)
                    .lineLimit(1)
                HStack(spacing: 4) {
                    if !todo.courseName.isEmpty {
                        Text(todo.courseName)
                            .foregroundStyle(theme.accent)
                    }
                    Text(todo.dueText)
                        .foregroundStyle(todo.isOverdue(asOf: date) ? theme.red : theme.secondary)
                }
                .font(.system(size: 8, weight: .medium, design: .rounded))
                .lineLimit(1)
            }
            Spacer(minLength: 0)
        }
        .padding(.vertical, 3)
        .padding(.horizontal, 7)
        .background(theme.card)
        .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
    }
}

// MARK: - Bundle

@main
struct SUEPTimetableWidgetBundle: WidgetBundle {
    var body: some Widget {
        TimetableWidget()
        TodoWidget()
    }
}
