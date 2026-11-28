import Foundation
import ImageIO
import UIKit
import Vision

// MARK: - OCR line

struct OCRTextLine: Identifiable, Hashable, Sendable {
    let id: UUID
    let text: String
    /// Vision 归一化坐标，原点在左下角。
    let box: CGRect

    init(id: UUID = UUID(), text: String, box: CGRect) {
        self.id = id
        self.text = text
        self.box = box
    }

    var center: CGPoint { CGPoint(x: box.midX, y: box.midY) }
}

struct OCRParseResult {
    var courses: [ParsedCourse]
    var rawText: String
    var debug: String
    var usedGrid: Bool
}

enum TimetableOCRError: LocalizedError {
    case invalidImage
    case noText

    var errorDescription: String? {
        switch self {
        case .invalidImage: return "这张图片无法读取，请换一张课表截图。"
        case .noText: return "图片里没有识别到文字。请确认截图清晰、课表没有被裁掉。"
        }
    }
}

enum TimetableOCR {
    private struct GridItem {
        let text: String
        let y: CGFloat
        let row: Int
    }

    private struct SessionDraft {
        var name: String
        var teacher: String
        var rooms: [String]
        var weekday: Int
        var start: Int
        var end: Int
        var weeks: Set<Int>
        var hasRoom: Bool

        var roomText: String { rooms.joined(separator: " / ") }
    }

    // MARK: Vision

    static func recognize(imageData: Data) async throws -> [OCRTextLine] {
        try await Task.detached(priority: .userInitiated) {
            guard let image = UIImage(data: imageData),
                  let cgImage = image.cgImage else {
                throw TimetableOCRError.invalidImage
            }

            let request = VNRecognizeTextRequest()
            request.recognitionLevel = .accurate
            request.usesLanguageCorrection = true
            request.recognitionLanguages = ["zh-Hans", "en-US"]
            request.minimumTextHeight = 0.006

            let handler = VNImageRequestHandler(
                cgImage: cgImage,
                orientation: cgOrientation(image.imageOrientation),
                options: [:]
            )
            try handler.perform([request])

            let observations = request.results ?? []
            var lines: [OCRTextLine] = []
            for observation in observations {
                guard let candidate = observation.topCandidates(1).first else { continue }
                let text = candidate.string.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !text.isEmpty else { continue }
                lines.append(OCRTextLine(text: text, box: observation.boundingBox))
            }
            if lines.isEmpty { throw TimetableOCRError.noText }
            return lines
        }.value
    }

    private static func cgOrientation(_ orientation: UIImage.Orientation) -> CGImagePropertyOrientation {
        switch orientation {
        case .up: return .up
        case .down: return .down
        case .left: return .left
        case .right: return .right
        case .upMirrored: return .upMirrored
        case .downMirrored: return .downMirrored
        case .leftMirrored: return .leftMirrored
        case .rightMirrored: return .rightMirrored
        @unknown default: return .up
        }
    }

    // MARK: Timetable grid

    static func parse(lines: [OCRTextLine], totalWeeks: Int) -> OCRParseResult {
        let sorted = lines
            .filter { !$0.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
            .sorted { lhs, rhs in
                if abs(lhs.center.y - rhs.center.y) > 0.008 {
                    return lhs.center.y > rhs.center.y
                }
                return lhs.center.x < rhs.center.x
            }
        let rawText = sorted.map(\.text).joined(separator: "\n")
        guard !sorted.isEmpty else {
            return OCRParseResult(courses: [], rawText: rawText, debug: "没有文字", usedGrid: false)
        }

        let headers = dayHeaders(in: sorted)
        guard headers.count >= 4 else {
            let fallback = TimetableParser.parsePaste(rawText, totalWeeks: totalWeeks)
            return OCRParseResult(
                courses: fallback,
                rawText: rawText,
                debug: "lines=\(sorted.count) headers=\(headers.count) fallbackText=\(fallback.count)",
                usedGrid: false
            )
        }

        let gaps = zip(headers, headers.dropFirst()).map { $1.x - $0.x }.filter { $0 > 0.01 }
        guard let columnGap = median(gaps), columnGap > 0.03 else {
            let fallback = TimetableParser.parsePaste(rawText, totalWeeks: totalWeeks)
            return OCRParseResult(
                courses: fallback,
                rawText: rawText,
                debug: "lines=\(sorted.count) headers=\(headers.count) badGap",
                usedGrid: false
            )
        }

        let headerBottom = headers.map(\.y).min() ?? 0.85
        let gridTop = headerBottom - 0.012
        let leftBoundary = headers[0].x - columnGap * 0.5

        let rowLabels = periodRows(in: sorted, leftBoundary: leftBoundary, gridTop: gridTop)
        let rows: [(period: Int, y: CGFloat)]
        if rowLabels.count >= 5 {
            rows = rowLabels
        } else {
            let bottom: CGFloat = 0.035
            let step = max(0.01, (gridTop - bottom) / 13)
            rows = (0..<13).map { index in
                (period: index + 1, y: gridTop - step * (CGFloat(index) + 0.5))
            }
        }

        let rowGaps = zip(rows, rows.dropFirst()).map { abs($0.y - $1.y) }.filter { $0 > 0.001 }
        let rowSpacing = median(rowGaps) ?? 0.05
        let bottomLimit = (rows.last?.y ?? 0.05) - rowSpacing * 0.55

        var buckets: [[GridItem]] = Array(repeating: [], count: headers.count)
        for line in sorted {
            let center = line.center
            guard center.y < gridTop, center.y >= bottomLimit else { continue }
            guard center.x >= leftBoundary else { continue }
            if containsDayToken(line.text) { continue }
            let text = line.text.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !isNoise(text), !isPageChrome(text) else { continue }
            guard let column = nearestColumn(center.x, headers: headers, gap: columnGap) else { continue }
            guard let row = rowIndex(for: center.y, rows: rows) else { continue }
            buckets[column].append(GridItem(text: text, y: center.y, row: row))
        }

        var drafts: [SessionDraft] = []
        var entryCount = 0
        for column in buckets.indices {
            let items = buckets[column].sorted { $0.y > $1.y }
            let entries = courseEntries(in: items)
            entryCount += entries.count
            let weekday = headers[column].day
            var columnDrafts: [SessionDraft] = []
            for entry in entries {
                if let draft = parseEntry(entry, weekday: weekday, totalWeeks: totalWeeks) {
                    columnDrafts.append(draft)
                }
            }
            columnDrafts = mergeSameCourse(columnDrafts, totalWeeks: totalWeeks)
            columnDrafts = mergeCellPairs(columnDrafts)
            drafts.append(contentsOf: columnDrafts)
        }

        // 同一门课在不同星期出现时，OCR 可能只把其中一格里的教师/教室认对；用同名列补齐。
        let snapshot = drafts
        for index in drafts.indices {
            if drafts[index].teacher.isEmpty,
               let peer = snapshot.first(where: { $0.name == drafts[index].name && !$0.teacher.isEmpty }) {
                drafts[index].teacher = peer.teacher
            }
            if drafts[index].rooms.isEmpty,
               let peer = snapshot.first(where: { $0.name == drafts[index].name && !$0.rooms.isEmpty }) {
                drafts[index].rooms = peer.rooms
                drafts[index].hasRoom = true
            }
        }

        var courses = drafts.map { draft in
            ParsedCourse(
                name: draft.name,
                teacher: draft.teacher,
                classroom: draft.roomText,
                weekday: max(1, min(7, draft.weekday)),
                startPeriod: max(1, min(13, draft.start)),
                endPeriod: max(draft.start, min(13, draft.end)),
                weeks: draft.weeks.sorted(),
                colorHex: CoursePalette.color(forName: draft.name),
                source: "图片识别"
            )
        }
        courses = cleaned(courses)
        courses = mergeSameSessions(courses)

        if courses.isEmpty {
            let fallback = TimetableParser.parsePaste(rawText, totalWeeks: totalWeeks)
            return OCRParseResult(
                courses: fallback,
                rawText: rawText,
                debug: "lines=\(sorted.count) headers=\(headers.count) rows=\(rows.count) entries=\(entryCount) fallbackText=\(fallback.count)",
                usedGrid: false
            )
        }

        return OCRParseResult(
            courses: courses,
            rawText: rawText,
            debug: "lines=\(sorted.count) headers=\(headers.count) rows=\(rows.count) entries=\(entryCount) courses=\(courses.count)",
            usedGrid: true
        )
    }

    // MARK: Headers / rows

    private static func dayHeaders(in lines: [OCRTextLine]) -> [(day: Int, x: CGFloat, y: CGFloat)] {
        var chosen: [Int: (x: CGFloat, y: CGFloat)] = [:]
        for line in lines where line.center.y > 0.45 {
            for token in headerTokens(in: line) {
                if let existing = chosen[token.day] {
                    if line.center.y > existing.y {
                        chosen[token.day] = (token.x, line.center.y)
                    }
                } else {
                    chosen[token.day] = (token.x, line.center.y)
                }
            }
        }
        if chosen.count < 7 {
            for line in lines where chosen.count < 7 {
                for token in headerTokens(in: line) where chosen[token.day] == nil {
                    chosen[token.day] = (token.x, line.center.y)
                }
            }
        }
        // 表头可能只识别出「三 四 五 六 日」，用已知星期之间的列距补齐周一、周二。
        if chosen.count >= 2, chosen.count < 7 {
            let sortedDays = chosen.keys.sorted()
            let gaps = zip(sortedDays, sortedDays.dropFirst()).compactMap { lhs, rhs -> CGFloat? in
                guard let left = chosen[lhs], let right = chosen[rhs], rhs > lhs else { return nil }
                return (right.x - left.x) / CGFloat(rhs - lhs)
            }
            if let gap = median(gaps), gap > 0.01, let anchorDay = sortedDays.first, let anchor = chosen[anchorDay] {
                for day in 1...7 where chosen[day] == nil {
                    chosen[day] = (anchor.x + gap * CGFloat(day - anchorDay), anchor.y)
                }
            }
        }
        return chosen
            .map { (day: $0.key, x: $0.value.x, y: $0.value.y) }
            .sorted { $0.x < $1.x }
    }

    /// 有些课表截图会把「周一 周二 周三」识别成一行；按这一行的宽度均分，补回每一天的列位置。
    private static func headerTokens(in line: OCRTextLine) -> [(day: Int, x: CGFloat)] {
        let raw = line.text
        let compact = raw
            .replacingOccurrences(of: " ", with: "")
            .replacingOccurrences(of: "\u{3000}", with: "")
        if compact.count == 1, let day = chineseDay(compact) {
            return [(day, line.center.x)]
        }
        let pattern = #"(?:周|星期|礼拜)\s*([一二三四五六日天])|\b(mon|tue|wed|thu|fri|sat|sun)[a-z]*\b"#
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else {
            return []
        }
        let ns = raw as NSString
        let matches = regex.matches(in: raw, range: NSRange(location: 0, length: ns.length))
        var days: [Int] = []
        for match in matches {
            if match.range(at: 1).location != NSNotFound,
               let day = chineseDay(ns.substring(with: match.range(at: 1))) {
                days.append(day)
            } else if match.range(at: 2).location != NSNotFound {
                switch ns.substring(with: match.range(at: 2)).lowercased() {
                case "mon": days.append(1)
                case "tue": days.append(2)
                case "wed": days.append(3)
                case "thu": days.append(4)
                case "fri": days.append(5)
                case "sat": days.append(6)
                case "sun": days.append(7)
                default: break
                }
            }
        }
        guard !days.isEmpty else { return [] }
        if days.count == 1 {
            return [(days[0], line.center.x)]
        }

        let increasing = zip(days, days.dropFirst()).allSatisfy { $1 > $0 }
        let resolved = increasing
            ? days
            : days.indices.map { min(7, days[0] + $0) }

        return resolved.enumerated().map { index, day in
            let fraction = (CGFloat(index) + 0.5) / CGFloat(resolved.count)
            return (day, line.box.minX + line.box.width * fraction)
        }
    }

    private static func containsDayToken(_ raw: String) -> Bool {
        raw.range(of: #"(?:周|星期|礼拜)\s*[一二三四五六日天]|\b(mon|tue|wed|thu|fri|sat|sun)"#,
                  options: [.regularExpression, .caseInsensitive]) != nil
    }

    private static func chineseDay(_ value: String) -> Int? {
        switch value {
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

    private static func periodRows(
        in lines: [OCRTextLine],
        leftBoundary: CGFloat,
        gridTop: CGFloat
    ) -> [(period: Int, y: CGFloat)] {
        var rows: [(period: Int, y: CGFloat)] = []
        for line in lines {
            let center = line.center
            guard center.x < leftBoundary, center.y < gridTop, center.y > 0.03 else { continue }
            guard let period = periodLabel(line.text) else { continue }
            if rows.contains(where: { abs($0.y - center.y) < 0.012 }) { continue }
            rows.append((period: period, y: center.y))
        }
        rows.sort { $0.y > $1.y }

        let periods = rows.map(\.period)
        let unique = Set(periods)
        let validNumbers = unique.count == periods.count
            && periods.allSatisfy { (1...13).contains($0) }
        if !validNumbers {
            rows = rows.enumerated().map { (period: $0.offset + 1, y: $0.element.y) }
        }
        return rows
    }

    private static func periodLabel(_ raw: String) -> Int? {
        let text = raw
            .replacingOccurrences(of: " ", with: "")
            .replacingOccurrences(of: "\u{3000}", with: "")
            .replacingOccurrences(of: "第", with: "")
            .replacingOccurrences(of: "节", with: "")
        if let chinese = chinesePeriod(text) { return chinese }
        if let number = firstMatch(#"^(\d{1,2})$"#, in: text).flatMap({ Int($0) }) {
            return (1...13).contains(number) ? number : nil
        }
        if let hourText = firstCapture(1, in: text, pattern: #"(\d{1,2})[:：](\d{2})"#),
           let minuteText = firstCapture(2, in: text, pattern: #"(\d{1,2})[:：](\d{2})"#),
           let hour = Int(hourText), let minute = Int(minuteText) {
            let minutes = hour * 60 + minute
            return ClassPeriod.all.min(by: {
                abs($0.startMinutes - minutes) < abs($1.startMinutes - minutes)
            })?.id
        }
        return nil
    }

    private static func chinesePeriod(_ text: String) -> Int? {
        let map: [String: Int] = [
            "一": 1, "二": 2, "三": 3, "四": 4, "五": 5, "六": 6,
            "七": 7, "八": 8, "九": 9, "十": 10,
            "十一": 11, "十二": 12, "十三": 13
        ]
        return map[text]
    }

    // MARK: Geometry

    private static func nearestColumn(
        _ x: CGFloat,
        headers: [(day: Int, x: CGFloat, y: CGFloat)],
        gap: CGFloat
    ) -> Int? {
        guard let best = headers.enumerated().min(by: {
            abs($0.element.x - x) < abs($1.element.x - x)
        }) else { return nil }
        guard abs(best.element.x - x) <= gap * 0.58 else { return nil }
        return best.offset
    }

    private static func rowIndex(for y: CGFloat, rows: [(period: Int, y: CGFloat)]) -> Int? {
        guard let first = rows.first, let last = rows.last else { return nil }
        let topLimit = first.y + (first.y - (rows.count > 1 ? rows[1].y : first.y - 0.05)) * 0.9
        let bottomLimit = last.y - ((rows.count > 1 ? rows[rows.count - 2].y : last.y + 0.05) - last.y) * 1.2
        guard y <= topLimit, y >= bottomLimit else { return nil }
        if rows.count == 1 { return 0 }
        for index in 0..<(rows.count - 1) {
            let middle = (rows[index].y + rows[index + 1].y) / 2
            if y >= middle { return index }
        }
        return rows.count - 1
    }

    // MARK: Entries

    private static func courseEntries(in items: [GridItem]) -> [[GridItem]] {
        var entries: [[GridItem]] = []
        var current: [GridItem] = []
        var hasName = false

        for item in items {
            if isCourseNameAnchor(item.text) {
                if hasName && !current.isEmpty {
                    entries.append(current)
                    current = []
                    hasName = false
                }
                current.append(item)
                hasName = true
            } else if hasName {
                current.append(item)
            }
        }
        if hasName && !current.isEmpty { entries.append(current) }
        return entries
    }

    private static func isCourseNameAnchor(_ raw: String) -> Bool {
        let text = corrected(raw).trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return false }
        if isRoomLine(text) || isWeeksLine(text) || isPersonName(text) { return false }
        if isNoise(text) || isPageChrome(text) { return false }
        // 教师名被 OCR 折到下一行时，可能出现「南）」这样的尾行；它应归到上一门课。
        if text.range(of: #"^[\u4E00-\u9FA5]{1,4}[)）]$"#, options: .regularExpression) != nil { return false }
        if extractName(from: text, teacher: "").count >= 2 { return true }
        let code = text.range(of: #"[（(]\s*\d{5,}"#, options: .regularExpression) != nil
        if code { return true }
        let chinese = text.filter { $0.unicodeScalars.allSatisfy { (0x4E00...0x9FFF).contains($0.value) } }
        return chinese.count >= 4
    }

    private static func parseEntry(_ entry: [GridItem], weekday: Int, totalWeeks: Int) -> SessionDraft? {
        guard let anchor = entry.first else { return nil }
        let flat = entry.map { corrected($0.text) }.joined()
        let metadata = entry.dropFirst().map { corrected($0.text) }
        var teacher = extractTeacher(from: flat)
        if teacher.isEmpty,
           let open = corrected(anchor.text).firstIndex(where: { $0 == "（" || $0 == "(" }),
           let tail = metadata.first(where: {
               $0.range(of: #"^[\u4E00-\u9FA5]{1,3}[)）]$"#, options: .regularExpression) != nil
           }) {
            let head = corrected(anchor.text)[corrected(anchor.text).index(after: open)...]
            let namePart = head.split(whereSeparator: { $0 == "）" || $0 == ")" }).first.map(String.init) ?? String(head)
            let tailPart = tail.replacingOccurrences(of: ")", with: "").replacingOccurrences(of: "）", with: "")
            teacher = corrected(namePart + tailPart)
        }
        if teacher.isEmpty,
           let open = corrected(anchor.text).lastIndex(where: { $0 == "（" || $0 == "(" }) {
            let head = corrected(anchor.text)[corrected(anchor.text).index(after: open)...]
            let fragment = head.split(whereSeparator: { $0 == "）" || $0 == ")" }).first.map(String.init) ?? String(head)
            let clean = fragment.trimmingCharacters(in: .whitespaces)
            if (2...3).contains(clean.count),
               clean.allSatisfy({ $0.unicodeScalars.allSatisfy { (0x4E00...0x9FFF).contains($0.value) } }) {
                teacher = clean
            }
        }
        let name = extractName(from: corrected(anchor.text), teacher: teacher)
        guard isPlausibleCourseName(name) else { return nil }
        var rooms: [String] = []
        var weeks: Set<Int> = []

        for line in metadata {
            if let room = extractRoom(from: line), !room.isEmpty, !rooms.contains(room) {
                rooms.append(room)
            }
            weeks.formUnion(extractWeeks(from: line, totalWeeks: totalWeeks))
        }

        // 少数截图会把周次和教室写在课程名同一行。
        if rooms.isEmpty, let room = extractRoom(from: corrected(anchor.text)) {
            rooms.append(room)
        }
        if weeks.isEmpty {
            weeks = extractWeeks(from: corrected(anchor.text), totalWeeks: totalWeeks)
        }
        if weeks.isEmpty {
            weeks = Set(1...max(1, totalWeeks))
        }

        let start = anchor.row + 1
        var end = anchor.row + 1
        if let roomRow = entry.dropFirst().last(where: { extractRoom(from: corrected($0.text)) != nil })?.row {
            end = max(end, roomRow + 1)
        }
        // 一个格子里通常最多两节；OCR 的教室行常压在下一节标签上，避免把结束节次推得太后。
        if !rooms.isEmpty {
            end = min(end, start + 1)
            end = max(end, start + 1)
        }
        end = max(start, end)

        return SessionDraft(
            name: name,
            teacher: teacher,
            rooms: rooms,
            weekday: weekday,
            start: start,
            end: end,
            weeks: weeks,
            hasRoom: !rooms.isEmpty
        )
    }

    private static func mergeSameCourse(_ input: [SessionDraft], totalWeeks: Int) -> [SessionDraft] {
        var result: [SessionDraft] = []
        for draft in input.sorted(by: { $0.start < $1.start }) {
            if let index = result.firstIndex(where: {
                $0.name == draft.name && draft.start <= $0.end + 1 && draft.end + 1 >= $0.start
            }) {
                let oldEnd = result[index].end
                let oldStart = result[index].start
                result[index].start = min(oldStart, draft.start)
                if draft.start <= oldEnd {
                    result[index].end = max(oldEnd, draft.start)
                } else if draft.start == oldEnd + 1, oldEnd - oldStart <= 1 {
                    // 同一门两节连上的课被拆成两条时，不要把结束节次再往后推一节。
                    result[index].end = oldEnd
                } else {
                    result[index].end = max(oldEnd, draft.end)
                }
                result[index].weeks.formUnion(draft.weeks)
                if result[index].teacher.isEmpty { result[index].teacher = draft.teacher }
                for room in draft.rooms where !result[index].rooms.contains(room) {
                    result[index].rooms.append(room)
                }
                result[index].hasRoom = result[index].hasRoom || draft.hasRoom
            } else {
                result.append(draft)
            }
        }
        return result
    }

    /// 同一格里有两条不同课程、且都只占一行时，通常这一格是两节连上。
    private static func mergeCellPairs(_ input: [SessionDraft]) -> [SessionDraft] {
        var result = input.sorted { $0.start < $1.start }
        guard result.count >= 2 else { return result }
        for index in 0..<(result.count - 1) {
            let current = result[index]
            let next = result[index + 1]
            guard current.start == current.end,
                  next.start == next.end,
                  next.start == current.start + 1 else { continue }
            let start = current.start
            let end = next.end
            result[index].start = start
            result[index].end = end
            result[index + 1].start = start
            result[index + 1].end = end
        }
        // 没有教室、没有周次元数据、下一门课隔了两行以上时，大概率是两节连上。
        for index in result.indices where result[index].start == result[index].end && !result[index].hasRoom {
            if index + 1 < result.count, result[index + 1].start >= result[index].start + 2 {
                result[index].end = min(13, result[index].start + 1)
            }
        }
        return result
    }

    // MARK: Field extraction

    private static func corrected(_ raw: String) -> String {
        var text = raw
        let replacements: [(String, String)] = [
            ("高寺致子", "高等数学"), ("高寺数子", "高等数学"), ("高寺数", "高等数学"), ("高寺", "高等"),
            ("一数", "一教"), ("三枚", "三教"), ("台糖", "临港"), ("（港）", "(临港)"), ("(港)", "(临港)"),
            ("子午活列中心", "学生活动中心"), ("活列中心", "活动中心"), ("10/", "107"),
            ("车事埋飞", "军事理论"), ("车事", "军事"), ("評上気", ""), ("（负石）", ""),
            ("吴湉南", "吴浩南"), ("吴湉", "吴浩南")
        ]
        for (from, to) in replacements {
            text = text.replacingOccurrences(of: from, with: to)
        }
        return text
    }

    private static func extractTeacher(from text: String) -> String {
        let pattern = #"[（(]\s*([\u4E00-\u9FA5]{2,4})\s*[)）]"#
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return "" }
        let ns = text as NSString
        let matches = regex.matches(in: text, range: NSRange(location: 0, length: ns.length))
        var best = ""
        let rejected: Set<String> = ["临港", "一教", "二教", "三教", "四教", "五教", "教室", "机房", "校区", "中心", "学生", "活动", "必修", "选修", "正常", "手球", "篮球", "足球", "排球", "网球", "羽毛球", "乒乓球"]
        for match in matches {
            let value = ns.substring(with: match.range(at: 1))
            if rejected.contains(value) { continue }
            best = value
        }
        if best.count >= 4 {
            let chars = Array(best)
            if chars[chars.count - 1] == chars[chars.count - 2] {
                best = String(chars.dropLast())
            }
        }
        return best
    }

    private static func extractName(from anchor: String, teacher: String) -> String {
        var text = corrected(anchor)
        if !teacher.isEmpty {
            text = text.replacingOccurrences(of: "（\(teacher)）", with: "")
            text = text.replacingOccurrences(of: "(\(teacher))", with: "")
        }
        text = replaceRegex(#"[（(]\s*\d{5,}(?:\.\d+)?\s*[)）]"#, in: text, with: "")
        text = replaceRegex(#"[（(]\s*\d{5,}.*$"#, in: text, with: "")
        text = replaceRegex(#"[（(][^（）()]*(?:临港|教|楼|室|中心|机房|周)[^（）()]*[)）]"#, in: text, with: "")
        text = replaceRegex(#"[（(][^（）()]*\d{1,2}\s*[-–—~至]\s*\d{1,2}[^（）()]*[)）]"#, in: text, with: "")
        text = text.trimmingCharacters(in: .whitespacesAndNewlines)

        // 教师名在 OCR 里被折成两行时，课程名行只留下「（张安」半截。
        if !teacher.isEmpty, let open = text.firstIndex(where: { $0 == "（" || $0 == "(" }) {
            let prefix = String(text[..<open]).trimmingCharacters(in: .whitespaces)
            let rest = String(text[text.index(after: open)...])
            let content = rest.split(whereSeparator: { $0 == "）" || $0 == ")" }).first.map(String.init) ?? rest
            if !content.isEmpty, teacher.hasPrefix(content) {
                text = prefix
            }
        }

        if let open = text.firstIndex(where: { $0 == "（" || $0 == "(" }) {
            let prefix = String(text[..<open]).trimmingCharacters(in: .whitespaces)
            let rest = String(text[text.index(after: open)...])
            // 教师名后半截被 OCR 丢掉时（只剩「（张安」），这段残片不能留在课程名里。
            if !rest.contains("）"), !rest.contains(")") {
                text = prefix
            } else {
                let content = rest.split(whereSeparator: { $0 == "）" || $0 == ")" }).first.map(String.init) ?? rest
                let keepSuffix = content.range(of: #"^\d{1,2}$|^[上下]$|^[\u4E00-\u9FA5]{2,4}$"#,
                                               options: .regularExpression) != nil
                if keepSuffix, !prefix.isEmpty {
                    text = prefix + "(" + content.trimmingCharacters(in: .whitespaces) + ")"
                } else {
                    text = prefix
                }
            }
        }

        text = text.replacingOccurrences(of: "（", with: "(")
            .replacingOccurrences(of: "）", with: ")")
        text = replaceRegex(#"^[\s\-–—:：,，、*]+"#, in: text, with: "")
        text = replaceRegex(#"[\s\-–—:：,，、*]+$"#, in: text, with: "")
        return text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func isPlausibleCourseName(_ raw: String) -> Bool {
        let name = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard name.count >= 2 else { return false }
        if isPageChrome(name) || isNoise(name) { return false }
        if name.range(of: #"^[\d\s\-–—:：/.,，、]+$"#, options: .regularExpression) != nil { return false }
        let hasLetter = name.range(of: #"[A-Za-z\u4E00-\u9FA5]"#, options: .regularExpression) != nil
        return hasLetter
    }

    private static func extractRoom(from raw: String) -> String? {
        let text = corrected(raw)
        guard text.range(of: #"临港|教|楼|室|中心|机房|馆|场"#, options: .regularExpression) != nil else {
            return nil
        }
        var body = text.trimmingCharacters(in: CharacterSet(charactersIn: "（）() "))
        body = body.replacingOccurrences(of: "（", with: "(").replacingOccurrences(of: "）", with: ")")
        let parts = body.components(separatedBy: CharacterSet(charactersIn: "，,、"))
        for part in parts.reversed() {
            var value = part.trimmingCharacters(in: .whitespaces)
            value = value.replacingOccurrences(of: "(临港)", with: "")
            value = value.replacingOccurrences(of: "临港", with: "")
            value = value.replacingOccurrences(of: "(", with: "")
            value = value.replacingOccurrences(of: ")", with: "")
            value = replaceRegex(#"^\d{1,2}(?:\s*[-–—~至]\s*\d{1,2})?\s*[.。、]\s*"#, in: value, with: "")
            value = value.trimmingCharacters(in: .whitespaces)
            if value.range(of: #"教|楼|室|中心|机房|馆|场"#, options: .regularExpression) != nil,
               value.range(of: #"\d"#, options: .regularExpression) != nil {
                return value
            }
        }
        return nil
    }

    private static func extractWeeks(from raw: String, totalWeeks: Int) -> Set<Int> {
        let text = corrected(raw)
        var weeks: Set<Int> = []
        if let regex = try? NSRegularExpression(pattern: #"(\d{1,2})\s*[-–—~至]\s*(\d{1,2})"#) {
            let ns = text as NSString
            for match in regex.matches(in: text, range: NSRange(location: 0, length: ns.length)) {
                guard let start = Int(ns.substring(with: match.range(at: 1))),
                      let end = Int(ns.substring(with: match.range(at: 2))),
                      (1...60).contains(start), (1...60).contains(end) else { continue }
                for week in min(start, end)...max(start, end) where week <= max(totalWeeks, 60) {
                    weeks.insert(week)
                }
            }
        }
        if weeks.isEmpty {
            let body = text.trimmingCharacters(in: CharacterSet(charactersIn: "（）() "))
            let firstPart = body.components(separatedBy: CharacterSet(charactersIn: "，,、")).first ?? body
            let cleanedFirst = firstPart.trimmingCharacters(in: CharacterSet(charactersIn: " .。、"))
            if let number = firstMatch(#"^(\d{1,2})$"#, in: cleanedFirst).flatMap({ Int($0) }),
               (1...60).contains(number) {
                weeks.insert(number)
            }
        }
        return weeks
    }

    private static func isRoomLine(_ raw: String) -> Bool {
        let text = corrected(raw).replacingOccurrences(of: " ", with: "")
        guard text.range(of: #"\d"#, options: .regularExpression) != nil else { return false }
        return text.range(of: #"教|楼|室|馆|场|中心|教室|机房"#, options: .regularExpression) != nil
    }

    private static func isWeeksLine(_ raw: String) -> Bool {
        let text = corrected(raw).replacingOccurrences(of: " ", with: "")
        if text.range(of: #"^\d{1,2}\s*[-–—~至]\s*\d{1,2}[.。]?$"#, options: .regularExpression) != nil {
            return true
        }
        return text.range(of: #"\d{1,2}\s*[-–—~至]\s*\d{1,2}\s*周|第?\d{1,2}\s*周|单周|双周"#,
                          options: .regularExpression) != nil
    }

    private static func isPersonName(_ raw: String) -> Bool {
        let text = corrected(raw)
            .replacingOccurrences(of: " ", with: "")
            .replacingOccurrences(of: "\u{3000}", with: "")
        guard (2...4).contains(text.count) else { return false }
        let chinese = text.filter { $0.unicodeScalars.allSatisfy { (0x4E00...0x9FFF).contains($0.value) } }
        guard chinese.count == text.count else { return false }
        let ignored = ["教室", "教师", "老师", "地点", "时间", "周次", "学分", "课程", "上课", "实验", "理论", "上机", "备注", "临港"]
        return !ignored.contains(text)
    }

    // MARK: Cleaning

    private static func isPageChrome(_ raw: String) -> Bool {
        let text = corrected(raw).replacingOccurrences(of: " ", with: "")
        let keywords = [
            "是否缴费", "绿色部分", "文字说明", "学籍信息", "培养计划", "计划完成", "今日课表",
            "我的课表", "我的考勤", "我的成绩", "我的考试", "我的竞赛", "校外考试", "辅修",
            "辅导答疑", "心目中的好老师", "毕业论文", "选课缴费", "量化评教", "创新创业",
            "第二课堂", "公共服务", "课程小结", "课程序号", "课程代码", "课程名称", "任务类型",
            "课程类别", "教材", "操作", "序号", "学分", "备注"
        ]
        return keywords.contains { text.contains($0) }
    }

    private static func isNoise(_ raw: String) -> Bool {
        let text = corrected(raw)
            .replacingOccurrences(of: " ", with: "")
            .replacingOccurrences(of: "\u{3000}", with: "")
        guard !text.isEmpty else { return true }
        if text.count <= 2, text.range(of: #"^[\d\-–—:：/.,，、]+$"#, options: .regularExpression) != nil {
            return true
        }
        let ignored = ["课程表", "课表", "节次", "时间", "上午", "下午", "晚上", "备注", "学期", "周次", "教室", "教师", "学分", "学习", "待办", "邮箱", "我的", "首页", "发现", "消息", "登录", "注册", "正常", "教材", "操作", "序号"]
        if ignored.contains(text) { return true }
        if text.hasPrefix("2026-2027") || text.hasPrefix("2025-2026") { return true }
        return false
    }

    private static func cleaned(_ courses: [ParsedCourse]) -> [ParsedCourse] {
        var result: [ParsedCourse] = []
        for course in courses {
            let name = course.name.trimmingCharacters(in: .whitespacesAndNewlines)
            guard isPlausibleCourseName(name) else { continue }
            if name.contains("课程表") || name == "课表" || name.contains("星期") { continue }
            if name.contains("课程类别") || name.contains("任务类型") || name.contains("课程名称") { continue }
            result.append(course)
        }
        return result
    }

    private static func mergeSameSessions(_ courses: [ParsedCourse]) -> [ParsedCourse] {
        var merged: [String: ParsedCourse] = [:]
        var order: [String] = []
        for course in courses {
            let key = "\(course.name)|\(course.weekday)|\(course.startPeriod)|\(course.endPeriod)"
            if var existing = merged[key] {
                existing.weeks = Array(Set(existing.weeks).union(course.weeks)).sorted()
                if existing.teacher.isEmpty { existing.teacher = course.teacher }
                if !course.classroom.isEmpty, !existing.classroom.contains(course.classroom) {
                    existing.classroom = existing.classroom.isEmpty
                        ? course.classroom
                        : existing.classroom + " / " + course.classroom
                }
                merged[key] = existing
            } else {
                var copy = course
                copy.weeks = Array(Set(course.weeks)).sorted()
                merged[key] = copy
                order.append(key)
            }
        }
        return order.compactMap { merged[$0] }
            .sorted {
                if $0.weekday != $1.weekday { return $0.weekday < $1.weekday }
                return $0.startPeriod < $1.startPeriod
            }
    }

    private static func median(_ values: [CGFloat]) -> CGFloat? {
        guard !values.isEmpty else { return nil }
        let sorted = values.sorted()
        return sorted[sorted.count / 2]
    }

    // MARK: Regex helpers

    private static func firstMatch(_ pattern: String, in text: String) -> String? {
        firstCapture(1, in: text, pattern: pattern)
    }

    private static func firstCapture(_ index: Int, in text: String, pattern: String) -> String? {
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return nil }
        let ns = text as NSString
        guard let match = regex.firstMatch(in: text, range: NSRange(location: 0, length: ns.length)),
              match.numberOfRanges > index else { return nil }
        let range = match.range(at: index)
        guard range.location != NSNotFound else { return nil }
        return ns.substring(with: range)
    }

    private static func replaceRegex(_ pattern: String, in text: String, with template: String) -> String {
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return text }
        let range = NSRange(location: 0, length: (text as NSString).length)
        return regex.stringByReplacingMatches(in: text, options: [], range: range, withTemplate: template)
    }
}
