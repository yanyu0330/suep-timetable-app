import Foundation

/// App 与 Widget 共用的轻量数据契约。
/// 这个文件必须同时存在于 App target 和 Widget target（两份内容保持一致）。
enum WidgetShared {
    static let appGroupID = "group.com.shiep.timetable"
    static let snapshotKey = "suep.widget.snapshot.v1"
    static let deepLinkScheme = "sueptimetable"

    static var defaults: UserDefaults? {
        UserDefaults(suiteName: appGroupID)
    }

    static func loadSnapshot() -> WidgetSnapshot {
        guard let data = defaults?.data(forKey: snapshotKey) else {
            return .empty
        }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return (try? decoder.decode(WidgetSnapshot.self, from: data)) ?? .empty
    }

    static func saveSnapshot(_ snapshot: WidgetSnapshot) {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        guard let data = try? encoder.encode(snapshot) else { return }
        defaults?.set(data, forKey: snapshotKey)
    }

    static func weekNumber(for date: Date, semesterStart: Date, totalWeeks: Int) -> Int {
        let calendar = Calendar.current
        let start = calendar.startOfDay(for: semesterStart)
        let day = calendar.startOfDay(for: date)
        let days = calendar.dateComponents([.day], from: start, to: day).day ?? 0
        if days < 0 { return 1 }
        return min(max(1, days / 7 + 1), max(1, totalWeeks))
    }

    static func weekdayIndex(for date: Date) -> Int {
        let raw = Calendar.current.component(.weekday, from: date)
        return (raw + 5) % 7 + 1
    }

    static func weekStart(for week: Int, semesterStart: Date) -> Date {
        let calendar = Calendar.current
        let start = calendar.startOfDay(for: semesterStart)
        return calendar.date(byAdding: .day, value: max(0, week - 1) * 7, to: start) ?? start
    }

    static func date(forWeek week: Int, weekday: Int, semesterStart: Date) -> Date {
        let start = weekStart(for: week, semesterStart: semesterStart)
        return Calendar.current.date(byAdding: .day, value: max(0, min(6, weekday - 1)), to: start) ?? start
    }

    static func shortDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_Hans_CN")
        formatter.dateFormat = "M/d"
        return formatter.string(from: date)
    }

    static func todayLabel(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_Hans_CN")
        formatter.dateFormat = "M月d日 EEEE"
        return formatter.string(from: date)
    }

    static func timeText(startPeriod: Int, endPeriod: Int) -> String {
        guard let start = WidgetPeriod.at(startPeriod), let end = WidgetPeriod.at(endPeriod) else {
            return "第\(startPeriod)节"
        }
        return startPeriod == endPeriod
            ? "\(start.start)- \(start.end)"
            : "\(start.start)- \(end.end)"
    }
}

struct WidgetCourse: Codable, Hashable, Identifiable {
    let id: String
    let name: String
    let teacher: String
    let classroom: String
    let weekday: Int
    let startPeriod: Int
    let endPeriod: Int
    let weeks: [Int]
    let colorHex: String

    func isActive(in week: Int) -> Bool {
        weeks.contains(week)
    }

    var periodText: String {
        startPeriod == endPeriod ? "第\(startPeriod)节" : "第\(startPeriod)-\(endPeriod)节"
    }

    var timeText: String {
        WidgetShared.timeText(startPeriod: startPeriod, endPeriod: endPeriod)
    }
}

struct WidgetTodo: Codable, Hashable, Identifiable {
    let id: String
    let title: String
    let courseName: String
    let dueDate: Date?
    let priority: Int
    let isDone: Bool
    let estimatedMinutes: Int

    func isOverdue(asOf date: Date) -> Bool {
        guard !isDone, let dueDate else { return false }
        return dueDate < date && !Calendar.current.isDate(dueDate, inSameDayAs: date)
    }

    func isToday(asOf date: Date) -> Bool {
        guard let dueDate else { return false }
        return Calendar.current.isDate(dueDate, inSameDayAs: date)
    }

    var dueText: String {
        guard let dueDate else { return "未安排日期" }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_Hans_CN")
        if Calendar.current.isDateInToday(dueDate) {
            formatter.dateFormat = "今天 HH:mm"
        } else if Calendar.current.isDateInTomorrow(dueDate) {
            formatter.dateFormat = "明天 HH:mm"
        } else {
            formatter.dateFormat = "M/d HH:mm"
        }
        return formatter.string(from: dueDate)
    }
}

struct WidgetSnapshot: Codable {
    var generatedAt: Date
    var studentName: String
    var semesterName: String
    var semesterStart: Date
    var totalWeeks: Int
    var showWeekends: Bool
    var courses: [WidgetCourse]
    var todos: [WidgetTodo]

    static let empty = WidgetSnapshot(
        generatedAt: Date(),
        studentName: "上电同学",
        semesterName: "当前学期",
        semesterStart: Date(),
        totalWeeks: 20,
        showWeekends: true,
        courses: [],
        todos: []
    )
}

struct WidgetPeriod: Identifiable, Hashable {
    let id: Int
    let start: String
    let end: String

    static let all: [WidgetPeriod] = [
        .init(id: 1, start: "08:20", end: "09:05"),
        .init(id: 2, start: "09:10", end: "09:55"),
        .init(id: 3, start: "10:10", end: "10:55"),
        .init(id: 4, start: "11:00", end: "11:45"),
        .init(id: 5, start: "11:50", end: "12:30"),
        .init(id: 6, start: "13:20", end: "14:05"),
        .init(id: 7, start: "14:10", end: "14:55"),
        .init(id: 8, start: "15:10", end: "15:55"),
        .init(id: 9, start: "16:00", end: "16:45"),
        .init(id: 10, start: "16:50", end: "17:30"),
        .init(id: 11, start: "18:15", end: "19:00"),
        .init(id: 12, start: "19:05", end: "19:50"),
        .init(id: 13, start: "19:55", end: "20:35")
    ]

    static func at(_ index: Int) -> WidgetPeriod? {
        all.first { $0.id == index }
    }
}
