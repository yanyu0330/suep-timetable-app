import Foundation

// MARK: - Parsed result

struct ParsedCourse: Identifiable, Hashable {
    var id = UUID()
    var name: String
    var teacher: String
    var classroom: String
    var weekday: Int
    var startPeriod: Int
    var endPeriod: Int
    var weeks: [Int]
    var colorHex: String
    var source: String

    var weekdayName: String {
        ["周一", "周二", "周三", "周四", "周五", "周六", "周日"][max(0, min(6, weekday - 1))]
    }

    var periodText: String {
        startPeriod == endPeriod ? "第\(startPeriod)节" : "第\(startPeriod)-\(endPeriod)节"
    }

    var weeksText: String { WeekFormat.compact(weeks) }

    func asCourse() -> Course {
        Course(
            name: name,
            teacher: teacher,
            classroom: classroom,
            weekday: weekday,
            startPeriod: startPeriod,
            endPeriod: endPeriod,
            weeks: weeks,
            colorHex: colorHex,
            notes: source.isEmpty ? "" : "导入来源：\(source)"
        )
    }
}

struct EAMSParseResult {
    var ok: Bool
    var message: String
    var courses: [ParsedCourse]
    var rawCellCount: Int
    var debug: String?
}

private struct EAMSRawCell: Codable {
    var weekday: Int
    var start: Int
    var end: Int
    var text: String
}

private struct EAMSRawPayload: Codable {
    var ok: Bool?
    var message: String?
    var title: String?
    var url: String?
    var debug: String?
    var count: Int?
    var courses: [EAMSRawCell]?
}

// MARK: - Parser

enum TimetableParser {
    private static let weekExpression = #"第?\s*\d{1,2}(?:\s*[-~至到]\s*\d{1,2})?(?:\s*[,，、]\s*\d{1,2}(?:\s*[-~至到]\s*\d{1,2})?)*\s*周(?:\s*[\(（]?[单双][\)）]?)?"#
    private static let periodExpression = #"第?\s*(\d{1,2})\s*[-~至到]\s*(\d{1,2})\s*节"#
    private static let singlePeriodExpression = #"第?\s*(\d{1,2})\s*节"#
    private static let weekdayExpression = #"(?:周|星期)\s*([一二三四五六日天1-7])"#

    // MARK: EAMS payload

    static func parseEAMSPayload(_ raw: String, totalWeeks: Int) -> EAMSParseResult {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let data = trimmed.data(using: .utf8) else {
            return EAMPSFailure("没有收到教务系统返回的数据。")
        }
        do {
            let payload = try JSONDecoder().decode(EAMSRawPayload.self, from: data)
            if payload.ok == false {
                return EAMPSFailure(payload.message ?? "教务系统页面尚未加载完成，请等待课表出现后重试。", debug: payload.debug)
            }
            let cells = payload.courses ?? []
            var courses: [ParsedCourse] = []
            for cell in cells {
                let weekday = max(1, min(7, cell.weekday))
                let start = max(1, min(13, cell.start))
                let end = max(start, min(13, cell.end))
                courses.append(contentsOf: parseCell(
                    cell.text,
                    weekday: weekday,
                    startPeriod: start,
                    endPeriod: end,
                    totalWeeks: totalWeeks,
                    source: "教务系统 \(payload.title ?? "")".trimmingCharacters(in: .whitespaces)
                ))
            }
            let unique = dedupe(courses)
            if unique.isEmpty {
                let detail = payload.debug ?? "页面里没有识别到课程单元格。"
                return EAMPSFailure("识别到 \(cells.count) 个课程格，但没有解析出课程。请确认已打开“我的课程表”页面。\n\(detail)", rawCellCount: cells.count, debug: payload.debug)
            }
            return EAMSParseResult(ok: true, message: "识别到 \(unique.count) 门次课程", courses: unique, rawCellCount: cells.count, debug: payload.debug)
        } catch {
            return EAMPSFailure("无法解析教务系统数据：\(error.localizedDescription)")
        }
    }

    private static func EAMPSFailure(_ message: String, rawCellCount: Int = 0, debug: String? = nil) -> EAMSParseResult {
        EAMSParseResult(ok: false, message: message, courses: [], rawCellCount: rawCellCount, debug: debug)
    }

    // MARK: Cell text

    static func parseCell(
        _ text: String,
        weekday: Int,
        startPeriod: Int,
        endPeriod: Int,
        totalWeeks: Int,
        source: String
    ) -> [ParsedCourse] {
        let normalized = normalize(text)
        guard !normalized.isEmpty else { return [] }

        var chunks = normalized.components(separatedBy: "\n\n")
        if chunks.count == 1 {
            chunks = splitByDashLine(normalized)
        }
        var result: [ParsedCourse] = []
        for chunk in chunks {
            let cleaned = chunk.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !cleaned.isEmpty else { continue }
            if let course = parseChunk(
                cleaned,
                weekday: weekday,
                startPeriod: startPeriod,
                endPeriod: endPeriod,
                totalWeeks: totalWeeks,
                source: source
            ) {
                result.append(course)
            }
        }
        return result
    }

    private static func splitByDashLine(_ text: String) -> [String] {
        let pattern = #"\n\s*[-—–]{3,}\s*\n"#
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return [text] }
        let range = NSRange(text.startIndex..<text.endIndex, in: text)
        let parts = regex.stringByReplacingMatches(in: text, options: [], range: range, withTemplate: "\n\n")
        return parts.components(separatedBy: "\n\n")
    }

    private static func parseChunk(
        _ chunk: String,
        weekday: Int,
        startPeriod: Int,
        endPeriod: Int,
        totalWeeks: Int,
        source: String
    ) -> ParsedCourse? {
        let rawLines = chunk.components(separatedBy: .newlines)
        let lines = rawLines.map(cleanLine).filter { !$0.isEmpty && !isNoise($0) }
        guard !lines.isEmpty else { return nil }

        var used = Set<Int>()
        var weekText = ""
        var classroom = ""

        for (index, line) in lines.enumerated() {
            if weekText.isEmpty, containsWeekExpression(line) {
                weekText = line
                used.insert(index)
                continue
            }
            if classroom.isEmpty, isRoom(line) {
                classroom = cleanRoom(line)
                used.insert(index)
            }
        }

        var name = ""
        var nameIndex: Int?
        for (index, line) in lines.enumerated() {
            guard !used.contains(index) else { continue }
            if isCourseCode(line) || isWeekLine(line) { continue }
            name = cleanCourseName(line)
            nameIndex = index
            break
        }
        guard !name.isEmpty else { return nil }

        var teacher = ""
        for (index, line) in lines.enumerated() where index != nameIndex && !used.contains(index) {
            if isTeacher(line) {
                teacher = cleanTeacher(line)
                used.insert(index)
                break
            }
        }

        if classroom.isEmpty {
            for (index, line) in lines.enumerated() where index != nameIndex && !used.contains(index) {
                if isRoom(line) {
                    classroom = cleanRoom(line)
                    used.insert(index)
                    break
                }
            }
        }

        let weeks = parseWeeks(weekText.isEmpty ? chunk : weekText, totalWeeks: totalWeeks)
        return ParsedCourse(
            name: name,
            teacher: teacher,
            classroom: classroom,
            weekday: max(1, min(7, weekday)),
            startPeriod: max(1, min(13, startPeriod)),
            endPeriod: max(startPeriod, min(13, endPeriod)),
            weeks: weeks,
            colorHex: CoursePalette.color(forName: name),
            source: source
        )
    }

    // MARK: Paste text

    static func parsePaste(_ text: String, totalWeeks: Int) -> [ParsedCourse] {
        let lines = text.components(separatedBy: .newlines)
        var result: [ParsedCourse] = []
        for raw in lines {
            let line = cleanLine(raw)
            guard !line.isEmpty else { continue }
            if line.contains("课程名称") && (line.contains("教师") || line.contains("老师")) { continue }
            if line.contains("上课周") && line.contains("教室") && line.contains("教师") { continue }
            if let course = parseLooseLine(line, totalWeeks: totalWeeks) {
                result.append(course)
            }
        }
        return dedupe(result)
    }

    private static func parseLooseLine(_ line: String, totalWeeks: Int) -> ParsedCourse? {
        guard let weekday = weekdayValue(from: line) else { return nil }
        guard let periods = periodRange(from: line) else { return nil }

        var working = line
        let weeks = parseWeeks(line, totalWeeks: totalWeeks)

        working = removeRegex(weekdayExpression, from: working)
        working = removeRegex(periodExpression, from: working)
        working = removeRegex(singlePeriodExpression, from: working)
        working = removeRegex(weekExpression, from: working)
        working = working.replacingOccurrences(of: "第", with: " ")
        working = working.replacingOccurrences(of: "节", with: " ")
        working = working.replacingOccurrences(of: "上课", with: " ")

        let separators = CharacterSet(charactersIn: "|\t,，;；")
        var tokens = working.components(separatedBy: separators)
            .map(cleanLine)
            .filter { !$0.isEmpty && !isNoise($0) }

        if tokens.count == 1 {
            let pieces = tokens[0].components(separatedBy: " ")
                .map(cleanLine)
                .filter { !$0.isEmpty && !isNoise($0) }
            if pieces.count > 1 { tokens = pieces }
        }

        guard !tokens.isEmpty else { return nil }

        var name = ""
        var teacher = ""
        var classroom = ""

        if tokens.count >= 4 {
            if tokens[1].contains("(") || tokens[1].contains("（") || tokens[1].count <= 2 {
                name = tokens[0] + " " + tokens[1]
                teacher = tokens[2]
                classroom = tokens[3]
            } else {
                name = tokens[0]
                teacher = tokens[1]
                classroom = tokens[2]
            }
        } else if tokens.count == 3 {
            name = tokens[0]
            teacher = tokens[1]
            classroom = tokens[2]
        } else if tokens.count == 2 {
            name = tokens[0]
            teacher = tokens[1]
        } else {
            name = tokens[0]
        }

        name = cleanCourseName(name)
        teacher = cleanTeacher(teacher)
        classroom = cleanRoom(classroom)
        guard !name.isEmpty else { return nil }

        return ParsedCourse(
            name: name,
            teacher: teacher,
            classroom: classroom,
            weekday: weekday,
            startPeriod: periods.0,
            endPeriod: periods.1,
            weeks: weeks,
            colorHex: CoursePalette.color(forName: name),
            source: "粘贴导入"
        )
    }

    // MARK: Weeks

    static func parseWeeks(_ text: String, totalWeeks: Int) -> [Int] {
        let limit = max(1, totalWeeks)
        let normalized = normalizeWidth(text)
        let weekLines = normalized.components(separatedBy: .newlines).filter { $0.contains("周") }
        let searchText = weekLines.isEmpty ? normalized : weekLines.joined(separator: " ")
        let matches = regexMatches(weekExpression, in: searchText)
        var values = Set<Int>()

        for match in matches {
            let fragment = substring(searchText, match.range)
            let rangeMatches = regexMatches(#"(\d{1,2})\s*[-~至到]\s*(\d{1,2})"#, in: fragment)
            if !rangeMatches.isEmpty {
                for rangeMatch in rangeMatches {
                    let start = Int(substring(fragment, rangeMatch.range(at: 1))) ?? 0
                    let end = Int(substring(fragment, rangeMatch.range(at: 2))) ?? 0
                    if start > 0 && end >= start {
                        for week in start...min(end, 60) where week <= limit { values.insert(week) }
                    }
                }
                let withoutRanges = removeRegex(#"\d{1,2}\s*[-~至到]\s*\d{1,2}"#, from: fragment)
                for single in regexMatches(#"\d{1,2}"#, in: withoutRanges) {
                    if let week = Int(substring(withoutRanges, single.range)), week > 0, week <= limit {
                        values.insert(week)
                    }
                }
            } else {
                for single in regexMatches(#"\d{1,2}"#, in: fragment) {
                    if let week = Int(substring(fragment, single.range)), week > 0, week <= limit {
                        values.insert(week)
                    }
                }
            }
        }

        if values.isEmpty, searchText.contains("全周") {
            values = Set(1...min(16, limit))
        }
        if values.isEmpty {
            values = Set(1...min(16, limit))
        }

        let full = normalized.replacingOccurrences(of: " ", with: "")
        let isOdd = (full.contains("单周") || full.contains("(单)") || full.contains("（单）")) && !full.contains("单双")
        let isEven = (full.contains("双周") || full.contains("(双)") || full.contains("（双）")) && !full.contains("单双")
        if isOdd { values = values.filter { $0 % 2 == 1 } }
        if isEven { values = values.filter { $0 % 2 == 0 } }

        let sorted = values.sorted()
        return sorted.isEmpty ? Array(1...min(16, limit)) : sorted
    }

    // MARK: Small helpers

    private static func normalize(_ text: String) -> String {
        text
            .replacingOccurrences(of: "\r\n", with: "\n")
            .replacingOccurrences(of: "\r", with: "\n")
            .replacingOccurrences(of: "\u{00a0}", with: " ")
            .replacingOccurrences(of: "&nbsp;", with: " ")
            .replacingOccurrences(of: "\t", with: " ")
    }

    private static func normalizeWidth(_ text: String) -> String {
        let map: [Character: Character] = [
            "０": "0", "１": "1", "２": "2", "３": "3", "４": "4",
            "５": "5", "６": "6", "７": "7", "８": "8", "９": "9",
            "－": "-", "—": "-", "–": "-", "～": "~", "，": ",", "、": ","
        ]
        return String(text.map { map[$0] ?? $0 })
    }

    private static func cleanLine(_ line: String) -> String {
        line
            .replacingOccurrences(of: "\u{00a0}", with: " ")
            .replacingOccurrences(of: "&nbsp;", with: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func isNoise(_ line: String) -> Bool {
        let noise: Set<String> = ["上午", "下午", "晚上", "时间", "节次", "课程", "备注", "选课"]
        if noise.contains(line) { return true }
        if line.range(of: #"^第?\d{1,2}节$"#, options: .regularExpression) != nil { return true }
        if line.range(of: #"^\d{1,2}:\d{2}"#, options: .regularExpression) != nil { return true }
        return false
    }

    private static func isWeekLine(_ line: String) -> Bool {
        containsWeekExpression(line) && !line.contains("星期")
    }

    private static func isCourseCode(_ line: String) -> Bool {
        if line.range(of: #"^[\(（]?\d{4}-\d{4}"#, options: .regularExpression) != nil { return true }
        if line.range(of: #"^[A-Z]{1,3}\d{5,}"#, options: .regularExpression) != nil { return true }
        if line.range(of: #"^[\(（]?[A-Z0-9]{2,}[-\)）]"#, options: .regularExpression) != nil,
           line.range(of: #"\d"#, options: .regularExpression) != nil {
            return true
        }
        return false
    }

    private static func isRoom(_ line: String) -> Bool {
        if line.contains("教师") || line.contains("老师") { return false }
        if ["教室", "地点", "上课地点", "场地"].contains(where: { line.hasPrefix($0) }) { return true }
        let hasDigit = line.range(of: #"\d"#, options: .regularExpression) != nil
        let venueWords = ["楼", "室", "场", "馆", "校区", "中心", "教"]
        if hasDigit, venueWords.contains(where: { line.contains($0) }) { return true }
        if ["操场", "体育馆", "报告厅", "剧场", "礼堂", "机房"].contains(where: { line.contains($0) }) { return true }
        if line.range(of: #"^[A-Za-z]?\d{2,4}$"#, options: .regularExpression) != nil { return true }
        if line.range(of: #"^[A-Za-z]{1,3}\d{2,4}$"#, options: .regularExpression) != nil { return true }
        return false
    }

    private static func cleanRoom(_ line: String) -> String {
        var value = line
        for prefix in ["上课地点：", "上课地点:", "地点：", "地点:", "教室：", "教室:", "场地：", "场地:"] {
            if value.hasPrefix(prefix) {
                value.removeFirst(prefix.count)
            }
        }
        return value.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func isTeacher(_ line: String) -> Bool {
        if line.contains("教师") || line.contains("老师") { return true }
        let chinese = line.filter { $0.unicodeScalars.allSatisfy { (0x4E00...0x9FFF).contains($0.value) } }
        return chinese.count == line.count && (2...4).contains(line.count)
    }

    private static func cleanTeacher(_ line: String) -> String {
        line
            .replacingOccurrences(of: "教师：", with: "")
            .replacingOccurrences(of: "教师:", with: "")
            .replacingOccurrences(of: "老师：", with: "")
            .replacingOccurrences(of: "老师:", with: "")
            .replacingOccurrences(of: "教师", with: "")
            .replacingOccurrences(of: "老师", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func cleanCourseName(_ line: String) -> String {
        var value = line
        for prefix in ["课程名称：", "课程名称:", "课程：", "课程:", "名称：", "名称:"] {
            if value.hasPrefix(prefix) { value.removeFirst(prefix.count) }
        }
        value = removeRegex(#"\(\s*\d{4}-\d{4}[^\)]*\)"#, from: value)
        value = removeRegex(#"[\(（]\s*[A-Z0-9]{5,}[-\)）][^\)）]*"#, from: value)
        value = value.replacingOccurrences(of: "＊", with: "")
        value = value.replacingOccurrences(of: "*", with: "")
        value = value.trimmingCharacters(in: .whitespacesAndNewlines)
        if value.count > 40 { value = String(value.prefix(40)) }
        return value
    }

    private static func weekdayValue(from line: String) -> Int? {
        let matches = regexMatches(weekdayExpression, in: line)
        guard let match = matches.first else { return nil }
        let token = substring(line, match.range(at: 1))
        if let number = Int(token) { return max(1, min(7, number)) }
        switch token {
        case "一": return 1
        case "二": return 2
        case "三": return 3
        case "四": return 4
        case "五": return 5
        case "六": return 6
        case "日", "天": return 7
        default: return nil
        }
    }

    private static func periodRange(from line: String) -> (Int, Int)? {
        let rangeMatches = regexMatches(periodExpression, in: line)
        if let match = rangeMatches.first,
           let start = Int(substring(line, match.range(at: 1))),
           let end = Int(substring(line, match.range(at: 2))),
           start > 0, end >= start {
            return (min(start, 13), min(max(start, end), 13))
        }
        let singleMatches = regexMatches(singlePeriodExpression, in: line)
        if let match = singleMatches.first, let value = Int(substring(line, match.range(at: 1))), value > 0 {
            return (min(value, 13), min(value, 13))
        }
        return nil
    }

    private static func containsWeekExpression(_ text: String) -> Bool {
        !regexMatches(weekExpression, in: text).isEmpty
    }

    private static func dedupe(_ courses: [ParsedCourse]) -> [ParsedCourse] {
        var seen = Set<String>()
        var result: [ParsedCourse] = []
        for course in courses {
            let key = "\(course.name.lowercased())|\(course.weekday)|\(course.startPeriod)|\(course.endPeriod)|\(course.weeks.map(String.init).joined(separator: ","))"
            if seen.insert(key).inserted {
                result.append(course)
            }
        }
        return result.sorted {
            if $0.weekday != $1.weekday { return $0.weekday < $1.weekday }
            if $0.startPeriod != $1.startPeriod { return $0.startPeriod < $1.startPeriod }
            return $0.name < $1.name
        }
    }

    private static func regexMatches(_ pattern: String, in text: String) -> [NSTextCheckingResult] {
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else { return [] }
        return regex.matches(in: text, range: NSRange(text.startIndex..<text.endIndex, in: text))
    }

    private static func substring(_ text: String, _ range: NSRange) -> String {
        guard let swiftRange = Range(range, in: text) else { return "" }
        return String(text[swiftRange])
    }

    private static func removeRegex(_ pattern: String, from text: String) -> String {
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else { return text }
        let range = NSRange(text.startIndex..<text.endIndex, in: text)
        return regex.stringByReplacingMatches(in: text, options: [], range: range, withTemplate: " ")
    }
}
