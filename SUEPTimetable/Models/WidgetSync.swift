import Foundation
import WidgetKit

/// 把 App 里的课表/待办快照写入 App Group，并通知桌面小组件刷新。
enum WidgetSync {
    @MainActor
    static func refresh(from store: AppStore) {
        let settings = store.settings
        let courses = store.courses.map { course in
            WidgetCourse(
                id: course.id.uuidString,
                name: course.name,
                teacher: course.teacher,
                classroom: course.classroom,
                weekday: course.weekday,
                startPeriod: course.startPeriod,
                endPeriod: course.endPeriod,
                weeks: course.weeks.sorted(),
                colorHex: course.colorHex
            )
        }
        let todos = store.todos.map { todo in
            WidgetTodo(
                id: todo.id.uuidString,
                title: todo.title,
                courseName: todo.courseName,
                dueDate: todo.dueDate,
                priority: todo.priority.rawValue,
                isDone: todo.isDone,
                estimatedMinutes: todo.estimatedMinutes
            )
        }
        let snapshot = WidgetSnapshot(
            generatedAt: Date(),
            studentName: settings.studentName,
            semesterName: settings.semesterName,
            semesterStart: settings.semesterStart,
            totalWeeks: settings.totalWeeks,
            showWeekends: settings.showWeekends,
            courses: courses,
            todos: todos
        )
        WidgetShared.saveSnapshot(snapshot)
        WidgetCenter.shared.reloadAllTimelines()
    }
}
