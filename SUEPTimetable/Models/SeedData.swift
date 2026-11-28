import Foundation

enum SeedData {
    static func make() -> AppData {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let settings = AppSettings.defaultSettings
        let semesterStart = calendar.startOfDay(for: settings.semesterStart)

        func date(_ dayOffset: Int, hour: Int = 18) -> Date {
            let day = calendar.date(byAdding: .day, value: dayOffset, to: today) ?? today
            return calendar.date(bySettingHour: hour, minute: 0, second: 0, of: day) ?? day
        }

        func exam(_ week: Int, weekday: Int) -> Date {
            let base = calendar.date(byAdding: .day, value: (week - 1) * 7 + (weekday - 1), to: semesterStart) ?? today
            return calendar.date(bySettingHour: 9, minute: 0, second: 0, of: base) ?? base
        }

        let courses: [Course] = [
            Course(name: "高等数学 A(上)", teacher: "张明", classroom: "一教 A101", weekday: 1, startPeriod: 1, endPeriod: 2, weeks: Array(1...16), colorHex: "3E6BFF", credits: 5, examDate: exam(18, weekday: 2), notes: "期末闭卷，重点：极限、导数、积分。"),
            Course(name: "高等数学 A(上)", teacher: "张明", classroom: "一教 A101", weekday: 3, startPeriod: 3, endPeriod: 4, weeks: Array(1...16), colorHex: "3E6BFF", credits: 5, examDate: exam(18, weekday: 2), notes: "习题课，带上错题本。"),
            Course(name: "线性代数", teacher: "吴敏", classroom: "一教 A102", weekday: 1, startPeriod: 3, endPeriod: 4, weeks: Array(1...16), colorHex: "8B5CF6", credits: 3, examDate: exam(18, weekday: 4), notes: "矩阵、行列式、特征值。"),
            Course(name: "大学英语(三)", teacher: "李悦", classroom: "二教 B203", weekday: 2, startPeriod: 3, endPeriod: 4, weeks: Array(1...16), colorHex: "E45C8C", credits: 3, examDate: exam(18, weekday: 5), notes: "视听说 + 读写译。"),
            Course(name: "大学英语(三)", teacher: "李悦", classroom: "二教 B203", weekday: 4, startPeriod: 3, endPeriod: 4, weeks: Array(1...16), colorHex: "E45C8C", credits: 3, examDate: exam(18, weekday: 5), notes: "视听说 + 读写译。"),
            Course(name: "电路原理", teacher: "王强", classroom: "实验楼 C305", weekday: 2, startPeriod: 6, endPeriod: 7, weeks: Array(1...16), colorHex: "FF7A59", credits: 4, examDate: exam(18, weekday: 1), notes: "基尔霍夫定律、戴维南定理、正弦稳态。"),
            Course(name: "电路原理", teacher: "王强", classroom: "实验楼 C305", weekday: 4, startPeriod: 6, endPeriod: 7, weeks: Array(1...16), colorHex: "FF7A59", credits: 4, examDate: exam(18, weekday: 1), notes: "实验课隔周进行。"),
            Course(name: "程序设计基础(C)", teacher: "陈晨", classroom: "信息楼 D402", weekday: 3, startPeriod: 6, endPeriod: 8, weeks: Array(1...16), colorHex: "22A67A", credits: 3, examDate: exam(17, weekday: 3), notes: "C 语言，课程设计占 30%。"),
            Course(name: "大学物理", teacher: "刘洋", classroom: "一教 A203", weekday: 2, startPeriod: 9, endPeriod: 10, weeks: Array(1...16), colorHex: "2AA7C8", credits: 4, examDate: exam(18, weekday: 3), notes: "力学与电磁学。"),
            Course(name: "大学物理", teacher: "刘洋", classroom: "一教 A203", weekday: 4, startPeriod: 9, endPeriod: 10, weeks: Array(1...16), colorHex: "2AA7C8", credits: 4, examDate: exam(18, weekday: 3), notes: "力学与电磁学。"),
            Course(name: "工程制图", teacher: "赵磊", classroom: "三教 E101", weekday: 3, startPeriod: 1, endPeriod: 2, weeks: Array(1...16), colorHex: "F0A43A", credits: 3, notes: "带好圆规与丁字尺。"),
            Course(name: "工程制图", teacher: "赵磊", classroom: "三教 E101", weekday: 5, startPeriod: 6, endPeriod: 7, weeks: Array(1...16), colorHex: "F0A43A", credits: 3, notes: "带好圆规与丁字尺。"),
            Course(name: "体育(三)", teacher: "孙浩", classroom: "风雨操场", weekday: 5, startPeriod: 3, endPeriod: 4, weeks: Array(1...16), colorHex: "6C7A92", credits: 1, notes: "篮球模块，穿运动鞋。"),
            Course(name: "形势与政策", teacher: "周宁", classroom: "四教 F201", weekday: 5, startPeriod: 1, endPeriod: 2, weeks: Array(1...8), colorHex: "E45C8C", credits: 1, notes: "前八周结课。")
        ]

        let resources: [LearningResource] = [
            LearningResource(title: "高等数学 · 同步辅导与习题", urlString: "https://www.zhihuishu.com", provider: .zhihuishu, courseName: "高等数学 A(上)", note: "智慧树共享课，配合教材章节复习。", lastOpenedAt: date(-1, hour: 21), isFavorite: true),
            LearningResource(title: "大学英语(三) · 课程空间", urlString: "https://i.chaoxing.com", provider: .chaoxing, courseName: "大学英语(三)", note: "学习通班级资料、听力音频与作业。", isFavorite: true),
            LearningResource(title: "电路原理 · 国家精品课", urlString: "https://www.icourse163.org", provider: .mooc, courseName: "电路原理", note: "中国大学MOOC，适合考前刷一遍。"),
            LearningResource(title: "C 语言程序设计 · 实验指导", urlString: "https://i.chaoxing.com", provider: .chaoxing, courseName: "程序设计基础(C)", note: "实验课代码模板与提交入口。")
        ]

        let planID = UUID()
        let plan = StudyPlan(
            id: planID,
            title: "高等数学 · 期末冲刺",
            courseName: "高等数学 A(上)",
            examDate: date(45, hour: 9),
            stages: [
                StudyStage(title: "诊断", detail: "用一套真题定位薄弱章节，整理错题清单。", startDate: date(0, hour: 9), endDate: date(4, hour: 21), symbol: "stethoscope"),
                StudyStage(title: "基础回顾", detail: "按章节过一遍极限、导数、不定积分与定积分。", startDate: date(5, hour: 9), endDate: date(18, hour: 21), symbol: "books.vertical.fill"),
                StudyStage(title: "专题突破", detail: "中值定理、级数、微分方程三大专题各做 20 题。", startDate: date(19, hour: 9), endDate: date(33, hour: 21), symbol: "target"),
                StudyStage(title: "模拟冲刺", detail: "隔天一套模拟卷，严格计时并复盘。", startDate: date(34, hour: 9), endDate: date(45, hour: 9), symbol: "flag.checkered")
            ]
        )

        let todos: [TodoItem] = [
            TodoItem(title: "完成高数第 10 章习题", detail: "定积分应用，重点做 10.3 与 10.5。", dueDate: date(0, hour: 21), priority: .high, courseName: "高等数学 A(上)", estimatedMinutes: 60, planID: planID, stageTitle: "基础回顾"),
            TodoItem(title: "英语 Unit 8 听力精听", detail: "听写 + 跟读，整理 10 个生词。", dueDate: date(1, hour: 20), priority: .normal, courseName: "大学英语(三)", estimatedMinutes: 40),
            TodoItem(title: "电路实验报告", detail: "戴维南定理仿真与误差分析。", dueDate: date(3, hour: 22), priority: .high, courseName: "电路原理", estimatedMinutes: 90),
            TodoItem(title: "复习线性代数第 3 章", detail: "向量组的线性相关性，做课后 12 题。", dueDate: date(5, hour: 21), priority: .normal, courseName: "线性代数", estimatedMinutes: 50),
            TodoItem(title: "提交工程制图作业", detail: "三视图与剖视图各一张。", dueDate: date(2, hour: 18), priority: .normal, courseName: "工程制图", estimatedMinutes: 45),
            TodoItem(title: "体育校园跑打卡", detail: "已完成 2 公里。", dueDate: date(-1, hour: 19), priority: .low, courseName: "体育(三)", isDone: true, estimatedMinutes: 20)
        ]

        return AppData(courses: courses, resources: resources, todos: todos, plans: [plan], settings: settings)
    }
}
