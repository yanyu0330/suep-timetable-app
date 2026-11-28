import Foundation

@main
struct ParserCheck {
    static func show(_ label: String, _ courses: [ParsedCourse]) {
        print("== \(label) count=\(courses.count)")
        for c in courses {
            print("  name=\(c.name) teacher=\(c.teacher) room=\(c.classroom) day=\(c.weekday) \(c.startPeriod)-\(c.endPeriod) weeks=\(c.weeksText)")
        }
    }

    static func main() {
        show("A", TimetableParser.parseCell("高等数学 A(上)\n张明\n一教 A101\n1-16周", weekday: 1, startPeriod: 1, endPeriod: 2, totalWeeks: 20, source: "test"))
        show("B", TimetableParser.parseCell("大学物理\n刘洋\n一教 A203\n1-16周(单)", weekday: 2, startPeriod: 3, endPeriod: 4, totalWeeks: 20, source: "test"))
        show("C", TimetableParser.parseCell("课程：电路原理\n教师：王强\n教室：实验楼 C305\n周次：1-8周,10-16周", weekday: 4, startPeriod: 6, endPeriod: 7, totalWeeks: 20, source: "test"))
        show("D", TimetableParser.parseCell("程序设计基础(C)\n陈晨\n信息楼 D402\n第3-16周", weekday: 3, startPeriod: 6, endPeriod: 8, totalWeeks: 20, source: "test"))

        let object: [String: Any] = [
            "ok": true,
            "title": "2026-2027学年第一学期",
            "courses": [
                ["weekday": 1, "start": 1, "end": 2, "text": "高等数学 A(上)\n张明\n一教 A101\n1-16周"],
                ["weekday": 2, "start": 3, "end": 4, "text": "大学物理\n刘洋\n一教 A203\n1-16周"]
            ]
        ]
        let data = try! JSONSerialization.data(withJSONObject: object)
        let payload = String(data: data, encoding: .utf8)!
        let res = TimetableParser.parseEAMSPayload(payload, totalWeeks: 20)
        print("== EAMS ok=\(res.ok) msg=\(res.message) count=\(res.courses.count)")
        for c in res.courses { print("  \(c.name) / \(c.teacher) / \(c.classroom) / \(c.weeksText)") }

        let paste = TimetableParser.parsePaste("高等数学 A(上) | 张明 | 一教 A101 | 周一 1-2节 | 1-16周", totalWeeks: 20)
        show("PASTE", paste)
        show("E", TimetableParser.parseCell("电磁场与电磁波\n王强\n三教 E101\n1-16周", weekday: 5, startPeriod: 3, endPeriod: 4, totalWeeks: 20, source: "test"))
        show("F", TimetableParser.parseCell("大学物理实验\n刘洋\n实验楼 C305\n1-16周", weekday: 5, startPeriod: 6, endPeriod: 7, totalWeeks: 20, source: "test"))
    }
}
