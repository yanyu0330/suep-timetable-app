import SwiftUI
import UIKit

@MainActor
final class AppStore: ObservableObject {
    @Published private(set) var courses: [Course]
    @Published private(set) var resources: [LearningResource]
    @Published private(set) var todos: [TodoItem]
    @Published private(set) var plans: [StudyPlan]
    @Published private(set) var settings: AppSettings
    @Published private(set) var customBackground: UIImage?

    private let calendar = Calendar.current
    private let fileURL: URL
    private let backgroundURL: URL

    init() {
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: support, withIntermediateDirectories: true)
        fileURL = support.appendingPathComponent("suep-timetable.json")
        backgroundURL = support.appendingPathComponent("custom-background.jpg")

        var loaded = Self.loadData(from: fileURL)
        let launchArgs = ProcessInfo.processInfo.arguments
        if launchArgs.contains("-skipWelcome") {
            loaded.settings.hasSeenWelcome = true
        }
        if let index = launchArgs.firstIndex(of: "-theme"), launchArgs.indices.contains(index + 1) {
            loaded.settings.themeID = launchArgs[index + 1]
        }
        courses = loaded.courses
        resources = loaded.resources
        todos = loaded.todos
        plans = loaded.plans
        settings = loaded.settings
        if let data = try? Data(contentsOf: backgroundURL), let image = UIImage(data: data) {
            customBackground = image
        } else {
            customBackground = nil
        }
        WidgetSync.refresh(from: self)
    }

    // MARK: - Derived

    var theme: AppTheme {
        if settings.themeID == "custom", customBackground != nil { return .custom }
        return ThemeCatalog.theme(id: settings.themeID)
    }

    var customBackgroundForTheme: UIImage? {
        settings.themeID == "custom" ? customBackground : nil
    }

    var currentWeek: Int {
        let start = calendar.startOfDay(for: settings.semesterStart)
        let today = calendar.startOfDay(for: Date())
        let days = calendar.dateComponents([.day], from: start, to: today).day ?? 0
        if days < 0 { return 1 }
        return min(max(1, days / 7 + 1), max(1, settings.totalWeeks))
    }

    var currentWeekday: Int {
        let weekday = calendar.component(.weekday, from: Date())
        return (weekday + 5) % 7 + 1
    }

    var currentWeekStart: Date {
        weekStartDate(for: currentWeek)
    }

    var semesterEndDate: Date {
        calendar.date(byAdding: .day, value: settings.totalWeeks * 7 - 1, to: calendar.startOfDay(for: settings.semesterStart)) ?? Date()
    }

    func weekStartDate(for week: Int) -> Date {
        let start = calendar.startOfDay(for: settings.semesterStart)
        return calendar.date(byAdding: .day, value: max(0, week - 1) * 7, to: start) ?? start
    }

    func date(forWeek week: Int, weekday: Int) -> Date {
        let start = weekStartDate(for: week)
        return calendar.date(byAdding: .day, value: max(0, min(6, weekday - 1)), to: start) ?? start
    }

    func courses(in week: Int) -> [Course] {
        courses
            .filter { $0.isActive(in: week) }
            .sorted {
                if $0.weekday != $1.weekday { return $0.weekday < $1.weekday }
                if $0.startPeriod != $1.startPeriod { return $0.startPeriod < $1.startPeriod }
                return $0.name < $1.name
            }
    }

    var todayCourses: [Course] {
        courses(in: currentWeek)
            .filter { $0.weekday == currentWeekday }
            .sorted { $0.startPeriod < $1.startPeriod }
    }

    var nextCourse: Course? {
        let now = calendar.component(.hour, from: Date()) * 60 + calendar.component(.minute, from: Date())
        return todayCourses.first { course in
            guard let period = ClassPeriod.at(course.endPeriod) else { return false }
            return period.endMinutes >= now
        }
    }

    var courseNames: [String] {
        var seen = Set<String>()
        return courses.map(\.name).filter { seen.insert($0).inserted }
    }

    var pendingTodos: [TodoItem] {
        todos
            .filter { !$0.isDone }
            .sorted(by: todoSort)
    }

    var completedTodos: [TodoItem] {
        todos.filter(\.isDone).sorted { $0.createdAt > $1.createdAt }
    }

    var todayTodos: [TodoItem] {
        let today = calendar.startOfDay(for: Date())
        return pendingTodos.filter { todo in
            guard let due = todo.dueDate else { return false }
            return calendar.isDate(due, inSameDayAs: today)
        }
    }

    var overdueTodos: [TodoItem] {
        pendingTodos.filter(\.isOverdue)
    }

    func tasks(for plan: StudyPlan) -> [TodoItem] {
        todos.filter { $0.planID == plan.id }.sorted { ($0.dueDate ?? Date()) < ($1.dueDate ?? Date()) }
    }

    func completedTaskCount(for plan: StudyPlan) -> Int {
        tasks(for: plan).filter(\.isDone).count
    }

    var activePlans: [StudyPlan] {
        plans.sorted { $0.examDate < $1.examDate }
    }

    // MARK: - Settings

    func updateSettings(_ change: (inout AppSettings) -> Void) {
        var next = settings
        change(&next)
        settings = next
        persist()
    }

    func selectTheme(_ id: String) {
        updateSettings { $0.themeID = id }
    }

    // MARK: - Courses

    func addCourse(_ course: Course) {
        courses.append(course)
        persist()
    }

    func updateCourse(_ course: Course) {
        if let index = courses.firstIndex(where: { $0.id == course.id }) {
            courses[index] = course
        } else {
            courses.append(course)
        }
        persist()
    }

    func deleteCourse(_ course: Course) {
        courses.removeAll { $0.id == course.id }
        persist()
    }

    func importCourses(_ parsed: [ParsedCourse], replaceAll: Bool) {
        if replaceAll { courses.removeAll() }
        let existing = Set(courses.map { "\($0.name.lowercased())|\($0.weekday)|\($0.startPeriod)|\($0.endPeriod)" })
        for item in parsed {
            let key = "\(item.name.lowercased())|\(item.weekday)|\(item.startPeriod)|\(item.endPeriod)"
            if existing.contains(key) { continue }
            courses.append(item.asCourse())
        }
        persist()
    }

    func clearCourses() {
        courses.removeAll()
        persist()
    }

    // MARK: - Resources

    func addResource(_ resource: LearningResource) {
        resources.insert(resource, at: 0)
        persist()
    }

    func updateResource(_ resource: LearningResource) {
        if let index = resources.firstIndex(where: { $0.id == resource.id }) {
            resources[index] = resource
        } else {
            resources.insert(resource, at: 0)
        }
        persist()
    }

    func deleteResource(_ resource: LearningResource) {
        resources.removeAll { $0.id == resource.id }
        persist()
    }

    func toggleFavorite(_ resource: LearningResource) {
        guard let index = resources.firstIndex(where: { $0.id == resource.id }) else { return }
        resources[index].isFavorite.toggle()
        persist()
    }

    func touchResource(_ resource: LearningResource) {
        guard let index = resources.firstIndex(where: { $0.id == resource.id }) else { return }
        resources[index].lastOpenedAt = Date()
        persist()
    }

    // MARK: - Todos

    func addTodo(_ todo: TodoItem) {
        todos.insert(todo, at: 0)
        persist()
    }

    func updateTodo(_ todo: TodoItem) {
        if let index = todos.firstIndex(where: { $0.id == todo.id }) {
            todos[index] = todo
        } else {
            todos.insert(todo, at: 0)
        }
        persist()
    }

    func toggleTodo(_ todo: TodoItem) {
        guard let index = todos.firstIndex(where: { $0.id == todo.id }) else { return }
        todos[index].isDone.toggle()
        persist()
    }

    func deleteTodo(_ todo: TodoItem) {
        todos.removeAll { $0.id == todo.id }
        persist()
    }

    func clearCompletedTodos() {
        todos.removeAll { $0.isDone }
        persist()
    }

    // MARK: - Plans

    @discardableResult
    func generatePlan(courseName: String, examDate: Date, title: String? = nil) -> StudyPlan {
        let start = calendar.startOfDay(for: Date())
        let end = max(start, calendar.startOfDay(for: examDate))
        let totalDays = max(4, calendar.dateComponents([.day], from: start, to: end).day ?? 28)
        let segment = max(1, totalDays / 4)
        let definitions: [(String, String, String)] = [
            ("诊断", "用一套真题定位薄弱章节，整理错题清单。", "stethoscope"),
            ("基础回顾", "按章节过一遍核心概念、公式与典型例题。", "books.vertical.fill"),
            ("专题突破", "针对高频考点做专题练习，每个专题至少 20 题。", "target"),
            ("模拟冲刺", "隔天一套模拟卷，严格计时并复盘。", "flag.checkered")
        ]

        var stages: [StudyStage] = []
        var planTasks: [TodoItem] = []
        let planID = UUID()
        let planTitle = title ?? "\(courseName) · 复习路线"

        for index in 0..<4 {
            let stageStart = calendar.date(byAdding: .day, value: index * segment, to: start) ?? start
            let stageEnd = index == 3
                ? end
                : (calendar.date(byAdding: .day, value: (index + 1) * segment - 1, to: start) ?? start)
            let stage = StudyStage(
                title: definitions[index].0,
                detail: definitions[index].1,
                startDate: stageStart,
                endDate: stageEnd,
                symbol: definitions[index].2
            )
            stages.append(stage)

            let due = calendar.date(bySettingHour: 21, minute: 0, second: 0, of: stageEnd) ?? stageEnd
            planTasks.append(TodoItem(
                title: "\(definitions[index].0)：\(courseName)",
                detail: definitions[index].1,
                dueDate: due,
                priority: index == 3 ? .high : .normal,
                courseName: courseName,
                estimatedMinutes: index == 3 ? 120 : 60,
                planID: planID,
                stageTitle: definitions[index].0
            ))
        }

        let plan = StudyPlan(
            id: planID,
            title: planTitle,
            courseName: courseName,
            examDate: end,
            stages: stages
        )
        plans.insert(plan, at: 0)
        todos.insert(contentsOf: planTasks, at: 0)
        persist()
        return plan
    }

    func deletePlan(_ plan: StudyPlan) {
        plans.removeAll { $0.id == plan.id }
        todos.removeAll { $0.planID == plan.id }
        persist()
    }

    // MARK: - Background

    func setCustomBackground(_ image: UIImage) {
        let resized = image.resized(maxDimension: 1600)
        guard let data = resized.jpegData(compressionQuality: 0.82) else { return }
        do {
            try data.write(to: backgroundURL, options: .atomic)
            customBackground = resized
            updateSettings {
                $0.customBackgroundFile = "custom-background.jpg"
                $0.themeID = "custom"
            }
        } catch {
            print("Background save failed: \(error)")
        }
    }

    func clearCustomBackground() {
        try? FileManager.default.removeItem(at: backgroundURL)
        customBackground = nil
        updateSettings {
            $0.customBackgroundFile = nil
            if $0.themeID == "custom" { $0.themeID = "dawn" }
        }
    }

    // MARK: - Data

    func exportData() -> Data? {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        encoder.dateEncodingStrategy = .iso8601
        return try? encoder.encode(makeData())
    }

    func resetToDemo() {
        let data = SeedData.make()
        courses = data.courses
        resources = data.resources
        todos = data.todos
        plans = data.plans
        settings = data.settings
        persist()
    }

    func deleteAllData() {
        courses = []
        resources = []
        todos = []
        plans = []
        settings = AppSettings.defaultSettings
        try? FileManager.default.removeItem(at: backgroundURL)
        customBackground = nil
        persist()
    }

    // MARK: - Persistence

    private func makeData() -> AppData {
        AppData(courses: courses, resources: resources, todos: todos, plans: plans, settings: settings)
    }

    private func persist() {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        guard let data = try? encoder.encode(makeData()) else { return }
        do {
            try data.write(to: fileURL, options: .atomic)
        } catch {
            print("Persist failed: \(error)")
        }
        WidgetSync.refresh(from: self)
    }

    private static func loadData(from url: URL) -> AppData {
        guard let data = try? Data(contentsOf: url) else { return SeedData.make() }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        if let decoded = try? decoder.decode(AppData.self, from: data) {
            return decoded
        }
        return SeedData.make()
    }

    private func todoSort(_ lhs: TodoItem, _ rhs: TodoItem) -> Bool {
        if lhs.isOverdue != rhs.isOverdue { return lhs.isOverdue }
        if lhs.priority.rawValue != rhs.priority.rawValue { return lhs.priority.rawValue > rhs.priority.rawValue }
        let left = lhs.dueDate ?? Date.distantFuture
        let right = rhs.dueDate ?? Date.distantFuture
        if left != right { return left < right }
        return lhs.createdAt > rhs.createdAt
    }
}

extension UIImage {
    func resized(maxDimension: CGFloat) -> UIImage {
        let largest = max(size.width, size.height)
        guard largest > maxDimension else { return self }
        let ratio = maxDimension / largest
        let target = CGSize(width: size.width * ratio, height: size.height * ratio)
        let renderer = UIGraphicsImageRenderer(size: target)
        return renderer.image { _ in
            draw(in: CGRect(origin: .zero, size: target))
        }
    }
}
