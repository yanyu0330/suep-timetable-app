import SwiftUI
import UIKit
import WebKit
import Network

// MARK: - Buttons

struct PrimaryButtonStyle: ButtonStyle {
    let accent: Color
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 15, weight: .semibold, design: .rounded))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(accent)
                    .shadow(color: accent.opacity(0.28), radius: 12, x: 0, y: 6)
            )
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.9 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.8), value: configuration.isPressed)
    }
}

struct SoftButtonStyle: ButtonStyle {
    let theme: AppTheme
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 14, weight: .semibold, design: .rounded))
            .foregroundStyle(theme.ink)
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .fill(theme.cardFill)
                    .overlay(
                        RoundedRectangle(cornerRadius: 13, style: .continuous)
                            .stroke(theme.cardStroke, lineWidth: 1)
                    )
            )
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
    }
}

// MARK: - Chips & tags

struct Chip: View {
    let text: String
    let isSelected: Bool
    let theme: AppTheme
    var action: (() -> Void)?

    var body: some View {
        Button {
            action?()
        } label: {
            Text(text)
                .font(.system(size: 12.5, weight: .semibold, design: .rounded))
                .foregroundStyle(isSelected ? Color.white : theme.ink.opacity(0.82))
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(
                    Capsule(style: .continuous)
                        .fill(isSelected ? theme.accent : theme.cardFill)
                        .overlay(
                            Capsule(style: .continuous)
                                .stroke(isSelected ? Color.clear : theme.cardStroke, lineWidth: 1)
                        )
                )
        }
        .buttonStyle(.plain)
    }
}

struct PillTag: View {
    let text: String
    let color: Color
    var body: some View {
        Text(text)
            .font(.system(size: 10.5, weight: .semibold, design: .rounded))
            .foregroundStyle(color)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(Capsule().fill(color.opacity(0.12)))
    }
}

struct IconBadge: View {
    let symbol: String
    let tint: Color
    var size: CGFloat = 40
    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: size * 0.42, weight: .semibold))
            .foregroundStyle(tint)
            .frame(width: size, height: size)
            .background(
                RoundedRectangle(cornerRadius: size * 0.32, style: .continuous)
                    .fill(tint.opacity(0.12))
            )
    }
}

// MARK: - Progress

struct ProgressBar: View {
    let value: Double
    let color: Color
    var height: CGFloat = 7
    var track: Color = Color.black.opacity(0.08)

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule().fill(track)
                Capsule()
                    .fill(color)
                    .frame(width: max(0, min(1, value)) * proxy.size.width)
            }
        }
        .frame(height: height)
    }
}

struct ProgressRing: View {
    let value: Double
    let color: Color
    var lineWidth: CGFloat = 6
    var size: CGFloat = 54

    var body: some View {
        ZStack {
            Circle().stroke(color.opacity(0.14), lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: max(0.001, min(1, value)))
                .stroke(color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
            Text("\(Int(value * 100))%")
                .font(.system(size: size * 0.22, weight: .bold, design: .rounded))
                .foregroundStyle(color)
        }
        .frame(width: size, height: size)
    }
}

// MARK: - Inputs

struct ThemedField: View {
    let title: String
    let placeholder: String
    @Binding var text: String
    let theme: AppTheme
    var keyboard: UIKeyboardType = .default
    var showsTitle: Bool = true
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if showsTitle {
                Text(title)
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundStyle(theme.secondaryInk)
            }
            TextField(placeholder, text: $text)
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(theme.ink)
                .keyboardType(keyboard)
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .background(
                    RoundedRectangle(cornerRadius: 13, style: .continuous)
                        .fill(theme.fieldFill)
                        .overlay(
                            RoundedRectangle(cornerRadius: 13, style: .continuous)
                                .stroke(theme.cardStroke, lineWidth: 1)
                        )
                )
        }
    }
}

struct ThemedSecureField: View {
    let title: String
    let placeholder: String
    @Binding var text: String
    let theme: AppTheme
    var showsTitle: Bool = true

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if showsTitle {
                Text(title)
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundStyle(theme.secondaryInk)
            }
            SecureField(placeholder, text: $text)
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(theme.ink)
                .textContentType(.password)
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .background(
                    RoundedRectangle(cornerRadius: 13, style: .continuous)
                        .fill(theme.fieldFill)
                        .overlay(
                            RoundedRectangle(cornerRadius: 13, style: .continuous)
                                .stroke(theme.cardStroke, lineWidth: 1)
                        )
                )
        }
    }
}

struct ThemedTextEditor: View {
    let title: String
    let placeholder: String
    @Binding var text: String
    let theme: AppTheme
    var minHeight: CGFloat = 96

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 12, weight: .semibold, design: .rounded))
                .foregroundStyle(theme.secondaryInk)
            ZStack(alignment: .topLeading) {
                if text.isEmpty {
                    Text(placeholder)
                        .font(.system(size: 14))
                        .foregroundStyle(theme.secondaryInk.opacity(0.7))
                        .padding(.horizontal, 16)
                        .padding(.vertical, 14)
                }
                TextEditor(text: $text)
                    .font(.system(size: 14))
                    .foregroundStyle(theme.ink)
                    .scrollContentBackground(.hidden)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                    .frame(minHeight: minHeight)
            }
            .background(
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .fill(theme.fieldFill)
                    .overlay(
                        RoundedRectangle(cornerRadius: 13, style: .continuous)
                            .stroke(theme.cardStroke, lineWidth: 1)
                    )
            )
        }
    }
}

struct FieldRow<Content: View>: View {
    let title: String
    let theme: AppTheme
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 12, weight: .semibold, design: .rounded))
                .foregroundStyle(theme.secondaryInk)
            content
        }
    }
}

struct SheetHandle: View {
    var body: some View {
        Capsule()
            .fill(Color.secondary.opacity(0.35))
            .frame(width: 38, height: 5)
            .padding(.top, 8)
            .padding(.bottom, 2)
    }
}

// MARK: - Empty state

struct EmptyState: View {
    let symbol: String
    let title: String
    let message: String
    let theme: AppTheme
    var actionTitle: String?
    var action: (() -> Void)?

    var body: some View {
        VStack(spacing: 14) {
            Image(systemName: symbol)
                .font(.system(size: 34, weight: .light))
                .foregroundStyle(theme.accent.opacity(0.8))
            Text(title)
                .font(.system(size: 17, weight: .bold, design: .rounded))
                .foregroundStyle(theme.ink)
            Text(message)
                .font(.system(size: 13))
                .foregroundStyle(theme.secondaryInk)
                .multilineTextAlignment(.center)
                .lineSpacing(3)
            if let actionTitle, let action {
                Button(actionTitle, action: action)
                    .buttonStyle(PrimaryButtonStyle(accent: theme.accent))
                    .frame(maxWidth: 220)
                    .padding(.top, 4)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 34)
        .padding(.horizontal, 20)
    }
}

// MARK: - Web

@MainActor
final class WebSession: NSObject, ObservableObject, WKNavigationDelegate, WKUIDelegate, WKScriptMessageHandler {
    @Published var isLoading = false
    @Published var progress: Double = 0
    @Published var canGoBack = false
    @Published var canGoForward = false
    @Published var pageTitle = ""
    @Published var currentURL: URL?
    @Published var errorMessage: String?
    @Published var errorDetail: String?
    @Published var finishCount = 0
    @Published var autoLoginMessage: String?
    @Published var pageZoom: CGFloat = 1.0

    var credentialTarget: CredentialTarget?
    weak var webView: WKWebView?
    private var observations: [NSKeyValueObservation] = []
    private let pathMonitor = NWPathMonitor()
    private let pathQueue = DispatchQueue(label: "com.shiep.timetable.web-path")
    private var didStartPathMonitor = false
    private var lastPathSatisfied = false
    private var lastErrorCode: Int?
    private var lastRequestedURL: URL?
    private var lastAutoLoginURL: String?
    private var autoLoginAttemptCount = 0
    private var foregroundObserver: NSObjectProtocol?

    deinit {
        pathMonitor.cancel()
        if let foregroundObserver {
            NotificationCenter.default.removeObserver(foregroundObserver)
        }
    }

    func attach(_ webView: WKWebView) {
        self.webView = webView
        webView.navigationDelegate = self
        webView.uiDelegate = self
        webView.pageZoom = pageZoom
        let controller = webView.configuration.userContentController
        controller.removeScriptMessageHandler(forName: "ssoLogin")
        controller.add(self, name: "ssoLogin")
        controller.removeAllUserScripts()
        startPathMonitorIfNeeded()
        startForegroundRetryIfNeeded()
        observations = [
            webView.observe(\.canGoBack, options: [.new]) { [weak self] webView, _ in
                Task { @MainActor in self?.canGoBack = webView.canGoBack }
            },
            webView.observe(\.canGoForward, options: [.new]) { [weak self] webView, _ in
                Task { @MainActor in self?.canGoForward = webView.canGoForward }
            },
            webView.observe(\.estimatedProgress, options: [.new]) { [weak self] webView, _ in
                Task { @MainActor in self?.progress = webView.estimatedProgress }
            },
            webView.observe(\.title, options: [.new]) { [weak self] webView, _ in
                Task { @MainActor in
                    if let title = webView.title, !title.isEmpty { self?.pageTitle = title }
                }
            },
            webView.observe(\.url, options: [.new]) { [weak self] webView, _ in
                Task { @MainActor in self?.currentURL = webView.url }
            }
        ]
    }

    func load(_ url: URL) {
        lastRequestedURL = url
        lastErrorCode = nil
        errorMessage = nil
        errorDetail = nil
        autoLoginMessage = nil
        lastAutoLoginURL = nil
        autoLoginAttemptCount = 0
        webView?.load(URLRequest(url: url))
    }

    func goBack() { webView?.goBack() }
    func goForward() { webView?.goForward() }

    func reload() {
        errorMessage = nil
        errorDetail = nil
        lastErrorCode = nil
        if let webView, webView.url != nil {
            webView.reload()
        } else if let url = lastRequestedURL {
            webView?.load(URLRequest(url: url))
        }
    }

    func zoomIn() { setPageZoom(pageZoom + 0.15) }
    func zoomOut() { setPageZoom(pageZoom - 0.15) }
    func resetZoom() { setPageZoom(1.0) }

    private func setPageZoom(_ value: CGFloat) {
        let clamped = min(max(value, 0.6), 3.0)
        let stepped = (clamped * 100).rounded() / 100
        pageZoom = stepped
        webView?.pageZoom = stepped
    }

    func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
        isLoading = true
        errorMessage = nil
        errorDetail = nil
        lastErrorCode = nil
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        isLoading = false
        lastErrorCode = nil
        canGoBack = webView.canGoBack
        canGoForward = webView.canGoForward
        if let title = webView.title, !title.isEmpty { pageTitle = title }
        finishCount += 1

        let expectedURL = webView.url
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) { [weak self, weak webView] in
            guard let self, let webView, webView.url == expectedURL else { return }
            self.attemptAutoLogin()
        }
    }

    private func attemptAutoLogin() {
        guard let webView, let url = webView.url else { return }
        guard let target = credentialTarget ?? CredentialTarget.matching(url: url) else { return }
        guard let credential = CredentialKeychain.load(target), credential.autoLogin else { return }

        let key = url.absoluteString
        guard lastAutoLoginURL != key, autoLoginAttemptCount < 3 else { return }
        lastAutoLoginURL = key
        autoLoginAttemptCount += 1

        webView.callAsyncJavaScript(
            AutoLoginScript.source,
            arguments: ["username": credential.username, "password": credential.password],
            in: nil,
            in: .page
        ) { [weak self] result in
            Task { @MainActor in
                guard let self else { return }
                guard case .success(let value) = result,
                      let payload = value as? [String: Any],
                      payload["hasPassword"] as? Bool == true else { return }

                let filled = payload["filled"] as? Bool == true
                let submitted = payload["submitted"] as? Bool == true
                let needsCaptcha = payload["needsCaptcha"] as? Bool == true
                let userMissing = payload["userMissing"] as? Bool == true

                guard filled else { return }
                if userMissing {
                    self.autoLoginMessage = "已填入\(target.shortTitle)密码，请手动补全账号。"
                } else if needsCaptcha {
                    self.autoLoginMessage = "已填入\(target.shortTitle)账号，请完成验证码后登录。"
                } else if submitted {
                    self.autoLoginMessage = "已用保存的\(target.shortTitle)账号自动登录。"
                } else {
                    self.autoLoginMessage = "已填入\(target.shortTitle)账号，请手动点登录。"
                }
            }
        }
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        isLoading = false
        present(error)
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        isLoading = false
        present(error)
    }

    private func present(_ error: Error) {
        let nsError = error as NSError
        guard nsError.code != NSURLErrorCancelled else { return }
        lastErrorCode = nsError.code
        switch nsError.code {
        case NSURLErrorTimedOut:
            errorMessage = "连接超时。请确认校园网或 VPN 已连接；如果访问的是校内地址，还需要在系统设置中允许本 App 使用「本地网络」。网络恢复后会自动重试。"
        case NSURLErrorNotConnectedToInternet, NSURLErrorNetworkConnectionLost:
            errorMessage = "网络连接已断开。请重新连接校园网或 VPN，网络恢复后会自动重试。"
        case NSURLErrorCannotFindHost, NSURLErrorDNSLookupFailed:
            errorMessage = "找不到校内服务器。请确认已连接校园网，或换用移动数据/VPN 后重试。"
        case NSURLErrorCannotConnectToHost:
            errorMessage = "无法建立连接。服务器拒绝了连接，可能是校园网准入、VPN 未覆盖该域名，或学校服务端口被拦截。"
        case NSURLErrorAppTransportSecurityRequiresSecureConnection:
            errorMessage = "iOS 拦截了这次网页连接（ATS）。校内 HTTP 地址需要 App 的网页安全策略放行，或改用 HTTPS。"
        case NSURLErrorSecureConnectionFailed, NSURLErrorServerCertificateUntrusted:
            errorMessage = "网页证书校验失败。校园网关/VPN 可能替换了证书，请切换网络后重试。"
        default:
            errorMessage = nsError.localizedDescription
        }

        let failedURL = webView?.url?.absoluteString ?? lastRequestedURL?.absoluteString ?? "未知地址"
        let time = Date().formatted(date: .numeric, time: .standard)
        errorDetail = "失败地址：\(failedURL)\n错误域：\(nsError.domain)\n错误码：\(nsError.code)\n时间：\(time)"
    }

    private func startPathMonitorIfNeeded() {
        guard !didStartPathMonitor else { return }
        didStartPathMonitor = true
        pathMonitor.pathUpdateHandler = { [weak self] path in
            Task { @MainActor in
                guard let self else { return }
                let satisfied = path.status == .satisfied
                let recovered = satisfied && !self.lastPathSatisfied
                self.lastPathSatisfied = satisfied
                guard recovered, self.isRecoverableNetworkError else { return }
                self.errorMessage = nil
                if let url = self.webView?.url ?? self.lastRequestedURL {
                    self.webView?.load(URLRequest(url: url))
                }
            }
        }
        pathMonitor.start(queue: pathQueue)
    }

    private func startForegroundRetryIfNeeded() {
        guard foregroundObserver == nil else { return }
        foregroundObserver = NotificationCenter.default.addObserver(
            forName: UIApplication.didBecomeActiveNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                guard let self,
                      self.errorMessage != nil,
                      self.isRecoverableNetworkError else { return }
                self.reload()
            }
        }
    }

    private var isRecoverableNetworkError: Bool {
        guard let code = lastErrorCode else { return false }
        switch code {
        case NSURLErrorTimedOut, NSURLErrorNotConnectedToInternet, NSURLErrorNetworkConnectionLost,
             NSURLErrorCannotFindHost, NSURLErrorDNSLookupFailed, NSURLErrorCannotConnectToHost:
            return true
        default:
            return false
        }
    }
}

extension WebSession {
    func webView(_ webView: WKWebView,
                 createWebViewWith configuration: WKWebViewConfiguration,
                 for navigationAction: WKNavigationAction,
                 windowFeatures: WKWindowFeatures) -> WKWebView? {
        // 教育平台大量课程/资源链接使用 target="_blank" 或 window.open，
        // WKWebView 默认会直接忽略，表现为「点了没反应」。这里改成当前页打开。
        if navigationAction.targetFrame == nil,
           let url = navigationAction.request.url,
           url.scheme?.hasPrefix("http") == true {
            let request = navigationAction.request
            // 不要在 window.open 的代理回调里同步 load，等这次导航决策结束后再进当前 WebView。
            DispatchQueue.main.async { [weak webView] in
                webView?.load(request)
            }
        }
        return nil
    }

    func webView(_ webView: WKWebView,
                 runJavaScriptAlertPanelWithMessage message: String,
                 initiatedByFrame frame: WKFrameInfo,
                 completionHandler: @escaping () -> Void) {
        let alert = UIAlertController(title: nil, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "好", style: .default) { _ in completionHandler() })
        present(alert, from: webView, fallback: completionHandler)
    }

    func webView(_ webView: WKWebView,
                 runJavaScriptConfirmPanelWithMessage message: String,
                 initiatedByFrame frame: WKFrameInfo,
                 completionHandler: @escaping (Bool) -> Void) {
        let alert = UIAlertController(title: nil, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "取消", style: .cancel) { _ in completionHandler(false) })
        alert.addAction(UIAlertAction(title: "确定", style: .default) { _ in completionHandler(true) })
        present(alert, from: webView, fallback: { completionHandler(false) })
    }

    func webView(_ webView: WKWebView,
                 runJavaScriptTextInputPanelWithPrompt prompt: String,
                 defaultText: String?,
                 initiatedByFrame frame: WKFrameInfo,
                 completionHandler: @escaping (String?) -> Void) {
        let alert = UIAlertController(title: nil, message: prompt, preferredStyle: .alert)
        alert.addTextField { field in field.text = defaultText }
        alert.addAction(UIAlertAction(title: "取消", style: .cancel) { _ in completionHandler(nil) })
        alert.addAction(UIAlertAction(title: "确定", style: .default) { _ in
            completionHandler(alert.textFields?.first?.text)
        })
        present(alert, from: webView, fallback: { completionHandler(nil) })
    }

    private func present(_ alert: UIAlertController,
                         from webView: WKWebView,
                         fallback: @escaping () -> Void) {
        guard let root = webView.window?.rootViewController else {
            fallback()
            return
        }
        var top = root
        while let presented = top.presentedViewController {
            top = presented
        }
        top.present(alert, animated: true)
    }
}

extension WebSession {
    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        if message.name == "ssoLogin" {
            // 教务系统入口一的旧 onclick 在 WKWebView 里不可靠；
            // 页面脚本改为发消息，由原生直接载入预取好的统一认证表单。
            SSOLoginLoader.load(into: self)
            return
        }
    }
}

enum WebPageMode: String, CaseIterable, Identifiable {
    case mobile
    case desktop

    var id: String { rawValue }

    var title: String {
        switch self {
        case .mobile: return "手机版"
        case .desktop: return "电脑版"
        }
    }

    var icon: String {
        switch self {
        case .mobile: return "iphone"
        case .desktop: return "desktopcomputer"
        }
    }

    var contentMode: WKWebpagePreferences.ContentMode {
        switch self {
        case .mobile: return .mobile
        case .desktop: return .desktop
        }
    }

    /// 智慧树/学习通等平台用 UA 判断端，仅设置 preferredContentMode 不一定够。
    var userAgent: String? {
        switch self {
        case .mobile:
            return nil
        case .desktop:
            return "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Safari/605.1.15"
        }
    }
}

struct WebViewRepresentable: UIViewRepresentable {
    let url: URL
    @ObservedObject var session: WebSession
    var preferredContentMode: WKWebpagePreferences.ContentMode = .recommended
    var pageMode: WebPageMode = .mobile
    var fixEAMS: Bool = false
    /// 有些站点只对特定 UA 放行，但页面本身是响应式的；用这个覆盖 UA/布局。
    var userAgentOverride: String? = nil
    var forceLayout: WKWebpagePreferences.ContentMode? = nil
    /// 统一认证页需要先用 URLSession 取回 HTML，不能在 makeUIView 里直接 load 原始 URL（会预连接 http service 卡住）。
    var loadSSOOnAttach: Bool = false

    /// 教务系统是十几年前的桌面页面：有会挡住点击的浏览器提示层，
    /// 链接又常带 target="_blank"，在 WKWebView 里会表现为「点了没反应」。
    /// 统一认证的移动页把整个容器设成 display:none，等 jQuery ready 后再 fadeIn。
    /// 但页面的 service 指向 http://jw...，WebKit 会预连接并卡住，ready 迟迟不触发，页面就一直是白屏。
    /// 在文档开始时先把容器强制显示，登录表单就能立即出现。
    private static let ssoRevealJS = #"""
    (function () {
      try {
        var style = document.createElement('style');
        style.id = 'suep-sso-reveal';
        style.textContent = 'body{background:#eef3fb!important;overflow:auto!important;} body::before{content:"上海电力大学统一身份认证";display:block;text-align:center;font-size:20px;font-weight:700;color:#1c2b45;padding:18px 0 14px;} .mobile_bg{display:block!important;opacity:1!important;height:auto!important;min-height:100vh!important;background:#eef3fb!important;padding:8px 0 32px!important;} .mobile_top,.mobile_top_placeholder{display:none!important;} .auth_bg,.auth_page_wrapper,.browser-hint{display:none!important;} .auth_tab_content_item{background:#fff!important;border:1px solid #dbe3f0!important;border-radius:16px!important;margin:0 20px!important;padding:24px 20px!important;box-shadow:0 10px 30px rgba(28,43,69,.08)!important;} .auth_icon{display:none!important;} .auth_input{width:100%!important;box-sizing:border-box!important;border:1px solid #d5dce8!important;border-radius:9px!important;padding:12px!important;font-size:16px!important;margin:6px 0!important;} .auth_login_btn{width:100%!important;border-radius:9px!important;padding:12px!important;font-size:16px!important;background:#2f6bff!important;border-color:#2f6bff!important;color:#fff!important;} .auth_login_forgetpwd{margin-top:14px!important;text-align:center!important;}';
        (document.head || document.documentElement).appendChild(style);
      } catch (e) {}
    })();
    """#

    private static let eamsFixJS = #"""
    (function () {
      function fixDom() {
        try {
          document.querySelectorAll('.browser-hint').forEach(function (n) { n.remove(); });
          document.querySelectorAll('a[target="_blank"],a[target="_new"],form[target="_blank"]').forEach(function (n) { n.target = '_self'; });
          if (!document.querySelector('meta[name="viewport"]')) {
            var m = document.createElement('meta');
            m.name = 'viewport';
            m.content = 'width=1024';
            document.head.appendChild(m);
          }
          var style = document.getElementById('suep-eams-fix-style');
          if (!style) {
            style = document.createElement('style');
            style.id = 'suep-eams-fix-style';
            style.textContent = '.browser-hint{display:none!important;visibility:hidden!important;pointer-events:none!important;} html,body{overflow:auto!important;} img{max-width:100%!important;height:auto!important;}';
            (document.head || document.documentElement).appendChild(style);
          }
          document.documentElement.style.webkitTextSizeAdjust = '100%';
          // 本科生院首页会把公众号二维码放大成整屏方块，挡住导航；只藏掉这种大号方图。
          document.querySelectorAll('img,div,section,a,span,iframe,canvas').forEach(function (node) {
            var w = node.clientWidth, h = node.clientHeight;
            if (w > 260 && Math.abs(w - h) < 24) {
              var bg = '';
              try { bg = getComputedStyle(node).backgroundImage || ''; } catch (e) {}
              if (node.tagName === 'IMG' || bg.indexOf('url(') >= 0) { node.style.display = 'none'; }
            }
          });
          bindSSO();
          addSSOEntryButton();
        } catch (e) {}
      }

      // 入口一的 inline onclick="return bg.Go(this,null)" 在 WKWebView 里经常不触发；
      // 即使触发，直接导航到 CAS 也会因为 http service 预连接而白屏。
      // 这里统一改成发消息给原生，由原生载入预取好的统一认证表单。
      function openSSO() {
        try {
          if (window.webkit && window.webkit.messageHandlers && window.webkit.messageHandlers.ssoLogin) {
            window.webkit.messageHandlers.ssoLogin.postMessage('eams');
            return;
          }
        } catch (e) {}
        window.location.href = '/eams/login.action';
      }

      function bindSSO() {
        var anchors = document.querySelectorAll('a[href]');
        for (var i = 0; i < anchors.length; i++) {
          var a = anchors[i];
          var href = String(a.getAttribute('href') || '');
          var text = String(a.textContent || '').replace(/\s/g, '');
          var isEntry = /\/eams\/login\.action(?:$|[?#])/i.test(href) ||
            (text.indexOf('统一身份认证') >= 0 && href.indexOf('login.action') >= 0);
          if (!isEntry || a.getAttribute('data-suep-sso') === '1') continue;
          a.setAttribute('data-suep-sso', '1');
          // 覆盖旧页面的 bg.Go，阻止它自己跳转或 window.open。
          a.setAttribute('onclick', 'return false');
          a.style.position = 'relative';
          a.style.zIndex = '2147483647';
          a.style.display = 'inline-block';
          a.style.padding = '10px 16px';
          a.style.background = '#2f6bff';
          a.style.color = '#fff';
          a.style.borderRadius = '8px';
          a.style.textDecoration = 'none';
          a.addEventListener('click', function (event) {
            event.preventDefault();
            event.stopImmediatePropagation();
            openSSO();
          }, true);
        }
      }

      function addSSOEntryButton() {
        var isEntryPage = location.pathname.indexOf('/eams/index.action') >= 0 ||
          (document.getElementById('loginForm') && document.querySelector('a[href*="login.action"]'));
        if (!isEntryPage || document.getElementById('suep-sso-entry')) return;
        var button = document.createElement('div');
        button.id = 'suep-sso-entry';
        button.textContent = '统一身份认证登录';
        button.style.cssText = 'position:fixed;left:16px;right:16px;bottom:calc(16px + env(safe-area-inset-bottom));z-index:2147483647;background:#2f6bff;color:#fff;text-align:center;font:600 16px -apple-system,BlinkMacSystemFont,"PingFang SC",sans-serif;padding:14px;border-radius:12px;box-shadow:0 8px 24px rgba(28,43,69,.28);';
        button.addEventListener('click', function (event) {
          event.preventDefault();
          event.stopImmediatePropagation();
          openSSO();
        }, true);
        document.body.appendChild(button);
      }

      // 兜底：点击旧入口时，不依赖 bg.Go，也不依赖 inline onclick。
      try {
        if (!window.__suepEAMSClick) {
          window.__suepEAMSClick = true;
          document.addEventListener('click', function (event) {
            var node = event.target;
            while (node && node !== document) {
              if (node.tagName === 'A') {
                var attr = String(node.getAttribute('href') || '');
                var text = String(node.textContent || '').replace(/\s/g, '');
                if (/\/eams\/login\.action/i.test(attr) || text.indexOf('统一身份认证') >= 0) {
                  event.preventDefault();
                  event.stopImmediatePropagation();
                  openSSO();
                  return;
                }
              }
              node = node.parentNode;
            }
          }, true);
        }
      } catch (e) {}

      try {
        var rawOpen = window.open;
        window.open = function (url) {
          if (url) {
            window.location.href = url;
            return window;
          }
          return rawOpen.apply(window, arguments);
        };
      } catch (e) {}
      fixDom();
      setTimeout(fixDom, 500);
      setTimeout(fixDom, 1600);
    })();
    """#

    func makeUIView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = .default()
        configuration.defaultWebpagePreferences.allowsContentJavaScript = true
        configuration.defaultWebpagePreferences.preferredContentMode = forceLayout ?? (pageMode == .desktop ? .desktop : preferredContentMode)
        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.allowsBackForwardNavigationGestures = true
        webView.customUserAgent = userAgentOverride ?? pageMode.userAgent
        session.attach(webView)
        if fixEAMS {
            if loadSSOOnAttach {
                webView.configuration.userContentController.addUserScript(WKUserScript(
                    source: Self.ssoRevealJS,
                    injectionTime: .atDocumentStart,
                    forMainFrameOnly: false
                ))
            }
            webView.configuration.userContentController.addUserScript(WKUserScript(
                source: Self.eamsFixJS,
                injectionTime: .atDocumentEnd,
                forMainFrameOnly: false
            ))
        }
        if loadSSOOnAttach {
            webView.loadHTMLString("<html><body></body></html>", baseURL: nil)
            SSOLoginLoader.load(into: session)
        } else {
            webView.load(URLRequest(url: url))
        }
        return webView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {
        let desiredUA = userAgentOverride ?? pageMode.userAgent
        if uiView.customUserAgent != desiredUA {
            uiView.customUserAgent = desiredUA
            uiView.reload()
        }
    }
}

struct WebZoomControl: View {
    let theme: AppTheme
    @ObservedObject var session: WebSession

    var body: some View {
        HStack(spacing: 0) {
            zoomButton(symbol: "minus", label: "缩小网页") { session.zoomOut() }
            Divider()
                .frame(height: 15)
                .overlay(theme.cardStroke)
            Button {
                session.resetZoom()
            } label: {
                Text("\(Int((session.pageZoom * 100).rounded()))%")
                    .font(.system(size: 10, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(theme.ink)
                    .frame(width: 44, height: 30)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("重置网页缩放")
            Divider()
                .frame(height: 15)
                .overlay(theme.cardStroke)
            zoomButton(symbol: "plus", label: "放大网页") { session.zoomIn() }
        }
        .padding(.horizontal, 3)
        .padding(.vertical, 2)
        .background(.ultraThinMaterial, in: Capsule())
        .overlay(Capsule().stroke(theme.cardStroke, lineWidth: 0.8))
        .shadow(color: Color.black.opacity(0.12), radius: 8, x: 0, y: 3)
    }

    private func zoomButton(symbol: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(theme.ink)
                .frame(width: 30, height: 30)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }
}

struct BrowserView: View {
    let title: String
    let url: URL
    let theme: AppTheme
    var onSave: ((String, URL) -> Void)? = nil
    @StateObject private var session = WebSession()
    @State private var justSaved = false
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(theme.ink)
                        .frame(width: 32, height: 32)
                        .background(Circle().fill(theme.cardFill))
                }
                VStack(alignment: .leading, spacing: 1) {
                    Text(title)
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundStyle(theme.ink)
                        .lineLimit(1)
                    Text(session.pageTitle.isEmpty ? url.host ?? "" : session.pageTitle)
                        .font(.system(size: 10.5))
                        .foregroundStyle(theme.secondaryInk)
                        .lineLimit(1)
                }
                Spacer()
                if let onSave, let pageURL = session.currentURL, pageURL.scheme?.hasPrefix("http") == true {
                    Button {
                        onSave(session.pageTitle.isEmpty ? title : session.pageTitle, pageURL)
                        justSaved = true
                        Task {
                            try? await Task.sleep(nanoseconds: 1_600_000_000)
                            await MainActor.run { justSaved = false }
                        }
                    } label: {
                        Image(systemName: justSaved ? "checkmark" : "bookmark")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(justSaved ? Color(hex: "22A67A") : theme.accent)
                    }
                }
                Button {
                    UIApplication.shared.open(session.currentURL ?? url)
                } label: {
                    Image(systemName: "safari")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(theme.accent)
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 10)
            .background(theme.start)

            if session.isLoading {
                ProgressView(value: session.progress)
                    .tint(theme.accent)
                    .scaleEffect(x: 1, y: 0.6, anchor: .center)
            }

            ZStack {
                WebViewRepresentable(url: url, session: session, preferredContentMode: .mobile)
                VStack {
                    Spacer()
                    HStack {
                        Spacer()
                        WebZoomControl(theme: theme, session: session)
                            .padding(10)
                    }
                }
                if let error = session.errorMessage {
                    VStack(spacing: 12) {
                        Image(systemName: "wifi.exclamationmark")
                            .font(.system(size: 32))
                            .foregroundStyle(theme.secondaryInk)
                        Text(error)
                            .font(.system(size: 12))
                            .foregroundStyle(theme.secondaryInk)
                            .multilineTextAlignment(.center)
                        Button("重新加载") { session.reload() }
                            .buttonStyle(SoftButtonStyle(theme: theme))
                    }
                    .padding(24)
                    .background(.ultraThinMaterial)
                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .padding(32)
                }
            }

            HStack(spacing: 34) {
                Button { session.goBack() } label: {
                    Image(systemName: "chevron.left").font(.system(size: 17, weight: .semibold))
                }
                .disabled(!session.canGoBack)
                Button { session.goForward() } label: {
                    Image(systemName: "chevron.right").font(.system(size: 17, weight: .semibold))
                }
                .disabled(!session.canGoForward)
                Button { session.reload() } label: {
                    Image(systemName: "arrow.clockwise").font(.system(size: 17, weight: .semibold))
                }
                Spacer()
                Button {
                    UIApplication.shared.open(session.currentURL ?? url)
                } label: {
                    Image(systemName: "safari").font(.system(size: 17, weight: .semibold))
                }
            }
            .foregroundStyle(theme.ink)
            .padding(.horizontal, 30)
            .padding(.vertical, 10)
            .background(theme.start)
        }
        .background(theme.start)
        .preferredColorScheme(theme.isDark ? .dark : .light)
    }
}
