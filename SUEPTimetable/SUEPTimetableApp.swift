import SwiftUI

@main
struct SUEPTimetableApp: App {
    @StateObject private var store = AppStore()
    @StateObject private var credentials = CredentialStore()

    @State private var importMessage: String?
    @State private var showImportAlert = false

    private var content: some View {
        RootTabView()
            .environmentObject(store)
            .environmentObject(credentials)
            .environment(\.locale, Locale(identifier: "zh_Hans_CN"))
            .onOpenURL { url in
                if url.scheme == WidgetShared.deepLinkScheme {
                    let host = url.host ?? ""
                    UserDefaults.standard.set(host, forKey: "suep.pendingTab")
                    NotificationCenter.default.post(name: .suepOpenTab, object: host)
                    return
                }
                guard url.isFileURL else { return }
                let imported = CoursewareLibrary.shared.importFiles([url])
                if imported.isEmpty {
                    importMessage = "没有导入成功。请确认文件已下载到本机，再试一次。"
                } else {
                    importMessage = "已导入「\(imported[0].title)」，可在「学习 → 课件库」里查看。"
                }
                showImportAlert = true
            }
            .alert("课件已导入", isPresented: $showImportAlert) {
                Button("好") { showImportAlert = false }
            } message: {
                Text(importMessage ?? "")
            }
            .background {
#if targetEnvironment(macCatalyst)
                MacWindowConfigurator()
#endif
            }
    }

    var body: some Scene {
#if targetEnvironment(macCatalyst)
        WindowGroup { content }
            .defaultSize(width: 1180, height: 820)
#else
        WindowGroup { content }
#endif
    }
}
