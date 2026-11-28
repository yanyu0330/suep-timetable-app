import Foundation

struct NetworkCheck: Identifiable, Sendable {
    let id: String
    let title: String
    let urlString: String
    let note: String
}

struct NetworkCheckOutcome: Identifiable, Sendable {
    enum Status: String, Sendable {
        case ok
        case failed
        case pending
    }

    let id: String
    let title: String
    let urlString: String
    let status: Status
    let detail: String
    let finalURL: String?
    let duration: TimeInterval

    var isOK: Bool { status == .ok }
}

enum NetworkDiagnostics {
    static let endpoints: [NetworkCheck] = [
        NetworkCheck(
            id: "jw",
            title: "教务系统",
            urlString: "https://jw.shiep.edu.cn/eams/index.action",
            note: "课表导入入口，会跳转到统一身份认证"
        ),
        NetworkCheck(
            id: "vpn",
            title: "学校 VPN 门户",
            urlString: "https://vpn.shiep.edu.cn",
            note: "校外访问教务系统前，先连学校 VPN"
        ),
        NetworkCheck(
            id: "ids",
            title: "统一身份认证",
            urlString: "https://ids.shiep.edu.cn/authserver/login",
            note: "学校账号登录页"
        ),
        NetworkCheck(
            id: "baidu",
            title: "公网基准",
            urlString: "https://www.baidu.com",
            note: "用来判断是只有校内地址不通，还是整个网络都不通"
        )
    ]

    static func check(_ endpoint: NetworkCheck) async -> NetworkCheckOutcome {
        let start = Date()
        guard let url = URL(string: endpoint.urlString) else {
            return NetworkCheckOutcome(id: endpoint.id, title: endpoint.title, urlString: endpoint.urlString,
                                       status: .failed, detail: "地址格式不正确", finalURL: nil,
                                       duration: Date().timeIntervalSince(start))
        }

        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForRequest = 10
        configuration.timeoutIntervalForResource = 12
        configuration.waitsForConnectivity = false
        configuration.requestCachePolicy = .reloadIgnoringLocalCacheData
        configuration.httpAdditionalHeaders = ["User-Agent": "SUEPTimetable/1.0 (iPhone; iOS)"]
        let session = URLSession(configuration: configuration)
        defer { session.invalidateAndCancel() }

        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("no-cache", forHTTPHeaderField: "Cache-Control")

        do {
            let (data, response) = try await session.data(for: request)
            let http = response as? HTTPURLResponse
            let statusCode = http?.statusCode ?? -1
            let finalURL = response.url?.absoluteString
            let duration = Date().timeIntervalSince(start)
            let ok = (200...399).contains(statusCode)
            let head = ok ? "HTTP \(statusCode) · \(Self.bytes(data.count))" : "HTTP \(statusCode) · \(Self.bytes(data.count))"
            var detail = head
            if let finalURL, finalURL != endpoint.urlString {
                detail += "\n跳转到：\(finalURL)"
            }
            if let mime = response.mimeType, !mime.isEmpty {
                detail += "\n类型：\(mime)"
            }
            detail += "\n耗时：\(String(format: "%.2f", duration)) 秒"
            return NetworkCheckOutcome(id: endpoint.id, title: endpoint.title, urlString: endpoint.urlString,
                                       status: ok ? .ok : .failed, detail: detail,
                                       finalURL: finalURL, duration: duration)
        } catch {
            let nsError = error as NSError
            let duration = Date().timeIntervalSince(start)
            return NetworkCheckOutcome(id: endpoint.id, title: endpoint.title, urlString: endpoint.urlString,
                                       status: .failed, detail: Self.describe(nsError),
                                       finalURL: nil, duration: duration)
        }
    }

    static func describe(_ error: NSError) -> String {
        let code = error.code
        let reason: String
        if error.domain == NSURLErrorDomain {
            switch code {
            case NSURLErrorTimedOut:
                reason = "连接超时（-1001）。校园网/VPN 没有连上，或学校服务当前不可达。"
            case NSURLErrorCannotFindHost:
                reason = "找不到服务器（-1003）。DNS 解析失败，检查校园网/VPN 的 DNS 设置。"
            case NSURLErrorCannotConnectToHost:
                reason = "无法建立连接（-1004）。端口被拦截，或 VPN 未覆盖这个域名。"
            case NSURLErrorNetworkConnectionLost:
                reason = "连接中断（-1005）。网络切换或 VPN 掉线。"
            case NSURLErrorDNSLookupFailed:
                reason = "DNS 查询失败（-1006）。"
            case NSURLErrorNotConnectedToInternet:
                reason = "手机当前没有联网（-1009）。"
            case NSURLErrorSecureConnectionFailed:
                reason = "TLS/证书握手失败（-1200）。校园网关或 VPN 可能替换了证书。"
            case NSURLErrorServerCertificateUntrusted:
                reason = "服务器证书不受信任（-1202）。"
            case NSURLErrorAppTransportSecurityRequiresSecureConnection:
                reason = "iOS 的 ATS 拦截了这次连接（-1022）。需要 HTTPS，或在 App 内为校内网页放行 HTTP。"
            case NSURLErrorCancelled:
                reason = "请求被取消（-999）。"
            default:
                reason = "网络错误 \(code)。"
            }
        } else {
            reason = "\(error.domain) (\(code))"
        }
        return reason + "\n错误域：\(error.domain) · 错误码：\(code)"
    }

    static func bytes(_ count: Int) -> String {
        if count < 1024 { return "\(count) B" }
        if count < 1024 * 1024 { return String(format: "%.1f KB", Double(count) / 1024) }
        return String(format: "%.1f MB", Double(count) / 1024 / 1024)
    }
}
