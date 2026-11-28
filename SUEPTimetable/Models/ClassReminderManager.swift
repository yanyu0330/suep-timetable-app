import Foundation
import UserNotifications

/// 上课提醒：把未来一段时间的课程排成本地通知，不依赖网络。
@MainActor
final class ClassReminderManager: ObservableObject {
    static let shared = ClassReminderManager()

    static let leadOptions = [0, 5, 10, 15, 20, 30]

    @Published private(set) var authorization: UNAuthorizationStatus = .notDetermined
    @Published private(set) var scheduledCount = 0

    private let center = UNUserNotificationCenter.current()
    private let identifierPrefix = "class-reminder-"
    private let maxScheduled = 64

    private init() {}

    func refreshAuthorization() async {
        let settings = await center.notificationSettings()
        authorization = settings.authorizationStatus
    }

    /// 请求通知权限；返回是否已授权（含临时授权）。
    @discardableResult
    func requestAuthorization() async -> Bool {
        do {
            _ = try await center.requestAuthorization(options: [.alert, .sound, .badge])
        } catch {
            // 用户拒绝或系统限制时保持未授权状态，页面会给出提示。
        }
        await refreshAuthorization()
        return authorization == .authorized || authorization == .provisional
    }

    /// 根据当前课表重新安排提醒。课程、学期或提醒设置变化后调用。
    func sync(store: AppStore) async {
        await refreshAuthorization()
        let enabled = store.settings.classReminderEnabled ?? true
        let lead = store.settings.classReminderLeadMinutes ?? 10

        guard enabled else {
            await cancelScheduled()
            scheduledCount = 0
            return
        }

        if authorization == .notDetermined {
            _ = await requestAuthorization()
        }
        guard authorization == .authorized || authorization == .provisional else {
            await cancelScheduled()
            scheduledCount = 0
            return
        }

        let requests = makeRequests(store: store, leadMinutes: lead)
        await cancelScheduled()
        for request in requests {
            do {
                try await center.add(request)
            } catch {
                continue
            }
        }
        scheduledCount = requests.count
    }

    private func cancelScheduled() async {
        let pending = await center.pendingNotificationRequests()
        let ids = pending.map(\.identifier).filter { $0.hasPrefix(identifierPrefix) }
        if !ids.isEmpty {
            center.removePendingNotificationRequests(withIdentifiers: ids)
        }
    }

    private func makeRequests(store: AppStore, leadMinutes: Int) -> [UNNotificationRequest] {
        let calendar = Calendar.current
        let now = Date()
        let totalWeeks = max(store.settings.totalWeeks, 1)
        var candidates: [(date: Date, course: Course, week: Int)] = []

        for week in 1...totalWeeks {
            for course in store.courses where course.isActive(in: week) {
                let day = store.date(forWeek: week, weekday: course.weekday)
                guard let period = ClassPeriod.at(course.startPeriod) else { continue }
                var components = calendar.dateComponents([.year, .month, .day], from: day)
                components.hour = period.startMinutes / 60
                components.minute = period.startMinutes % 60
                guard let classStart = calendar.date(from: components),
                      let fireDate = calendar.date(byAdding: .minute, value: -leadMinutes, to: classStart) else {
                    continue
                }
                if fireDate > now.addingTimeInterval(60) {
                    candidates.append((fireDate, course, week))
                }
            }
        }

        return candidates
            .sorted { $0.date < $1.date }
            .prefix(maxScheduled)
            .map { item in
                let content = UNMutableNotificationContent()
                content.title = leadMinutes > 0
                    ? "\(leadMinutes) 分钟后上课 · \(item.course.name)"
                    : "现在上课 · \(item.course.name)"
                let room = item.course.classroom.isEmpty ? "教室待定" : item.course.classroom
                let teacher = item.course.teacher.isEmpty ? "" : " · \(item.course.teacher)"
                content.body = "\(item.course.periodText) \(item.course.timeText) · \(room)\(teacher)"
                content.sound = .default
                content.userInfo = ["tab": "timetable"]
                let components = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: item.date)
                let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
                return UNNotificationRequest(
                    identifier: "\(identifierPrefix)\(item.course.id.uuidString)-\(item.week)",
                    content: content,
                    trigger: trigger
                )
            }
    }
}
