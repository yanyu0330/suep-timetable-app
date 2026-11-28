import SwiftUI
import UniformTypeIdentifiers
import UIKit

/// QQ 群文件导入。腾讯没有开放个人 QQ 群/群文件的第三方 API，
/// 所以这里走 iOS 系统级「用其他应用打开 / 文件选择」，不读取 QQ 登录态。
struct CoursewareImportView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    @ObservedObject private var library = CoursewareLibrary.shared

    @State private var showFileImporter = false
    @State private var previewFile: CoursewareFile?
    @State private var showDeleteAll = false
    @State private var showWhy = false
    @State private var alertMessage: String?

    private let qqBlue = Color(hex: "12B7F5")

    var body: some View {
        NavigationStack {
            ZStack {
                ThemeBackground(theme: store.theme, customImage: nil)
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 14) {
                        header
                        stepsCard
                        actionCard
                        whyCard
                        librarySection
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 10)
                    .padding(.bottom, 30)
                }
            }
            .navigationTitle("QQ 群文件")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("完成") { dismiss() }
                }
                if !library.files.isEmpty {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button(role: .destructive) {
                            showDeleteAll = true
                        } label: {
                            Image(systemName: "trash")
                        }
                        .accessibilityLabel("清空课件库")
                    }
                }
            }
            .fileImporter(
                isPresented: $showFileImporter,
                allowedContentTypes: [
                    .pdf, .presentation, .spreadsheet,
                    UTType(filenameExtension: "doc") ?? .data,
                    UTType(filenameExtension: "docx") ?? .data,
                    .zip, .movie, .image, .plainText, .data
                ],
                allowsMultipleSelection: true
            ) { result in
                switch result {
                case .success(let urls):
                    let imported = library.importFiles(urls)
                    if imported.isEmpty {
                        alertMessage = "没有导入成功。请确认文件已下载到本机，再试一次。"
                    } else {
                        alertMessage = "已导入 \(imported.count) 个课件，保存在本机课件库。"
                    }
                case .failure(let error):
                    alertMessage = "选择文件失败：\(error.localizedDescription)"
                }
            }
            .sheet(item: $previewFile) { file in
                PDFQuickLook(url: file.url)
                    .ignoresSafeArea()
            }
            .alert("课件导入", isPresented: Binding(
                get: { alertMessage != nil },
                set: { if !$0 { alertMessage = nil } }
            )) {
                Button("好") { alertMessage = nil }
            } message: {
                Text(alertMessage ?? "")
            }
            .alert("清空课件库？", isPresented: $showDeleteAll) {
                Button("清空", role: .destructive) { library.deleteAll() }
                Button("取消", role: .cancel) {}
            } message: {
                Text("只会删除 App 本机保存的课件，不会影响 QQ 群里的原文件。")
            }
            .onAppear { library.reload() }
        }
        .preferredColorScheme(store.theme.isDark ? .dark : .light)
    }

    private var header: some View {
        GlassCard(theme: store.theme, padding: 15) {
            HStack(spacing: 12) {
                IconBadge(symbol: "bubble.left.and.bubble.right.fill", tint: qqBlue, size: 44)
                VStack(alignment: .leading, spacing: 3) {
                    Text("从 QQ 群文件导入课件")
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundStyle(store.theme.ink)
                    Text("不用登录课程平台，课件直接存到这台手机")
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(store.theme.secondaryInk)
                }
                Spacer(minLength: 0)
            }
        }
    }

    private var stepsCard: some View {
        GlassCard(theme: store.theme, padding: 14) {
            VStack(alignment: .leading, spacing: 13) {
                Text("在 QQ 里这样操作")
                    .font(.system(size: 12.5, weight: .bold, design: .rounded))
                    .foregroundStyle(store.theme.ink)

                step(number: 1, title: "打开群文件", detail: "进入 QQ 群聊，点右上角「群文件」，找到老师发的课件。", symbol: "folder.fill")
                step(number: 2, title: "选择「用其他应用打开」", detail: "点文件右侧的「···」或下载后打开，选择用其他应用打开。", symbol: "square.and.arrow.up")
                step(number: 3, title: "选择「上电课表」", detail: "在应用列表里找到上电课表，文件会自动存入课件库。", symbol: "app.badge.fill")
                step(number: 4, title: "回到这里查看", detail: "导入后在下方预览、分享，或保存到「文件」App。", symbol: "checkmark.circle.fill")

                Text("如果 QQ 里没有「用其他应用打开」，先把文件保存到「文件」App，再点下面的「从文件选择」。")
                    .font(.system(size: 9.5))
                    .foregroundStyle(store.theme.secondaryInk)
                    .padding(.top, 2)
            }
        }
    }

    private func step(number: Int, title: String, detail: String, symbol: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            ZStack {
                Circle()
                    .fill(qqBlue.opacity(0.13))
                    .frame(width: 28, height: 28)
                Text("\(number)")
                    .font(.system(size: 11, weight: .heavy, design: .rounded))
                    .foregroundStyle(qqBlue)
            }
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 5) {
                    Image(systemName: symbol)
                        .font(.system(size: 9, weight: .semibold))
                        .foregroundStyle(qqBlue)
                    Text(title)
                        .font(.system(size: 11.5, weight: .semibold, design: .rounded))
                        .foregroundStyle(store.theme.ink)
                }
                Text(detail)
                    .font(.system(size: 9.5))
                    .foregroundStyle(store.theme.secondaryInk)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var actionCard: some View {
        VStack(spacing: 9) {
            Button {
                showFileImporter = true
            } label: {
                Label("从「文件」选择课件", systemImage: "folder.badge.plus")
            }
            .buttonStyle(PrimaryButtonStyle(accent: qqBlue))

            Button {
                openQQ()
            } label: {
                Label("打开 QQ", systemImage: "arrow.up.right.square")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(SoftButtonStyle(theme: store.theme))
        }
    }

    private var whyCard: some View {
        GlassCard(theme: store.theme, padding: 12) {
            DisclosureGroup(isExpanded: $showWhy) {
                Text("腾讯没有开放个人 QQ 群和群文件的第三方接口，所以 App 不能直接读取你的群列表，也不能绕过 QQ 登录去拉文件。这里使用 iOS 系统自带的「用其他应用打开」和文件选择器，不保存 QQ 密码，也不上传课件。")
                    .font(.system(size: 9.5))
                    .foregroundStyle(store.theme.secondaryInk)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 6)
            } label: {
                Label("为什么不能直接列出我的 QQ 群？", systemImage: "info.circle")
                    .font(.system(size: 10.5, weight: .semibold))
                    .foregroundStyle(store.theme.ink.opacity(0.86))
            }
            .tint(store.theme.secondaryInk)
        }
    }

    private var librarySection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                SectionTitle(
                    title: "已导入课件",
                    subtitle: library.files.isEmpty ? "0 个" : "\(library.files.count) 个 · \(library.totalSizeText)",
                    theme: store.theme
                )
                Spacer(minLength: 0)
                Button {
                    showFileImporter = true
                } label: {
                    Text("导入")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(store.theme.accent)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(store.theme.accent.opacity(0.12)))
                }
                .buttonStyle(.plain)
            }

            if library.files.isEmpty {
                EmptyState(
                    symbol: "folder.badge.plus",
                    title: "还没有导入课件",
                    message: "在 QQ 群文件里选择课件，用其他应用打开到上电课表；也可以从「文件」App 里选择。",
                    theme: store.theme,
                    actionTitle: "选择第一个课件"
                ) {
                    showFileImporter = true
                }
                .padding(.top, 12)
            } else {
                ForEach(library.files) { file in
                    fileRow(file)
                }
            }
        }
    }

    private func fileRow(_ file: CoursewareFile) -> some View {
        GlassCard(theme: store.theme, padding: 12) {
            HStack(spacing: 11) {
                Button {
                    previewFile = file
                } label: {
                    HStack(spacing: 11) {
                        IconBadge(symbol: file.icon, tint: Color(hex: file.tintHex), size: 36)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(file.title)
                                .font(.system(size: 12.5, weight: .semibold, design: .rounded))
                                .foregroundStyle(store.theme.ink)
                                .lineLimit(2)
                                .multilineTextAlignment(.leading)
                            Text("\(file.displayExtension) · \(file.sizeText) · \(file.dateText)")
                                .font(.system(size: 9.5))
                                .foregroundStyle(store.theme.secondaryInk)
                        }
                    }
                }
                .buttonStyle(.plain)

                Spacer(minLength: 0)

                ShareLink(item: file.url) {
                    Image(systemName: "square.and.arrow.up")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(store.theme.accent)
                        .frame(width: 30, height: 30)
                        .background(Circle().fill(store.theme.accent.opacity(0.1)))
                }

                Menu {
                    Button {
                        previewFile = file
                    } label: {
                        Label("预览", systemImage: "eye")
                    }
                    ShareLink(item: file.url) {
                        Label("分享 / 存储到文件", systemImage: "square.and.arrow.up")
                    }
                    Button(role: .destructive) {
                        library.delete(file)
                    } label: {
                        Label("删除", systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(store.theme.secondaryInk)
                        .frame(width: 26, height: 30)
                }
            }
        }
    }

    private func openQQ() {
        let candidates = ["mqq://", "mqqapi://"]
        for value in candidates {
            guard let url = URL(string: value), UIApplication.shared.canOpenURL(url) else { continue }
            UIApplication.shared.open(url)
            return
        }
        alertMessage = "这台设备没有检测到 QQ。请先安装 QQ，或直接把群文件保存到「文件」App 后再导入。"
    }
}
