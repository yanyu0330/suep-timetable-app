import Foundation

// MARK: - Time / Weeks

struct ClassPeriod: Identifiable, Hashable {
    let id: Int
    let start: String
    let end: String

    var timeRange: String { "\(start)–\(end)" }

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

    static let all: [ClassPeriod] = [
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

    static func at(_ period: Int) -> ClassPeriod? {
        all.first { $0.id == period }
    }
}

enum WeekFormat {
    static func compact(_ weeks: [Int]) -> String {
        let sorted = Array(Set(weeks)).sorted()
        guard !sorted.isEmpty else { return "未设置周次" }
        guard let first = sorted.first, let last = sorted.last else { return "未设置周次" }
        if sorted == Array(stride(from: first, through: last, by: 2)),
           sorted.count > 2,
           first % 2 == 1 {
            return "\(first)-\(last)单周"
        }
        if sorted == Array(stride(from: first, through: last, by: 2)),
           sorted.count > 2,
           first % 2 == 0 {
            return "\(first)-\(last)双周"
        }
        var parts: [String] = []
        var start = sorted[0]
        var previous = sorted[0]
        for value in sorted.dropFirst() {
            if value == previous + 1 {
                previous = value
                continue
            }
            parts.append(start == previous ? "\(start)" : "\(start)-\(previous)")
            start = value
            previous = value
        }
        parts.append(start == previous ? "\(start)" : "\(start)-\(previous)")
        return parts.joined(separator: ",") + "周"
    }

    static func short(_ weeks: [Int]) -> String {
        let sorted = Array(Set(weeks)).sorted()
        guard let first = sorted.first, let last = sorted.last else { return "—" }
        if sorted.count == last - first + 1 { return "\(first)-\(last)周" }
        return compact(sorted)
    }
}

// MARK: - Course

struct Course: Identifiable, Codable, Hashable {
    var id: UUID
    var name: String
    var teacher: String
    var classroom: String
    var weekday: Int
    var startPeriod: Int
    var endPeriod: Int
    var weeks: [Int]
    var colorHex: String
    var credits: Double
    var examDate: Date?
    var notes: String
    var createdAt: Date

    init(
        id: UUID = UUID(),
        name: String,
        teacher: String = "",
        classroom: String = "",
        weekday: Int,
        startPeriod: Int,
        endPeriod: Int,
        weeks: [Int] = Array(1...16),
        colorHex: String = CoursePalette.colors[0],
        credits: Double = 0,
        examDate: Date? = nil,
        notes: String = "",
        createdAt: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.teacher = teacher
        self.classroom = classroom
        self.weekday = weekday
        self.startPeriod = max(1, min(startPeriod, endPeriod))
        self.endPeriod = max(startPeriod, endPeriod)
        self.weeks = weeks.sorted()
        self.colorHex = colorHex
        self.credits = credits
        self.examDate = examDate
        self.notes = notes
        self.createdAt = createdAt
    }

    var weekdayName: String {
        ["周一", "周二", "周三", "周四", "周五", "周六", "周日"][max(0, min(6, weekday - 1))]
    }

    var weekdayShort: String {
        ["一", "二", "三", "四", "五", "六", "日"][max(0, min(6, weekday - 1))]
    }

    var periodText: String {
        startPeriod == endPeriod ? "第\(startPeriod)节" : "第\(startPeriod)-\(endPeriod)节"
    }

    var timeText: String {
        guard let first = ClassPeriod.at(startPeriod), let last = ClassPeriod.at(endPeriod) else {
            return periodText
        }
        return "\(first.start)–\(last.end)"
    }

    var weeksText: String { WeekFormat.compact(weeks) }

    var fullTimeText: String { "\(weekdayName) \(periodText) · \(timeText)" }

    func isActive(in week: Int) -> Bool { weeks.contains(week) }

    func conflicts(with other: Course) -> Bool {
        weekday == other.weekday
            && startPeriod <= other.endPeriod
            && endPeriod >= other.startPeriod
            && !Set(weeks).isDisjoint(with: Set(other.weeks))
    }
}

enum CoursePalette {
    static let colors: [String] = [
        "3E6BFF", "FF7A59", "22A67A", "8B5CF6", "F0A43A", "E45C8C", "2AA7C8", "6C7A92"
    ]

    static func color(for index: Int) -> String {
        colors[index % colors.count]
    }

    static func color(forName name: String) -> String {
        let scalar = name.unicodeScalars.reduce(0) { $0 + Int($1.value) }
        return colors[abs(scalar) % colors.count]
    }
}

// MARK: - Learning

enum LearningProvider: String, Codable, CaseIterable, Identifiable {
    case zhihuishu
    case chaoxing
    case mooc
    case other

    var id: String { rawValue }

    var name: String {
        switch self {
        case .zhihuishu: return "智慧树"
        case .chaoxing: return "学习通"
        case .mooc: return "中国大学MOOC"
        case .other: return "其他资源"
        }
    }

    var shortName: String {
        switch self {
        case .zhihuishu: return "知到"
        case .chaoxing: return "学习通"
        case .mooc: return "MOOC"
        case .other: return "链接"
        }
    }

    var icon: String {
        switch self {
        case .zhihuishu: return "leaf.fill"
        case .chaoxing: return "book.closed.fill"
        case .mooc: return "play.rectangle.fill"
        case .other: return "link"
        }
    }

    var tintHex: String {
        switch self {
        case .zhihuishu: return "19B57A"
        case .chaoxing: return "2F6BFF"
        case .mooc: return "E85D4A"
        case .other: return "6C7A92"
        }
    }

    var startURL: URL {
        switch self {
        case .zhihuishu: return URL(string: "https://www.zhihuishu.com")!
        case .chaoxing: return URL(string: "https://i.chaoxing.com")!
        case .mooc: return URL(string: "https://www.icourse163.org")!
        case .other: return URL(string: "https://www.baidu.com")!
        }
    }
}

struct LearningResource: Identifiable, Codable, Hashable {
    var id: UUID
    var title: String
    var urlString: String
    var provider: LearningProvider
    var courseName: String
    var note: String
    var createdAt: Date
    var lastOpenedAt: Date?
    var isFavorite: Bool

    init(
        id: UUID = UUID(),
        title: String,
        urlString: String,
        provider: LearningProvider,
        courseName: String = "",
        note: String = "",
        createdAt: Date = Date(),
        lastOpenedAt: Date? = nil,
        isFavorite: Bool = false
    ) {
        self.id = id
        self.title = title
        self.urlString = urlString
        self.provider = provider
        self.courseName = courseName
        self.note = note
        self.createdAt = createdAt
        self.lastOpenedAt = lastOpenedAt
        self.isFavorite = isFavorite
    }

    var url: URL? { URL(string: urlString) }
}

// MARK: - Tasks & Plans

enum TodoPriority: Int, Codable, CaseIterable, Identifiable {
    case low = 0
    case normal = 1
    case high = 2

    var id: Int { rawValue }
    var name: String {
        switch self {
        case .low: return "低"
        case .normal: return "普通"
        case .high: return "重要"
        }
    }
    var tintHex: String {
        switch self {
        case .low: return "6C7A92"
        case .normal: return "2F6BFF"
        case .high: return "F05B4F"
        }
    }
}

struct TodoItem: Identifiable, Codable, Hashable {
    var id: UUID
    var title: String
    var detail: String
    var dueDate: Date?
    var priority: TodoPriority
    var courseName: String
    var isDone: Bool
    var createdAt: Date
    var estimatedMinutes: Int
    var planID: UUID?
    var stageTitle: String?

    init(
        id: UUID = UUID(),
        title: String,
        detail: String = "",
        dueDate: Date? = nil,
        priority: TodoPriority = .normal,
        courseName: String = "",
        isDone: Bool = false,
        createdAt: Date = Date(),
        estimatedMinutes: Int = 30,
        planID: UUID? = nil,
        stageTitle: String? = nil
    ) {
        self.id = id
        self.title = title
        self.detail = detail
        self.dueDate = dueDate
        self.priority = priority
        self.courseName = courseName
        self.isDone = isDone
        self.createdAt = createdAt
        self.estimatedMinutes = estimatedMinutes
        self.planID = planID
        self.stageTitle = stageTitle
    }

    var isOverdue: Bool {
        guard let dueDate, !isDone else { return false }
        return dueDate < Calendar.current.startOfDay(for: Date())
    }
}

struct StudyStage: Identifiable, Codable, Hashable {
    var id: UUID
    var title: String
    var detail: String
    var startDate: Date
    var endDate: Date
    var symbol: String

    init(
        id: UUID = UUID(),
        title: String,
        detail: String,
        startDate: Date,
        endDate: Date,
        symbol: String
    ) {
        self.id = id
        self.title = title
        self.detail = detail
        self.startDate = startDate
        self.endDate = endDate
        self.symbol = symbol
    }
}

struct StudyPlan: Identifiable, Codable, Hashable {
    var id: UUID
    var title: String
    var courseName: String
    var examDate: Date
    var createdAt: Date
    var stages: [StudyStage]

    init(
        id: UUID = UUID(),
        title: String,
        courseName: String,
        examDate: Date,
        createdAt: Date = Date(),
        stages: [StudyStage]
    ) {
        self.id = id
        self.title = title
        self.courseName = courseName
        self.examDate = examDate
        self.createdAt = createdAt
        self.stages = stages
    }
}

// MARK: - Settings

struct AppSettings: Codable {
    var studentName: String
    var studentID: String
    var semesterName: String
    var semesterStart: Date
    var totalWeeks: Int
    var themeID: String
    var customBackgroundFile: String?
    var showWeekends: Bool
    var mailAddress: String
    var hasSeenWelcome: Bool
    /// 上课前提醒。旧数据没有这两个字段时按开启、提前 10 分钟处理。
    var classReminderEnabled: Bool? = true
    var classReminderLeadMinutes: Int? = 10

    static let defaultSettings = AppSettings(
        studentName: "上电同学",
        studentID: "2026xxxxxx",
        semesterName: "2026-2027 学年第一学期",
        semesterStart: Calendar.current.date(from: DateComponents(year: 2026, month: 9, day: 14)) ?? Date(),
        totalWeeks: 20,
        themeID: "dawn",
        customBackgroundFile: nil,
        showWeekends: true,
        mailAddress: "",
        hasSeenWelcome: false
    )
}

struct AppData: Codable {
    var courses: [Course]
    var resources: [LearningResource]
    var todos: [TodoItem]
    var plans: [StudyPlan]
    var settings: AppSettings
}
