import Foundation

// MARK: - 已导入的课件

struct CoursewareFile: Identifiable, Hashable {
    let url: URL

    var id: String { url.path }
    var title: String { url.deletingPathExtension().lastPathComponent }

    var fileExtension: String { url.pathExtension.lowercased() }

    var displayExtension: String {
        let value = fileExtension.uppercased()
        return value.isEmpty ? "文件" : value
    }

    var icon: String {
        switch fileExtension {
        case "pdf": return "doc.richtext.fill"
        case "ppt", "pptx", "key": return "rectangle.on.rectangle.fill"
        case "doc", "docx", "pages", "rtf", "txt": return "doc.text.fill"
        case "xls", "xlsx", "numbers", "csv": return "tablecells.fill"
        case "zip", "rar", "7z": return "archivebox.fill"
        case "mp4", "mov", "m4v", "avi", "mkv": return "play.rectangle.fill"
        case "png", "jpg", "jpeg", "heic", "webp", "gif": return "photo.fill"
        default: return "doc.fill"
        }
    }

    var tintHex: String {
        switch fileExtension {
        case "pdf": return "E85D4A"
        case "ppt", "pptx", "key": return "E9822E"
        case "doc", "docx", "pages", "rtf", "txt": return "2F6BFF"
        case "xls", "xlsx", "numbers", "csv": return "22A67A"
        case "zip", "rar", "7z": return "8B5CF6"
        case "mp4", "mov", "m4v", "avi", "mkv": return "E45C8C"
        case "png", "jpg", "jpeg", "heic", "webp", "gif": return "2AA7C8"
        default: return "6C7A92"
        }
    }

    var byteCount: Int64 {
        let values = try? url.resourceValues(forKeys: [.fileSizeKey])
        return Int64(values?.fileSize ?? 0)
    }

    var sizeText: String {
        Self.formatBytes(byteCount)
    }

    static func formatBytes(_ count: Int64) -> String {
        if count < 1024 { return "\(count) B" }
        let kb = Double(count) / 1024
        if kb < 1024 { return String(format: "%.0f KB", kb) }
        let mb = kb / 1024
        if mb < 1024 { return String(format: "%.1f MB", mb) }
        return String(format: "%.2f GB", mb / 1024)
    }

    var createdAt: Date {
        (try? url.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast
    }

    var dateText: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_Hans_CN")
        formatter.dateFormat = "M月d日 HH:mm"
        return formatter.string(from: createdAt)
    }
}

/// 课件库。QQ 群文件通过 iOS 的「用其他应用打开」或文件选择器进入这里，
/// 统一复制到 App 自己的目录，避免 QQ 清理缓存后本地文件失效。
final class CoursewareLibrary: ObservableObject {
    static let shared = CoursewareLibrary()

    @Published private(set) var files: [CoursewareFile] = []

    private let fileManager = FileManager.default

    private init() {
        try? fileManager.createDirectory(at: Self.directoryURL, withIntermediateDirectories: true)
        reload()
    }

    static var directoryURL: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return base.appendingPathComponent("Courseware", isDirectory: true)
    }

    func reload() {
        let items: [CoursewareFile]
        do {
            try fileManager.createDirectory(at: Self.directoryURL, withIntermediateDirectories: true)
            items = try fileManager.contentsOfDirectory(
                at: Self.directoryURL,
                includingPropertiesForKeys: [.contentModificationDateKey, .fileSizeKey],
                options: [.skipsHiddenFiles]
            )
            .filter { !$0.hasDirectoryPath }
            .map { CoursewareFile(url: $0) }
            .sorted { $0.createdAt > $1.createdAt }
        } catch {
            items = []
        }
        if Thread.isMainThread {
            files = items
        } else {
            DispatchQueue.main.async { [weak self] in self?.files = items }
        }
    }

    @discardableResult
    func importFiles(_ urls: [URL]) -> [CoursewareFile] {
        var imported: [CoursewareFile] = []
        for source in urls {
            let scoped = source.startAccessingSecurityScopedResource()
            defer { if scoped { source.stopAccessingSecurityScopedResource() } }
            guard fileManager.fileExists(atPath: source.path) else { continue }

            // 已经在课件目录里（例如再次选中同一文件）就不重复复制。
            if source.deletingLastPathComponent().standardizedFileURL == Self.directoryURL.standardizedFileURL {
                imported.append(CoursewareFile(url: source))
                continue
            }

            let destination = Self.destination(for: source.lastPathComponent)
            do {
                try fileManager.copyItem(at: source, to: destination)
                // 复制会保留源文件的修改时间；这里改成导入时间，列表按新导入排序。
                try? fileManager.setAttributes(
                    [.modificationDate: Date(), .creationDate: Date()],
                    ofItemAtPath: destination.path
                )
                imported.append(CoursewareFile(url: destination))
            } catch {
                continue
            }
        }
        reload()
        return imported
    }

    static func destination(for suggestedFilename: String) -> URL {
        let fileManager = FileManager.default
        try? fileManager.createDirectory(at: directoryURL, withIntermediateDirectories: true)

        var name = suggestedFilename.trimmingCharacters(in: .whitespacesAndNewlines)
        if name.isEmpty { name = "课件" }
        let invalid = CharacterSet(charactersIn: "/\\:?%*|\"<>\n\r\t")
        name = name.components(separatedBy: invalid).joined(separator: "-")
        if name.count > 90 {
            let ext = (name as NSString).pathExtension
            let base = (name as NSString).deletingPathExtension
            let keep = max(1, 90 - ext.count - 1)
            name = String(base.prefix(keep)) + (ext.isEmpty ? "" : "." + ext)
        }
        if name.isEmpty { name = "课件" }

        var target = directoryURL.appendingPathComponent(name)
        let base = target.deletingPathExtension().lastPathComponent
        let ext = target.pathExtension
        var index = 2
        while fileManager.fileExists(atPath: target.path) {
            let suffix = ext.isEmpty ? "" : "." + ext
            target = directoryURL.appendingPathComponent("\(base)-\(index)\(suffix)")
            index += 1
        }
        return target
    }

    var totalSizeText: String {
        CoursewareFile.formatBytes(files.reduce(0) { $0 + $1.byteCount })
    }

    func delete(_ file: CoursewareFile) {
        try? fileManager.removeItem(at: file.url)
        reload()
    }

    func deleteAll() {
        try? fileManager.removeItem(at: Self.directoryURL)
        try? fileManager.createDirectory(at: Self.directoryURL, withIntermediateDirectories: true)
        reload()
    }
}
