import SwiftUI

struct DebugPreviewItem: Identifiable {
    let id: String

    static var launch: DebugPreviewItem? {
        let args = ProcessInfo.processInfo.arguments
        guard let index = args.firstIndex(of: "-preview"), args.indices.contains(index + 1) else {
            return nil
        }
        return DebugPreviewItem(id: args[index + 1])
    }
}

struct DebugPreviewHost: View {
    @EnvironmentObject private var store: AppStore
    @StateObject private var credentials = CredentialStore()
    let kind: String

    private static var sampleParsed: [ParsedCourse] {
        TimetableParser.parsePaste("""
        高等数学 A(上) | 张明 | 一教 A101 | 周一 1-2节 | 1-16周
        大学物理 | 刘洋 | 一教 A203 | 周二 3-4节 | 3-16周
        电路原理 | 王强 | 实验楼 C305 | 周四 3-4节 | 1-8周,10-16周
        体育(三) | 孙浩 | 风雨操场 | 周四 5节 | 1-16周
        """, totalWeeks: 20)
    }

    var body: some View {
        Group {
            switch kind {
            case "theme":
                ThemeSheet()
            case "course":
                if let course = store.courses.first {
                    CourseDetailView(course: course)
                } else {
                    Text("没有课程")
                }
            case "editor":
                CourseEditorView(course: store.courses.first)
            case "import":
                EAMSImportView()
            case "importImage":
                EAMSImportView(initialMode: 1)
            case "networkCheck":
                NetworkCheckView()
                    .environmentObject(store)
            case "importTest":
                DebugImportTestView()
            case "importPreview":
                ImportPreviewView(courses: Self.sampleParsed, source: "测试数据") { _ in }
            case "credentials":
                CredentialSettingsView()
                    .environmentObject(store)
                    .environmentObject(credentials)
            case "credentialEditor":
                CredentialEditorView(target: .shiep)
                    .environmentObject(store)
                    .environmentObject(credentials)
            case "coursewareImport":
                CoursewareImportView()
                    .environmentObject(store)
            case "mail":
                BrowserView(title: "校园邮箱", url: URL(string: "https://webmail.shiep.edu.cn")!, theme: store.theme)
            case "browser":
                BrowserView(title: "收藏测试", url: URL(string: "https://example.com")!, theme: store.theme) { _, _ in }
            case "http":
                BrowserView(title: "HTTP 测试", url: URL(string: "http://jw.shiep.edu.cn/eams/index.action")!, theme: store.theme)
            case "plan":
                if let plan = store.plans.first {
                    NavigationStack {
                        PlanDetailView(plan: plan)
                    }
                } else {
                    Text("没有复习路线")
                }
            case "planGen":
                PlanGeneratorSheet()
            default:
                Text(kind)
            }
        }
    }
}
