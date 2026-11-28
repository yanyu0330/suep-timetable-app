import Foundation
import WebKit

/// 统一认证的登录页把 service 放在 form action 的查询串里：
///   action="/authserver/login?service=http%3A%2F%2Fjw.shiep.edu.cn%2Feams%2Flogin.action"
/// WKWebView 会预连接这个 http://jw... 地址；校外/未连 VPN 时预连接会一直等到超时，
/// 页面在超时前不会完成首次绘制，看起来就是一直白屏。
///
/// 这里先用 URLSession 取回同一份 HTML（URLSession 不会预连接 form action），
/// 把 service 从 action 挪到隐藏字段，再带上同一个 JSESSIONID 用 loadHTMLString 渲染。
/// 登录 POST 仍然提交到 /authserver/login，参数完全一致，只是不再触发预连接。
enum SSOLoginLoader {
    static let service = "http://jw.shiep.edu.cn/eams/login.action"
    static let loginURL = URL(string: "https://ids.shiep.edu.cn/authserver/login?service=http%3A%2F%2Fjw.shiep.edu.cn%2Feams%2Flogin.action")!
    private static let baseURL = URL(string: "https://ids.shiep.edu.cn/")!
    private static let mobileUA = "Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Mobile/15E148 Safari/604.1"

    static func load(into session: WebSession) {
        var request = URLRequest(url: loginURL)
        request.setValue(mobileUA, forHTTPHeaderField: "User-Agent")
        request.cachePolicy = .reloadIgnoringLocalCacheData

        URLSession.shared.dataTask(with: request) { data, response, error in
            guard let data, var html = String(data: data, encoding: .utf8) else {
                DispatchQueue.main.async {
                    session.load(loginURL)
                }
                return
            }
            html = rewrite(html)
            let cookies = cookies(from: response, url: loginURL)

            DispatchQueue.main.async {
                guard let webView = session.webView else {
                    session.load(loginURL)
                    return
                }
                let store = webView.configuration.websiteDataStore.httpCookieStore
                let group = DispatchGroup()
                for cookie in cookies {
                    group.enter()
                    store.setCookie(cookie) { group.leave() }
                }
                group.notify(queue: .main) {
                    webView.loadHTMLString(html, baseURL: baseURL)
                }
            }
        }.resume()
    }

    private static func cookies(from response: URLResponse?, url: URL) -> [HTTPCookie] {
        guard let http = response as? HTTPURLResponse else { return [] }
        var headers: [String: String] = [:]
        for (key, value) in http.allHeaderFields {
            guard let key = key as? String, let value = value as? String else { continue }
            if key.caseInsensitiveCompare("Set-Cookie") == .orderedSame {
                headers[key] = value
            }
        }
        return HTTPCookie.cookies(withResponseHeaderFields: headers, for: url)
    }

    private static func rewrite(_ html: String) -> String {
        var result = html
        // 1. form action 去掉 service 查询串。
        result = result.replacingOccurrences(
            of: "action=\"/authserver/login?service=http%3A%2F%2Fjw.shiep.edu.cn%2Feams%2Flogin.action\"",
            with: "action=\"/authserver/login\""
        )
        // 2. 把 service 放进隐藏字段，登录 POST 参数不变。
        let hidden = "<input type=\"hidden\" name=\"service\" value=\"\(service)\"/>"
        if let range = result.range(of: "action=\"/authserver/login\"") {
            if let close = result[range.upperBound...].firstIndex(of: ">") {
                result.insert(contentsOf: hidden, at: result.index(after: close))
            }
        }
        // 3. 补 base，保证相对路径的 CSS/JS/验证码仍然从 ids 加载。
        if result.range(of: "<base ") == nil, let head = result.range(of: "<head>") {
            result.insert(contentsOf: "<base href=\"https://ids.shiep.edu.cn/\">", at: head.upperBound)
        }
        // 4. 去掉桌面页的 iframe reload（loadHTMLString 下不会触发，但保留也无益）。
        result = result.replacingOccurrences(of: " onload=\"loadFresh();\"", with: "")
        return result
    }
}
