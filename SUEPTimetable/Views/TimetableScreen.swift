import SwiftUI
import UIKit

struct TimetableScreen: View {
    @EnvironmentObject private var store: AppStore
    @State private var week = 1
    @State private var selectedCourse: Course?
    @State private var showImport = false
    @State private var showThemes = false
    @State private var showAddCourse = false
    @State private var didSetInitialWeek = false

    private var totalWeeks: Int { max(1, store.settings.totalWeeks) }
    private var weekCourses: [Course] { store.courses(in: week) }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 16) {
                header
                if let next = store.nextCourse {
                    nextCourseCard(next)
                }
                weekSelector
                todaySection
                timetableSection
                if weekCourses.isEmpty {
                    emptyCourseCard
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 10)
            .padding(.bottom, 118)
        }
        .onAppear {
            if !didSetInitialWeek {
                week = store.currentWeek
                didSetInitialWeek = true
            }
        }
        .sheet(item: $selectedCourse) { course in
            CourseDetailView(course: course)
                .environmentObject(store)
        }
        .sheet(isPresented: $showImport) {
            EAMSImportView()
                .environmentObject(store)
        }
        .sheet(isPresented: $showThemes) {
            ThemeSheet()
                .environmentObject(store)
        }
        .sheet(isPresented: $showAddCourse) {
            CourseEditorView(course: nil)
                .environmentObject(store)
        }
    }

    // MARK: Header

    private var greeting: String {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 5..<9: return "早上好"
        case 9..<12: return "上午好"
        case 12..<14: return "中午好"
        case 14..<18: return "下午好"
        default: return "晚上好"
        }
    }

    private var header: some View {
        HStack(alignment: .center, spacing: 10) {
            VStack(alignment: .leading, spacing: 5) {
                Text("\(greeting)，\(store.settings.studentName)")
                    .font(.system(size: 23, weight: .heavy, design: .rounded))
                    .foregroundStyle(store.theme.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                HStack(spacing: 6) {
                    Text(dateHeadline)
                    Circle().fill(store.theme.secondaryInk.opacity(0.4)).frame(width: 3, height: 3)
                    Text("第 \(store.currentWeek) 周")
                }
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(store.theme.secondaryInk)
            }
            Spacer(minLength: 4)
            HStack(spacing: 7) {
                circleButton("paintpalette.fill") { showThemes = true }
                circleButton("square.and.arrow.down") { showImport = true }
                circleButton("plus") { showAddCourse = true }
            }
        }
    }

    private func circleButton(_ symbol: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(store.theme.ink)
                .frame(width: 36, height: 36)
                .background(
                    Circle()
                        .fill(store.theme.cardFill)
                        .overlay(Circle().stroke(store.theme.cardStroke, lineWidth: 1))
                )
        }
        .buttonStyle(.plain)
    }

    private var dateHeadline: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "M月d日 EEEE"
        return formatter.string(from: Date())
    }

    // MARK: Next course

    private func nextCourseCard(_ course: Course) -> some View {
        Button {
            selectedCourse = course
        } label: {
            GlassCard(theme: store.theme, padding: 14) {
                HStack(spacing: 12) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(Color(hex: course.colorHex).opacity(0.15))
                            .frame(width: 46, height: 46)
                        VStack(spacing: 1) {
                            Text(ClassPeriod.at(course.startPeriod)?.start ?? "—")
                                .font(.system(size: 10, weight: .bold, design: .rounded))
                                .foregroundStyle(Color(hex: course.colorHex))
                            Text("第\(course.startPeriod)节")
                                .font(.system(size: 8, weight: .medium))
                                .foregroundStyle(store.theme.secondaryInk)
                        }
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 6) {
                            Text("接下来")
                                .font(.system(size: 9.5, weight: .bold, design: .rounded))
                                .foregroundStyle(store.theme.accent)
                            Text(course.weekdayName)
                                .font(.system(size: 9.5, weight: .medium))
                                .foregroundStyle(store.theme.secondaryInk)
                        }
                        Text(course.name)
                            .font(.system(size: 15, weight: .bold, design: .rounded))
                            .foregroundStyle(store.theme.ink)
                            .lineLimit(1)
                        Text([course.classroom, course.teacher].filter { !$0.isEmpty }.joined(separator: " · "))
                            .font(.system(size: 10.5))
                            .foregroundStyle(store.theme.secondaryInk)
                            .lineLimit(1)
                    }
                    Spacer(minLength: 0)
                    Image(systemName: "arrow.up.right")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(store.theme.accent)
                }
            }
        }
        .buttonStyle(.plain)
    }

    // MARK: Week selector

    private var weekSelector: some View {
        VStack(spacing: 11) {
            HStack(spacing: 10) {
                weekArrow("chevron.left", disabled: week <= 1) {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) { week -= 1 }
                }
                Spacer()
                VStack(spacing: 2) {
                    HStack(spacing: 7) {
                        Text("第 \(week) 周")
                            .font(.system(size: 18, weight: .heavy, design: .rounded))
                            .foregroundStyle(store.theme.ink)
                        if week == store.currentWeek {
                            Text("本周")
                                .font(.system(size: 8.5, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Capsule().fill(store.theme.accent))
                        }
                    }
                    Text(weekRangeText)
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(store.theme.secondaryInk)
                }
                Spacer()
                if week != store.currentWeek {
                    Button {
                        withAnimation { week = store.currentWeek }
                    } label: {
                        Text("回到本周")
                            .font(.system(size: 10.5, weight: .semibold))
                            .foregroundStyle(store.theme.accent)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 5)
                            .background(Capsule().fill(store.theme.accent.opacity(0.10)))
                    }
                    .buttonStyle(.plain)
                }
                weekArrow("chevron.right", disabled: week >= totalWeeks) {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) { week += 1 }
                }
            }

            ScrollViewReader { proxy in
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(1...totalWeeks, id: \.self) { value in
                            weekPill(value)
                                .id(value)
                        }
                    }
                    .padding(.vertical, 2)
                }
                .onAppear {
                    proxy.scrollTo(week, anchor: .center)
                }
                .onChange(of: week) { _, newValue in
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                        proxy.scrollTo(newValue, anchor: .center)
                    }
                }
            }
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(store.theme.cardFill)
                .overlay(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .stroke(store.theme.cardStroke, lineWidth: 1)
                )
        )
    }

    private func weekArrow(_ symbol: String, disabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(disabled ? store.theme.secondaryInk.opacity(0.35) : store.theme.ink)
                .frame(width: 28, height: 28)
                .background(Circle().fill(store.theme.fieldFill))
        }
        .buttonStyle(.plain)
        .disabled(disabled)
    }

    private func weekPill(_ value: Int) -> some View {
        let isSelected = value == week
        let isCurrent = value == store.currentWeek
        let hasCourses = !store.courses(in: value).isEmpty
        return Button {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) { week = value }
        } label: {
            VStack(spacing: 2) {
                Text("\(value)")
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                Text(shortDate(forWeek: value))
                    .font(.system(size: 7.5, weight: .medium))
                    .opacity(0.7)
            }
            .foregroundStyle(isSelected ? Color.white : store.theme.ink)
            .frame(width: 43, height: 45)
            .background(
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .fill(isSelected ? store.theme.accent : store.theme.fieldFill)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .stroke(isCurrent && !isSelected ? store.theme.accent : Color.clear, lineWidth: 1.4)
            )
            .overlay(alignment: .topTrailing) {
                if hasCourses {
                    Circle()
                        .fill(isSelected ? Color.white : store.theme.accent)
                        .frame(width: 4, height: 4)
                        .padding(6)
                }
            }
        }
        .buttonStyle(.plain)
    }

    private var weekRangeText: String {
        let start = store.date(forWeek: week, weekday: 1)
        let end = store.date(forWeek: week, weekday: 7)
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "M/d"
        return "\(formatter.string(from: start)) – \(formatter.string(from: end))"
    }

    private func shortDate(forWeek value: Int) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "M/d"
        return formatter.string(from: store.date(forWeek: value, weekday: 1))
    }

    // MARK: Today

    private var todaySection: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack(alignment: .firstTextBaseline) {
                Text("今天")
                    .font(.system(size: 17, weight: .bold, design: .rounded))
                    .foregroundStyle(store.theme.ink)
                Text(weekdayName(store.currentWeekday))
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(store.theme.accent)
                Spacer()
                Text(store.todayCourses.isEmpty ? "无课" : "\(store.todayCourses.count) 节")
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundStyle(store.theme.secondaryInk)
            }

            if store.todayCourses.isEmpty {
                HStack(spacing: 11) {
                    IconBadge(symbol: "sun.max.fill", tint: Color(hex: "F0A43A"), size: 36)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("今天没有课")
                            .font(.system(size: 13, weight: .bold, design: .rounded))
                            .foregroundStyle(store.theme.ink)
                        Text("适合整理笔记，或推进一项复习任务")
                            .font(.system(size: 10.5))
                            .foregroundStyle(store.theme.secondaryInk)
                    }
                    Spacer()
                }
                .padding(12)
                .background(
                    RoundedRectangle(cornerRadius: 17, style: .continuous)
                        .fill(store.theme.cardFill)
                )
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 9) {
                        ForEach(store.todayCourses) { course in
                            Button {
                                selectedCourse = course
                            } label: {
                                VStack(alignment: .leading, spacing: 5) {
                                    HStack(spacing: 5) {
                                        Circle()
                                            .fill(Color(hex: course.colorHex))
                                            .frame(width: 6, height: 6)
                                        Text("\(ClassPeriod.at(course.startPeriod)?.start ?? "") – \(ClassPeriod.at(course.endPeriod)?.end ?? "")")
                                            .font(.system(size: 9, weight: .semibold, design: .rounded))
                                            .foregroundStyle(store.theme.secondaryInk)
                                    }
                                    Text(course.name)
                                        .font(.system(size: 13, weight: .bold, design: .rounded))
                                        .foregroundStyle(store.theme.ink)
                                        .lineLimit(1)
                                    Text(course.classroom.isEmpty ? "教室待定" : course.classroom)
                                        .font(.system(size: 9.5))
                                        .foregroundStyle(store.theme.secondaryInk)
                                        .lineLimit(1)
                                }
                                .frame(width: 142, alignment: .leading)
                                .padding(11)
                                .background(
                                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                                        .fill(store.theme.cardFill)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                                .stroke(Color(hex: course.colorHex).opacity(0.25), lineWidth: 1)
                                        )
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
        }
    }

    private func weekdayName(_ value: Int) -> String {
        ["周一", "周二", "周三", "周四", "周五", "周六", "周日"][max(0, min(6, value - 1))]
    }

    // MARK: Timetable

    private var timetableSection: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack(alignment: .firstTextBaseline) {
                Text("周课表")
                    .font(.system(size: 17, weight: .bold, design: .rounded))
                    .foregroundStyle(store.theme.ink)
                Text("\(weekCourses.count) 门次")
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundStyle(store.theme.secondaryInk)
                Spacer()
                Text(store.settings.showWeekends ? "含周末" : "仅工作日")
                    .font(.system(size: 9.5, weight: .medium))
                    .foregroundStyle(store.theme.secondaryInk)
            }
            TimetableGridView(week: week) { course in
                selectedCourse = course
            }
        }
    }

    private var emptyCourseCard: some View {
        GlassCard(theme: store.theme) {
            VStack(spacing: 10) {
                Image(systemName: "calendar.badge.plus")
                    .font(.system(size: 26, weight: .light))
                    .foregroundStyle(store.theme.accent)
                Text("第 \(week) 周还没有课程")
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundStyle(store.theme.ink)
                Text("从教务系统导入，或手动添加一门课")
                    .font(.system(size: 11))
                    .foregroundStyle(store.theme.secondaryInk)
                HStack(spacing: 9) {
                    Button("导入课表") { showImport = true }
                        .buttonStyle(SoftButtonStyle(theme: store.theme))
                    Button("手动添加") { showAddCourse = true }
                        .buttonStyle(SoftButtonStyle(theme: store.theme))
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 4)
        }
    }
}

// MARK: - Grid

struct TimetableGridView: View {
    @EnvironmentObject private var store: AppStore
    let week: Int
    let onSelect: (Course) -> Void

    private let rowHeight: CGFloat = 62
    private let timeWidth: CGFloat = 40
    private let headerHeight: CGFloat = 38

    private var days: [Int] {
        store.settings.showWeekends ? Array(1...7) : Array(1...5)
    }

    private var dayWidth: CGFloat {
        let screen = UIScreen.main.bounds.width
        let available = screen - 32 - timeWidth
        return max(44, available / CGFloat(days.count))
    }

    private var totalWidth: CGFloat { timeWidth + dayWidth * CGFloat(days.count) }
    private var courses: [Course] { store.courses(in: week) }

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            VStack(spacing: 0) {
                headerRow
                ZStack(alignment: .topLeading) {
                    HStack(alignment: .top, spacing: 0) {
                        timeColumn
                        ForEach(days, id: \.self) { day in
                            dayColumn(day)
                        }
                    }
                    if week == store.currentWeek, days.contains(store.currentWeekday) {
                        currentTimeLine
                    }
                }
            }
            .frame(width: totalWidth)
            .background(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(store.theme.cardFill.opacity(0.62))
            )
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(store.theme.cardStroke, lineWidth: 1)
            )
        }
    }

    private var headerRow: some View {
        HStack(spacing: 0) {
            Text("节")
                .font(.system(size: 9, weight: .semibold))
                .foregroundStyle(store.theme.secondaryInk)
                .frame(width: timeWidth, height: headerHeight)
            ForEach(days, id: \.self) { day in
                let isToday = week == store.currentWeek && day == store.currentWeekday
                VStack(spacing: 2) {
                    Text(weekdayShort(day))
                        .font(.system(size: 10.5, weight: .bold, design: .rounded))
                        .foregroundStyle(isToday ? store.theme.accent : store.theme.ink.opacity(0.75))
                    Text(dayNumber(day))
                        .font(.system(size: 8, weight: .medium))
                        .foregroundStyle(isToday ? store.theme.accent : store.theme.secondaryInk)
                }
                .frame(width: dayWidth, height: headerHeight)
                .background(isToday ? store.theme.accent.opacity(0.10) : Color.clear)
            }
        }
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(store.theme.ink.opacity(0.08))
                .frame(height: 0.7)
        }
    }

    private var timeColumn: some View {
        VStack(spacing: 0) {
            ForEach(ClassPeriod.all) { period in
                VStack(spacing: 0) {
                    Text("\(period.id)")
                        .font(.system(size: 10, weight: .bold, design: .rounded))
                        .foregroundStyle(store.theme.ink.opacity(0.7))
                    Text(period.start)
                        .font(.system(size: 7.5, weight: .medium))
                        .foregroundStyle(store.theme.secondaryInk.opacity(0.85))
                    Spacer(minLength: 1)
                    Text(period.end)
                        .font(.system(size: 6.5, weight: .regular))
                        .foregroundStyle(store.theme.secondaryInk.opacity(0.55))
                }
                .padding(.vertical, 5)
                .frame(width: timeWidth, height: rowHeight)
            }
        }
        .frame(width: timeWidth, height: rowHeight * 13)
    }

    private func dayColumn(_ day: Int) -> some View {
        ZStack(alignment: .topLeading) {
            VStack(spacing: 0) {
                ForEach(0..<13, id: \.self) { _ in
                    Rectangle()
                        .fill(store.theme.ink.opacity(0.065))
                        .frame(height: 0.7)
                    Color.clear.frame(height: rowHeight - 0.7)
                }
            }

            ForEach(courses.filter { $0.weekday == day }) { course in
                Button {
                    onSelect(course)
                } label: {
                    courseBlock(course)
                }
                .buttonStyle(.plain)
                .frame(width: dayWidth - 4, height: CGFloat(course.endPeriod - course.startPeriod + 1) * rowHeight - 3)
                .offset(x: 2, y: CGFloat(course.startPeriod - 1) * rowHeight + 2)
            }
        }
        .frame(width: dayWidth, height: rowHeight * 13)
        .overlay(alignment: .trailing) {
            Rectangle()
                .fill(store.theme.ink.opacity(0.05))
                .frame(width: 0.5)
        }
    }

    private func courseBlock(_ course: Course) -> some View {
        let color = Color(hex: course.colorHex)
        let span = course.endPeriod - course.startPeriod + 1
        let room = shortRoom(course.classroom)
        return VStack(alignment: .leading, spacing: span == 1 ? 1.5 : 2.5) {
            Text(course.name)
                .font(.system(size: span == 1 ? 8.5 : 8.8, weight: .bold, design: .rounded))
                .foregroundStyle(store.theme.ink)
                .lineLimit(span == 1 ? 2 : 3)
                .minimumScaleFactor(0.7)
                .multilineTextAlignment(.leading)
            if span >= 2 {
                Text(room.isEmpty ? "教室待定" : room)
                    .font(.system(size: 7.2, weight: .medium))
                    .foregroundStyle(store.theme.secondaryInk)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                if !course.teacher.isEmpty {
                    Text(course.teacher)
                        .font(.system(size: 7.2))
                        .foregroundStyle(store.theme.secondaryInk)
                        .lineLimit(1)
                }
                Text(course.timeText)
                    .font(.system(size: 6.3, weight: .medium))
                    .foregroundStyle(store.theme.secondaryInk.opacity(0.9))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Text(course.weeksText)
                    .font(.system(size: 6.6, weight: .semibold, design: .rounded))
                    .foregroundStyle(color)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            } else {
                Text([room, course.teacher].filter { !$0.isEmpty }.joined(separator: "·"))
                    .font(.system(size: 6.3, weight: .medium))
                    .foregroundStyle(store.theme.secondaryInk)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
        }
        .padding(.horizontal, 5)
        .padding(.vertical, 4)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(
            RoundedRectangle(cornerRadius: 7, style: .continuous)
                .fill(color.opacity(store.theme.isDark ? 0.24 : 0.13))
        )
        .overlay(alignment: .leading) {
            RoundedRectangle(cornerRadius: 1.5)
                .fill(color)
                .frame(width: 2.6)
                .padding(.vertical, 4)
        }
        .overlay(
            RoundedRectangle(cornerRadius: 7, style: .continuous)
                .stroke(color.opacity(0.18), lineWidth: 0.7)
        )
    }

    private func shortRoom(_ value: String) -> String {
        var trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        for prefix in ["(临港)", "（临港）", "临港校区", "临港"] {
            trimmed = trimmed.replacingOccurrences(of: prefix, with: "")
        }
        trimmed = trimmed.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.contains(" "), let last = trimmed.split(separator: " ").last {
            trimmed = String(last)
        }
        trimmed = trimmed.replacingOccurrences(of: "学生活动中心", with: "活动中心")
        trimmed = trimmed.replacingOccurrences(of: "教学楼", with: "教")
        return trimmed
    }

    private var currentTimeLine: some View {
        let offset = currentTimeOffset
        return HStack(spacing: 0) {
            Circle()
                .fill(Color(hex: "F05B4F"))
                .frame(width: 5, height: 5)
                .offset(x: -2)
            Rectangle()
                .fill(Color(hex: "F05B4F").opacity(0.8))
                .frame(height: 1)
        }
        .frame(width: dayWidth * CGFloat(days.count) + 2)
        .offset(x: timeWidth, y: offset)
        .allowsHitTesting(false)
    }

    private var currentTimeOffset: CGFloat {
        let now = Calendar.current.dateComponents([.hour, .minute], from: Date())
        let minutes = (now.hour ?? 0) * 60 + (now.minute ?? 0)
        for period in ClassPeriod.all {
            if minutes >= period.startMinutes && minutes <= period.endMinutes {
                let length = max(1, period.endMinutes - period.startMinutes)
                let fraction = Double(minutes - period.startMinutes) / Double(length)
                return (CGFloat(period.id - 1) + CGFloat(fraction)) * rowHeight
            }
        }
        return -100
    }

    private func weekdayShort(_ day: Int) -> String {
        ["一", "二", "三", "四", "五", "六", "日"][max(0, min(6, day - 1))]
    }

    private func dayNumber(_ day: Int) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "d"
        return formatter.string(from: store.date(forWeek: week, weekday: day))
    }
}
