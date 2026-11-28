import PhotosUI
import SwiftUI
import WebKit

struct EAMSImportView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss
    @StateObject private var web = WebSession()

    @State private var mode = 0
    @State private var pasted = ""
    @State private var parsed: [ParsedCourse] = []
    @State private var showPreview = false
    @State private var didImport = false
    @State private var status: String?
    @State private var debugInfo: String?
    @State private var isError = false
    @State private var isExtracting = false
    @State private var showDiagnostics = false
    @State private var showWebProgress = true
    @State private var showSlowHint = false
    @State private var photoItem: PhotosPickerItem?
    @State private var pickedImage: UIImage?
    @State private var ocrText = ""
    @State private var isRecognizing = false
    @State private var showOCRText = false

    // 导入页先当普通浏览器用：初始页就是教务系统入口，不预取登录页、不拦截跳转。
    // 需要回本科生院时再用工具栏按钮。
    private var eamsURL: URL { eamsIndexURL }
    private let eamsIndexURL = URL(string: "https://jw.shiep.edu.cn/eams/index.action")!
    private let campusPortalURL = URL(string: "https://jwc.shiep.edu.cn/")!
    // 直接打开统一认证，并带上教务系统的 service，登录后会回到 EAMS。
    // service 必须是 http，学校 CAS 注册的是 http://jw.shiep.edu.cn/eams/login.action。
    private let ssoEntryURL = URL(string: "https://ids.shiep.edu.cn/authserver/login?service=http%3A%2F%2Fjw.shiep.edu.cn%2Feams%2Flogin.action")!

    init(initialMode: Int = 0) {
        _mode = State(initialValue: initialMode)
    }

    var body: some View {
        NavigationStack {
            ZStack {
                ThemeBackground(theme: store.theme, customImage: nil)
                VStack(spacing: 12) {
                    Picker("导入方式", selection: $mode) {
                        Text("教务系统").tag(0)
                        Text("图片识别").tag(1)
                        Text("粘贴文本").tag(2)
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal, 16)
                    .padding(.top, 6)

                    if mode == 0 {
                        webImport
                    } else if mode == 1 {
                        imageImport
                    } else {
                        pasteImport
                    }
                }
            }
            .navigationTitle("导入课表")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("关闭") { dismiss() }
                }
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button {
                        showDiagnostics = true
                    } label: {
                        Label("网络诊断", systemImage: "stethoscope")
                    }
                    Button {
                        mode = 0
                        web.load(campusPortalURL)
                    } label: {
                        Label("本科生院", systemImage: "building.columns")
                    }
                    Button {
                        mode = 0
                        SSOLoginLoader.load(into: web)
                    } label: {
                        Label("统一认证登录", systemImage: "person.badge.key.fill")
                    }
                }
            }
            .sheet(isPresented: $showDiagnostics) {
                NetworkCheckView()
                    .environmentObject(store)
            }
            .sheet(isPresented: $showPreview, onDismiss: {
                if didImport { dismiss() }
            }) {
                ImportPreviewView(
                    courses: parsed,
                    source: mode == 0 ? "教务系统" : (mode == 1 ? "图片识别" : "粘贴文本")
                ) { replaceAll in
                    store.importCourses(parsed, replaceAll: replaceAll)
                    didImport = true
                }
                .environmentObject(store)
            }
        }
        .preferredColorScheme(store.theme.isDark ? .dark : .light)
        .onChange(of: web.isLoading) { loading in
            if !loading { showSlowHint = false }
        }
        .onAppear {
            web.credentialTarget = .shiep
            // 登录页由 WebViewRepresentable 在 attach 时用 SSOLoginLoader 预取，避免容器重建后停在空白页。
            // 页面里的图片/图标资源偶尔会一直挂起，进度条不能一直显示成「还在加载」。
            DispatchQueue.main.asyncAfter(deadline: .now() + 5) { showWebProgress = false }
            DispatchQueue.main.asyncAfter(deadline: .now() + 9) { showSlowHint = true }
        }
    }

    // MARK: Web import

    private var webImport: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                Image(systemName: "info.circle.fill")
                    .font(.system(size: 11))
                    .foregroundStyle(store.theme.accent)
                Text("从本科生院进入教务系统，登录后打开「我的课表」再读取")
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundStyle(store.theme.secondaryInk)
                Spacer()
                Button {
                    UIApplication.shared.open(eamsURL)
                } label: {
                    Text("Safari")
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(store.theme.accent)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 7)

            ZStack {
                WebViewRepresentable(
                    url: eamsURL,
                    session: web,
                    pageMode: .desktop,
                    fixEAMS: true,
                    userAgentOverride: "Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Mobile/15E148 Safari/604.1",
                    forceLayout: .mobile,
                    loadSSOOnAttach: false
                )

                VStack(spacing: 0) {
                    if web.isLoading && showWebProgress {
                        ProgressView(value: web.progress)
                            .tint(store.theme.accent)
                            .scaleEffect(x: 1, y: 0.55, anchor: .center)
                            .padding(.horizontal, 16)
                            .padding(.top, 3)
                    }

                    if let autoLoginMessage = web.autoLoginMessage {
                        HStack(spacing: 6) {
                            Image(systemName: "key.fill")
                                .font(.system(size: 9))
                                .foregroundStyle(store.theme.accent)
                            Text(autoLoginMessage)
                                .font(.system(size: 9.5, weight: .medium))
                                .foregroundStyle(store.theme.secondaryInk)
                            Spacer()
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 6)
                        .background(store.theme.accent.opacity(0.07))
                    }

                    Spacer(minLength: 0)
                }
                .allowsHitTesting(false)
                if let error = web.errorMessage {
                    ScrollView {
                        VStack(spacing: 10) {
                            Image(systemName: "wifi.exclamationmark")
                                .font(.system(size: 30))
                                .foregroundStyle(store.theme.secondaryInk)
                            Text(error)
                                .font(.system(size: 11))
                                .foregroundStyle(store.theme.secondaryInk)
                                .multilineTextAlignment(.center)
                                .fixedSize(horizontal: false, vertical: true)
                            Text("校外网络可能无法直连教务系统。先跑一次网络诊断，能区分是校园网/VPN 问题还是 App 问题。")
                                .font(.system(size: 10))
                                .foregroundStyle(store.theme.secondaryInk)
                                .multilineTextAlignment(.center)
                                .fixedSize(horizontal: false, vertical: true)

                            if let detail = web.errorDetail {
                                DisclosureGroup("技术细节") {
                                    Text(detail)
                                        .font(.system(size: 9, design: .monospaced))
                                        .foregroundStyle(store.theme.secondaryInk)
                                        .textSelection(.enabled)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                }
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundStyle(store.theme.secondaryInk)
                            }

                            Button {
                                showDiagnostics = true
                            } label: {
                                Label("网络诊断", systemImage: "stethoscope")
                                    .font(.system(size: 12, weight: .semibold))
                                    .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(PrimaryButtonStyle(accent: store.theme.accent))

                            HStack(spacing: 8) {
                                Button {
                                    mode = 1
                                } label: {
                                    Text("改用粘贴导入")
                                        .font(.system(size: 11, weight: .semibold))
                                        .frame(maxWidth: .infinity)
                                }
                                .buttonStyle(SoftButtonStyle(theme: store.theme))

                                Button {
                                    web.reload()
                                } label: {
                                    Text("重新加载")
                                        .font(.system(size: 11, weight: .semibold))
                                        .frame(maxWidth: .infinity)
                                }
                                .buttonStyle(SoftButtonStyle(theme: store.theme))
                            }
                        }
                        .padding(18)
                    }
                    .frame(maxHeight: 330)
                    .background(.ultraThinMaterial)
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .padding(20)
                }
            }

            if showSlowHint && web.isLoading {
                HStack(spacing: 8) {
                    Image(systemName: "hourglass")
                        .font(.system(size: 11))
                        .foregroundStyle(store.theme.secondaryInk)
                    Text("教务系统还在加载，校外网络可能被拦截。")
                        .font(.system(size: 10.5))
                        .foregroundStyle(store.theme.secondaryInk)
                    Spacer()
                    Button("先看本科生院") {
                        mode = 0
                        showSlowHint = false
                        web.load(campusPortalURL)
                    }
                    .font(.system(size: 10.5, weight: .semibold))
                    .foregroundStyle(store.theme.accent)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 7)
                .background(store.theme.accent.opacity(0.06))
            }

            ssoFallbackBar

            if let status {
                statusBanner(status)
            }

            HStack(spacing: 18) {
                Button { web.goBack() } label: {
                    Image(systemName: "chevron.left").font(.system(size: 16, weight: .semibold))
                }
                .disabled(!web.canGoBack)
                Button { web.goForward() } label: {
                    Image(systemName: "chevron.right").font(.system(size: 16, weight: .semibold))
                }
                .disabled(!web.canGoForward)
                Button { web.reload() } label: {
                    Image(systemName: "arrow.clockwise").font(.system(size: 16, weight: .semibold))
                }
                Spacer()
                Button {
                    extractFromWeb()
                } label: {
                    HStack(spacing: 6) {
                        if isExtracting {
                            ProgressView().tint(.white).scaleEffect(0.7)
                        } else {
                            Image(systemName: "wand.and.stars")
                        }
                        Text(isExtracting ? "识别中" : "读取课表")
                    }
                    .font(.system(size: 12.5, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 9)
                    .background(Capsule().fill(store.theme.accent))
                }
                .disabled(isExtracting)
            }
            .foregroundStyle(store.theme.ink)
            .padding(.horizontal, 20)
            .padding(.vertical, 9)
            .background(store.theme.start.opacity(0.94))
        }
    }

    private var ssoFallbackBar: some View {
        Button {
            // 跳过入口一/入口二，直接载入预取好的统一认证表单。
            SSOLoginLoader.load(into: web)
        } label: {
            HStack(spacing: 7) {
                Image(systemName: "person.badge.key.fill")
                    .font(.system(size: 12, weight: .semibold))
                VStack(alignment: .leading, spacing: 1) {
                    Text("直接进入统一身份认证")
                        .font(.system(size: 11.5, weight: .bold))
                    Text("入口一点不动时用这里，不用再选入口")
                        .font(.system(size: 9))
                        .opacity(0.86)
                }
                Spacer(minLength: 0)
                Image(systemName: "arrow.right")
                    .font(.system(size: 10, weight: .bold))
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 14)
            .padding(.vertical, 9)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(store.theme.accent)
            )
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 16)
        .padding(.vertical, 6)
    }

    // MARK: Image import

    private var imageImport: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                GlassCard(theme: store.theme) {
                    VStack(alignment: .leading, spacing: 9) {
                        HStack(spacing: 8) {
                            IconBadge(symbol: "text.viewfinder", tint: store.theme.accent, size: 38)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("从课表截图识别")
                                    .font(.system(size: 15, weight: .bold, design: .rounded))
                                    .foregroundStyle(store.theme.ink)
                                Text("支持教务系统截图、App 课表截图或纸质课表照片")
                                    .font(.system(size: 10.5))
                                    .foregroundStyle(store.theme.secondaryInk)
                            }
                        }
                        Text("识别会按星期列和节次行还原课程，再把课程名、教师、教室、周次放进预览。识别不出的部分可以展开文字手动修正。")
                            .font(.system(size: 11))
                            .foregroundStyle(store.theme.secondaryInk)
                            .lineSpacing(3)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }

                if let pickedImage {
                    VStack(spacing: 10) {
                        Image(uiImage: pickedImage)
                            .resizable()
                            .scaledToFit()
                            .frame(maxHeight: 260)
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .stroke(store.theme.cardStroke, lineWidth: 1)
                            )

                        HStack(spacing: 10) {
                            PhotosPicker(
                                selection: $photoItem,
                                matching: .images,
                                photoLibrary: .shared()
                            ) {
                                Text("重新选择")
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(store.theme.accent)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 11)
                                    .background(
                                        RoundedRectangle(cornerRadius: 13, style: .continuous)
                                            .fill(store.theme.accent.opacity(0.10))
                                    )
                            }
                            .buttonStyle(.plain)

                            Button {
                                recognizeImage()
                            } label: {
                                HStack(spacing: 5) {
                                    if isRecognizing {
                                        ProgressView().tint(.white).scaleEffect(0.7)
                                    } else {
                                        Image(systemName: "sparkles")
                                    }
                                    Text(isRecognizing ? "识别中" : "开始识别")
                                }
                                .font(.system(size: 12, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 11)
                                .background(
                                    RoundedRectangle(cornerRadius: 13, style: .continuous)
                                        .fill(store.theme.accent)
                                )
                            }
                            .disabled(isRecognizing)
                        }
                    }
                } else {
                    PhotosPicker(
                        selection: $photoItem,
                        matching: .images,
                        photoLibrary: .shared()
                    ) {
                        HStack(spacing: 8) {
                            Image(systemName: "photo.on.rectangle.angled")
                            Text("从相册选择课表图片")
                        }
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(store.theme.accent)
                        )
                    }
                    .buttonStyle(.plain)

                    Text("也可以先截图，再回到这里选择。图片只在本机识别，不会上传。")
                        .font(.system(size: 10))
                        .foregroundStyle(store.theme.secondaryInk)
                        .frame(maxWidth: .infinity, alignment: .center)
                }

                if isRecognizing {
                    HStack(spacing: 8) {
                        ProgressView()
                        Text("正在识别图片中的课程表，通常需要 2–5 秒…")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(store.theme.secondaryInk)
                    }
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.vertical, 6)
                }

                if !ocrText.isEmpty {
                    DisclosureGroup(isExpanded: $showOCRText) {
                        ScrollView {
                            Text(ocrText)
                                .font(.system(size: 10.5, design: .monospaced))
                                .foregroundStyle(store.theme.ink)
                                .textSelection(.enabled)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.top, 6)
                        }
                        .frame(maxHeight: 220)
                    } label: {
                        Text("识别出的文字（\(ocrText.count) 字）")
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundStyle(store.theme.ink)
                    }
                    .padding(12)
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(store.theme.cardFill)
                    )

                    Button {
                        pasted = ocrText
                        mode = 2
                        status = "已把识别文字放进粘贴框。请补上「周几」和「第几节」，再点解析文本。"
                        isError = false
                    } label: {
                        Label("用识别文字手动修正", systemImage: "square.and.pencil")
                            .font(.system(size: 11.5, weight: .semibold))
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(SoftButtonStyle(theme: store.theme))
                }

                if let status {
                    statusBanner(status)
                }
            }
            .padding(16)
            .padding(.bottom, 30)
        }
        .onChange(of: photoItem) { _, item in
            loadPhoto(item)
        }
    }

    private func loadPhoto(_ item: PhotosPickerItem?) {
        guard let item else { return }
        status = "正在读取图片…"
        isError = false
        ocrText = ""
        showOCRText = false

        Task { @MainActor in
            do {
                guard let data = try await item.loadTransferable(type: Data.self),
                      let image = UIImage(data: data) else {
                    status = "这张图片无法读取，请换一张。"
                    isError = true
                    return
                }
                pickedImage = image.resized(maxDimension: 2600)
                status = "图片已选好，点「开始识别」。"
            } catch {
                status = "读取图片失败：\(error.localizedDescription)"
                isError = true
            }
        }
    }

    private func recognizeImage() {
        guard let pickedImage,
              let data = pickedImage.jpegData(compressionQuality: 0.92) else {
            status = "请先选择一张课表图片。"
            isError = true
            return
        }
        isRecognizing = true
        status = "正在识别图片中的课程表…"
        isError = false
        debugInfo = nil
        ocrText = ""
        showOCRText = false

        Task { @MainActor in
            do {
                let lines = try await TimetableOCR.recognize(imageData: data)
                let result = TimetableOCR.parse(lines: lines, totalWeeks: store.settings.totalWeeks)
                isRecognizing = false
                ocrText = result.rawText
                debugInfo = result.debug

                if result.courses.isEmpty {
                    status = "没有从图片里解析出课程。可以展开识别文字，修正后用「粘贴文本」导入。"
                    isError = true
                    showOCRText = true
                    return
                }

                parsed = result.courses
                status = result.usedGrid
                    ? "从图片识别到 \(result.courses.count) 门次课程，请核对教室和周次后导入。"
                    : "按文字行识别到 \(result.courses.count) 门次课程，请核对后导入。"
                isError = false
                showPreview = true
            } catch {
                isRecognizing = false
                status = "识别失败：\(error.localizedDescription)"
                isError = true
            }
        }
    }

    // MARK: Paste import

    private var pasteImport: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                GlassCard(theme: store.theme) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("每行一门课，字段用 | 分隔")
                            .font(.system(size: 13, weight: .bold, design: .rounded))
                            .foregroundStyle(store.theme.ink)
                        Text("课程名称 | 教师 | 教室 | 周几 第几节 | 周次")
                            .font(.system(size: 11, weight: .medium, design: .monospaced))
                            .foregroundStyle(store.theme.accent)
                        Text("例：高等数学 A(上) | 张明 | 一教 A101 | 周一 1-2节 | 1-16周")
                            .font(.system(size: 10.5))
                            .foregroundStyle(store.theme.secondaryInk)
                            .textSelection(.enabled)
                        Text("也支持从教务系统复制后直接粘贴，解析器会尽量识别。")
                            .font(.system(size: 10.5))
                            .foregroundStyle(store.theme.secondaryInk)
                    }
                }

                ThemedTextEditor(
                    title: "粘贴课表",
                    placeholder: "把课程信息粘贴到这里…",
                    text: $pasted,
                    theme: store.theme,
                    minHeight: 190
                )

                if let status {
                    statusBanner(status)
                }

                Button {
                    parsePaste()
                } label: {
                    Text("解析文本")
                }
                .buttonStyle(PrimaryButtonStyle(accent: store.theme.accent))

                Text("解析后可以先预览，再决定是否覆盖现有课表。")
                    .font(.system(size: 10.5))
                    .foregroundStyle(store.theme.secondaryInk)
                    .frame(maxWidth: .infinity, alignment: .center)
            }
            .padding(16)
            .padding(.bottom, 30)
        }
    }

    private func statusBanner(_ text: String) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(alignment: .top, spacing: 7) {
                Image(systemName: isError ? "exclamationmark.triangle.fill" : "checkmark.circle.fill")
                    .font(.system(size: 11))
                    .foregroundStyle(isError ? Color(hex: "F05B4F") : Color(hex: "22A67A"))
                Text(text)
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundStyle(store.theme.ink)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if let debugInfo, isError {
                DisclosureGroup("诊断信息") {
                    Text(debugInfo)
                        .font(.system(size: 9, design: .monospaced))
                        .foregroundStyle(store.theme.secondaryInk)
                        .textSelection(.enabled)
                }
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(store.theme.secondaryInk)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(store.theme.cardFill)
    }

    // MARK: Actions

    private func extractFromWeb() {
        guard let webView = web.webView else {
            status = "网页还没有准备好，请稍等。"
            isError = true
            return
        }
        isExtracting = true
        status = nil
        debugInfo = nil
        webView.evaluateJavaScript(Self.extractionJS) { result, error in
            DispatchQueue.main.async {
                isExtracting = false
                if let error {
                    status = "读取失败：\(error.localizedDescription)"
                    isError = true
                    return
                }
                guard let json = result as? String else {
                    status = "页面没有返回可识别的数据，请确认已打开课表页面。"
                    isError = true
                    return
                }
                let parsedResult = TimetableParser.parseEAMSPayload(json, totalWeeks: store.settings.totalWeeks)
                debugInfo = parsedResult.debug
                if parsedResult.ok {
                    parsed = parsedResult.courses
                    status = "\(parsedResult.message)。请预览后导入。"
                    isError = false
                    showPreview = true
                } else {
                    status = parsedResult.message
                    isError = true
                }
            }
        }
    }

    private func parsePaste() {
        let result = TimetableParser.parsePaste(pasted, totalWeeks: store.settings.totalWeeks)
        if result.isEmpty {
            status = "没有解析到课程。请检查是否包含「周几」「第几节」和一至两门课程。"
            isError = true
            debugInfo = "输入长度：\(pasted.count) 字符\n示例：高等数学 A(上) | 张明 | 一教 A101 | 周一 1-2节 | 1-16周"
            return
        }
        parsed = result
        status = "解析到 \(result.count) 门次课程。"
        isError = false
        showPreview = true
    }

    // MARK: JavaScript

    static let extractionJS = #"""
    (function () {
      var result = { ok: false, courses: [], debug: '', title: document.title || '', url: location.href || '' };
      function clean(value) {
        return String(value || '')
          .replace(/\u00a0/g, ' ')
          .replace(/\r/g, '')
          .replace(/[ \t]+/g, ' ')
          .replace(/\n{3,}/g, '\n\n')
          .trim();
      }
      function weekdayOf(text) {
        var t = String(text || '').replace(/\s/g, '');
        if (/星期一|周一|礼拜一/.test(t)) return 1;
        if (/星期二|周二|礼拜二/.test(t)) return 2;
        if (/星期三|周三|礼拜三/.test(t)) return 3;
        if (/星期四|周四|礼拜四/.test(t)) return 4;
        if (/星期五|周五|礼拜五/.test(t)) return 5;
        if (/星期六|周六|礼拜六/.test(t)) return 6;
        if (/星期日|星期天|周日|周天|礼拜日|礼拜天/.test(t)) return 7;
        return 0;
      }
      function periodOf(text) {
        var t = String(text || '')
          .replace(/\d{1,2}:\d{2}\s*[-~—–至到]\s*\d{1,2}:\d{2}/g, ' ')
          .replace(/\s/g, '');
        var m = t.match(/第?(\d{1,2})[-~至到](\d{1,2})节?/);
        if (m) return [parseInt(m[1], 10), parseInt(m[2], 10)];
        m = t.match(/第?(\d{1,2})节/);
        if (m) return [parseInt(m[1], 10), parseInt(m[1], 10)];
        m = t.match(/^(\d{1,2})[-~](\d{1,2})$/);
        if (m) return [parseInt(m[1], 10), parseInt(m[2], 10)];
        m = t.match(/^第?(\d{1,2})$/);
        if (m) return [parseInt(m[1], 10), parseInt(m[1], 10)];
        return null;
      }
      function isNoise(text) {
        var t = String(text || '').replace(/\s/g, '');
        if (!t) return true;
        if (/^(节次|时间|上午|下午|晚上|课程|备注|未安排|无)$/.test(t)) return true;
        if (/^\d{1,2}:\d{2}/.test(t)) return true;
        return false;
      }
      function isHeaderCell(text) {
        return weekdayOf(text) > 0 && String(text || '').length <= 12;
      }

      // 金智 EAMS 的课表由 TaskActivity 脚本生成。直接读取 activities，
      // 比按表格列猜星期可靠：每个活动已经包含课程、教师、教室和周次。
      function eamsCleanName(value) {
        return String(value || '').replace(/\s*\(\s*\d{6,}(?:\.\d+)?\s*\)\s*$/, '').trim();
      }
      function eamsWeekText(bits, from) {
        var weeks = [];
        for (var i = 0; i < bits.length; i++) {
          if (bits.charAt(i) === '1') {
            var w = i - from + 2;
            if (w >= 1 && w <= 30) weeks.push(w);
          }
        }
        if (!weeks.length) return '';
        var parts = [];
        var start = weeks[0], prev = weeks[0];
        for (var j = 1; j < weeks.length; j++) {
          var w = weeks[j];
          if (w === prev + 1) { prev = w; continue; }
          parts.push(start === prev ? String(start) : start + '-' + prev);
          start = prev = w;
        }
        parts.push(start === prev ? String(start) : start + '-' + prev);
        return parts.join(',') + '周';
      }
      function eamsFrom() {
        var html = document.documentElement.innerHTML;
        var m = html.match(/table0\.marshalTable\(\s*(\d+)\s*,\s*(\d+)\s*,\s*(\d+)\s*\)/);
        return m ? parseInt(m[1], 10) : 2;
      }
      function eamsActivities() {
        var list = [];
        var wins = [window];
        try {
          for (var fi = 0; fi < window.frames.length; fi++) {
            try { wins.push(window.frames[fi]); } catch (e) {}
          }
        } catch (e) {}
        wins.forEach(function (win) {
          var t = null;
          try { t = win.table0; } catch (e) { t = null; }
          if (!t || !t.activities || !t.activities.length) return;
          var periods = 13;
          try {
            var u = parseInt(win.unitCount, 10);
            if (u >= 8 && u <= 20) periods = u;
          } catch (e) {}
          for (var idx = 0; idx < t.activities.length; idx++) {
            var bucket = t.activities[idx] || [];
            for (var k = 0; k < bucket.length; k++) {
              var a = bucket[k];
              if (!a || !a.courseName) continue;
              list.push({
                day: Math.floor(idx / periods) + 1,
                period: idx % periods + 1,
                name: eamsCleanName(a.courseName),
                teacher: String(a.teacherName || '').trim(),
                room: String(a.roomName || '').trim(),
                weeks: String(a.vaildWeeks || '')
              });
            }
          }
        });
        if (!list.length) {
          var scripts = '';
          wins.forEach(function (win) {
            try {
              scripts += Array.prototype.slice.call(win.document.scripts).map(function (s) { return s.textContent || ''; }).join('\n') + '\n';
            } catch (e) {}
          });
          var re = /new TaskActivity\(((?:"[^"]*"\s*,\s*)+)\);\s*index\s*=\s*(\d+)\s*\*\s*unitCount\s*\+\s*(\d+)/g;
          var m;
          while ((m = re.exec(scripts))) {
            var args = [];
            var ar = /"([^"]*)"/g, am;
            while ((am = ar.exec(m[1]))) args.push(am[1]);
            if (args.length < 7) continue;
            list.push({
              day: parseInt(m[2], 10) + 1,
              period: parseInt(m[3], 10) + 1,
              name: eamsCleanName(args[3]),
              teacher: String(args[1] || '').trim(),
              room: String(args[5] || '').trim(),
              weeks: String(args[6] || '')
            });
          }
        }
        return list;
      }
      function parseEamsActivities() {
        var list = eamsActivities();
        if (!list.length) return false;
        var from = eamsFrom();
        var groups = {};
        list.forEach(function (a) {
          var key = [a.day, a.name, a.teacher, a.room].join('|');
          if (!groups[key]) {
            groups[key] = { day: a.day, name: a.name, teacher: a.teacher, room: a.room, weeks: a.weeks, periods: [] };
          }
          var g = groups[key];
          if (g.weeks.length < a.weeks.length) {
            g.weeks = g.weeks + new Array(a.weeks.length - g.weeks.length + 1).join('0');
          }
          var merged = '';
          for (var bi = 0; bi < g.weeks.length; bi++) {
            merged += (g.weeks.charAt(bi) === '1' || a.weeks.charAt(bi) === '1') ? '1' : '0';
          }
          g.weeks = merged;
          if (g.periods.indexOf(a.period) < 0) g.periods.push(a.period);
        });
        Object.keys(groups).forEach(function (key) {
          var g = groups[key];
          var periods = g.periods.sort(function (a, b) { return a - b; });
          function emit(start, end) {
            var weeksText = eamsWeekText(g.weeks, from);
            var text = [g.name, g.teacher, g.room, weeksText].filter(Boolean).join('\n');
            addCourse(text, g.day, start, end);
          }
          var start = periods[0], prev = periods[0];
          for (var j = 1; j < periods.length; j++) {
            var p = periods[j];
            if (p === prev + 1) { prev = p; continue; }
            emit(start, prev);
            start = prev = p;
          }
          emit(start, prev);
        });
        result.ok = result.courses.length > 0;
        result.debug = 'EAMS activities=' + list.length + ' groups=' + Object.keys(groups).length + ' courses=' + result.courses.length;
        return result.ok;
      }

      if (parseEamsActivities()) return JSON.stringify(result);

      var tables = Array.prototype.slice.call(document.querySelectorAll('table'));
      var best = null;
      var debugLines = [];
      tables.forEach(function (table, tableIndex) {
        var rows = Array.prototype.slice.call(table.rows || []);
        if (rows.length < 3) return;
        var matrix = [];
        for (var r = 0; r < rows.length; r++) {
          matrix[r] = matrix[r] || [];
          var col = 0;
          var cells = Array.prototype.slice.call(rows[r].cells || []);
          for (var ci = 0; ci < cells.length; ci++) {
            while (matrix[r][col]) col++;
            var cell = cells[ci];
            var cs = cell.colSpan || 1;
            var rs = cell.rowSpan || 1;
            var text = clean(cell.innerText || cell.textContent || '');
            for (var dr = 0; dr < rs; dr++) {
              matrix[r + dr] = matrix[r + dr] || [];
              for (var dc = 0; dc < cs; dc++) {
                matrix[r + dr][col + dc] = { text: text, cell: cell, row: r, col: col };
              }
            }
            col += cs;
          }
        }
        var width = 0;
        matrix.forEach(function (row) { width = Math.max(width, row.length); });
        if (width < 3 || matrix.length < 4) return;

        var headerRow = -1;
        var colWeekday = {};
        for (var hr = 0; hr < Math.min(4, matrix.length); hr++) {
          var found = {};
          for (var c = 0; c < matrix[hr].length; c++) {
            var entry = matrix[hr][c];
            if (!entry) continue;
            var wd = weekdayOf(entry.text);
            if (wd > 0 && String(entry.text).replace(/\s/g, '').length <= 12) {
              found[c] = wd;
            }
          }
          if (Object.keys(found).length >= 3) {
            headerRow = hr;
            colWeekday = found;
            break;
          }
        }

        if (headerRow < 0 || Object.keys(colWeekday).length < 3) return;

        var score = Object.keys(colWeekday).length * 10 + matrix.length;
        if (!best || score > best.score) {
          best = {
            table: table,
            matrix: matrix,
            headerRow: headerRow,
            colWeekday: colWeekday,
            score: score,
            index: tableIndex
          };
        }
        debugLines.push('table#' + tableIndex + ' rows=' + matrix.length + ' cols=' + width + ' header=' + headerRow + ' days=' + Object.keys(colWeekday).length);
      });

      function addCourse(text, wd, start, end) {
        if (!text || isNoise(text) || isHeaderCell(text)) return;
        if (start < 1 || end < start) return;
        result.courses.push({
          weekday: wd,
          start: Math.min(13, start),
          end: Math.min(13, end),
          text: text
        });
      }

      if (best) {
        var matrix = best.matrix;
        var processed = {};
        var cellSeq = 0;
        for (var r = best.headerRow + 1; r < matrix.length; r++) {
          for (var c = 0; c < matrix[r].length; c++) {
            var entry = matrix[r][c];
            if (!entry) continue;
            var wd = best.colWeekday[c];
            if (!wd) continue;
            if (weekdayOf(entry.text) > 0 && String(entry.text).length <= 12) continue;
            if (!entry.cell.__suepId) entry.cell.__suepId = ++cellSeq;
            var key = entry.cell.__suepId + '-' + wd;
            if (processed[key]) continue;
            processed[key] = true;

            var minRow = r;
            var maxRow = r;
            for (var rr = 0; rr < matrix.length; rr++) {
              var target = matrix[rr] && matrix[rr][c];
              if (target && target.cell === entry.cell) {
                minRow = Math.min(minRow, rr);
                maxRow = Math.max(maxRow, rr);
              }
            }

            var startPeriod = null;
            var endPeriod = null;
            for (var pr = minRow; pr <= maxRow; pr++) {
              var label = matrix[pr] && matrix[pr][0] ? matrix[pr][0].text : '';
              var range = periodOf(label);
              if (range) {
                if (startPeriod === null) startPeriod = range[0];
                if (range[1] > (endPeriod || 0)) endPeriod = range[1];
              }
            }
            if (startPeriod === null) {
              startPeriod = Math.max(1, minRow - best.headerRow);
              endPeriod = Math.max(startPeriod, maxRow - best.headerRow);
            }
            if (endPeriod === null) endPeriod = startPeriod;
            if (endPeriod - startPeriod > 6) endPeriod = startPeriod;
            addCourse(entry.text, wd, startPeriod, endPeriod);
          }
        }
        result.ok = result.courses.length > 0;
        result.debug = 'tables=' + tables.length + ' | ' + debugLines.join(' ; ') + ' | courses=' + result.courses.length;
        if (!result.ok) result.debug += ' | bestText=' + clean(best.table.innerText).slice(0, 300);
      }

      if (!result.ok) {
        var names = ['activities', 'courseTable', 'courseTableData', 'courses', 'timetable', 'scheduleData'];
        var seenObjects = [];
        var items = [];
        function textOf(value) {
          if (value === null || value === undefined) return '';
          if (Array.isArray(value)) {
            return value.map(function (item) {
              if (typeof item === 'string') return item;
              if (item && typeof item === 'object') return item.name || item.teacherName || item.place || '';
              return '';
            }).filter(Boolean).join('、');
          }
          if (typeof value === 'object') return value.name || value.teacherName || value.place || '';
          return String(value);
        }
        function collect(object, depth) {
          if (!object || depth > 4 || items.length > 100) return;
          if (typeof object !== 'object') return;
          if (seenObjects.indexOf(object) >= 0) return;
          seenObjects.push(object);
          if (Array.isArray(object)) {
            object.forEach(function (value) { collect(value, depth + 1); });
            return;
          }
          var day = object.day || object.weekday || object.dayOfWeek || object.weekDay;
          var start = object.start || object.startUnit || object.startPeriod || object.startSection;
          var end = object.end || object.endUnit || object.endPeriod || object.endSection;
          var name = object.courseName || object.name || (object.course && (object.course.name || object.course.courseName));
          if (day && start && end && name) {
            var teacher = textOf(object.teacher || object.teachers || (object.course && object.course.teachers));
            var room = textOf(object.place || object.room || object.classroom || (object.course && object.course.place));
            var weeks = textOf(object.weeks || object.week || (object.course && object.course.weeks));
            if (weeks && !/周$/.test(weeks)) weeks = weeks + '周';
            items.push({
              weekday: parseInt(day, 10),
              start: parseInt(start, 10),
              end: parseInt(end, 10),
              text: [textOf(name), teacher, room, weeks].filter(Boolean).join('\n')
            });
            return;
          }
          Object.keys(object).forEach(function (key) {
            if (key === 'course' && object.course) collect(object.course, depth + 1);
            else if (key === 'activities' || key === 'courses' || key === 'data' || key === 'list') collect(object[key], depth + 1);
          });
        }
        names.forEach(function (name) {
          try {
            if (window[name]) collect(window[name], 0);
          } catch (e) {}
        });
        if (items.length) {
          result.courses = items;
          result.ok = true;
          result.debug = (result.debug ? result.debug + ' | ' : '') + 'globalItems=' + items.length;
        }
      }

      if (!result.debug) {
        result.debug = 'tables=' + tables.length + ' | 未找到课表表格。请滚动到课表位置，等待加载完成后重试。';
      }
      return JSON.stringify(result);
    })();
    """#
}

struct ImportPreviewView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss
    let courses: [ParsedCourse]
    let source: String
    let onImport: (Bool) -> Void

    @State private var replaceAll = true

    var body: some View {
        NavigationStack {
            ZStack {
                ThemeBackground(theme: store.theme, customImage: nil)
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack(spacing: 10) {
                            IconBadge(symbol: "checkmark.seal.fill", tint: Color(hex: "22A67A"), size: 42)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("识别到 \(courses.count) 门次课程")
                                    .font(.system(size: 16, weight: .bold, design: .rounded))
                                    .foregroundStyle(store.theme.ink)
                                Text("来源：\(source)")
                                    .font(.system(size: 11))
                                    .foregroundStyle(store.theme.secondaryInk)
                            }
                            Spacer()
                        }
                        .padding(.top, 4)

                        VStack(spacing: 8) {
                            ForEach(courses) { course in
                                HStack(spacing: 10) {
                                    RoundedRectangle(cornerRadius: 2)
                                        .fill(Color(hex: course.colorHex))
                                        .frame(width: 4, height: 38)
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(course.name)
                                            .font(.system(size: 13, weight: .bold, design: .rounded))
                                            .foregroundStyle(store.theme.ink)
                                            .lineLimit(1)
                                        Text("\(course.weekdayName) \(course.periodText) · \(course.weeksText)")
                                            .font(.system(size: 10.5))
                                            .foregroundStyle(store.theme.secondaryInk)
                                        Text([course.classroom, course.teacher].filter { !$0.isEmpty }.joined(separator: " · "))
                                            .font(.system(size: 10))
                                            .foregroundStyle(store.theme.secondaryInk.opacity(0.85))
                                            .lineLimit(1)
                                    }
                                    Spacer()
                                }
                                .padding(10)
                                .background(
                                    RoundedRectangle(cornerRadius: 13, style: .continuous)
                                        .fill(store.theme.cardFill)
                                )
                            }
                        }

                        Toggle(isOn: $replaceAll) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("覆盖现有课表")
                                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                                    .foregroundStyle(store.theme.ink)
                                Text("关闭时，新课程会追加到现有课表")
                                    .font(.system(size: 10.5))
                                    .foregroundStyle(store.theme.secondaryInk)
                            }
                        }
                        .tint(store.theme.accent)
                        .padding(12)
                        .background(
                            RoundedRectangle(cornerRadius: 15, style: .continuous)
                                .fill(store.theme.cardFill)
                        )

                        Button {
                            onImport(replaceAll)
                            dismiss()
                        } label: {
                            Text("导入 \(courses.count) 门次课程")
                        }
                        .buttonStyle(PrimaryButtonStyle(accent: store.theme.accent))
                        .padding(.top, 4)
                    }
                    .padding(16)
                    .padding(.bottom, 24)
                }
            }
            .navigationTitle("导入预览")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("取消") { dismiss() }
                }
            }
        }
    }
}
