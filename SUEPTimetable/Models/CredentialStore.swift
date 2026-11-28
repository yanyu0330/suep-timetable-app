import Foundation
import Security
import SwiftUI

// MARK: - Targets

enum CredentialTarget: String, CaseIterable, Codable, Hashable, Identifiable, Sendable {
    case shiep
    case zhihuishu
    case chaoxing
    case mooc

    var id: String { rawValue }

    var title: String {
        switch self {
        case .shiep: return "学校统一身份认证"
        case .zhihuishu: return "智慧树"
        case .chaoxing: return "学习通"
        case .mooc: return "中国大学 MOOC"
        }
    }

    var shortTitle: String {
        switch self {
        case .shiep: return "统一认证"
        case .zhihuishu: return "智慧树"
        case .chaoxing: return "学习通"
        case .mooc: return "中国大学 MOOC"
        }
    }

    var subtitle: String {
        switch self {
        case .shiep: return "jw / ids.shiep.edu.cn"
        case .zhihuishu: return "zhihuishu.com"
        case .chaoxing: return "chaoxing.com"
        case .mooc: return "icourse163.org"
        }
    }

    var icon: String {
        switch self {
        case .shiep: return "person.badge.key.fill"
        case .zhihuishu: return "leaf.fill"
        case .chaoxing: return "book.closed.fill"
        case .mooc: return "play.rectangle.fill"
        }
    }

    var tintHex: String {
        switch self {
        case .shiep: return "2F6BFF"
        case .zhihuishu: return "19B57A"
        case .chaoxing: return "2F6BFF"
        case .mooc: return "E85D4A"
        }
    }

    var homeURLString: String {
        switch self {
        case .shiep: return "https://ids.shiep.edu.cn/authserver/login"
        case .zhihuishu: return "https://www.zhihuishu.com"
        case .chaoxing: return "https://i.chaoxing.com"
        case .mooc: return "https://www.icourse163.org"
        }
    }

    var hostSuffixes: [String] {
        switch self {
        case .shiep: return ["jw.shiep.edu.cn", "ids.shiep.edu.cn"]
        case .zhihuishu: return ["zhihuishu.com"]
        case .chaoxing: return ["chaoxing.com"]
        case .mooc: return ["icourse163.org"]
        }
    }

    static func matching(url: URL?) -> CredentialTarget? {
        guard let host = url?.host?.lowercased() else { return nil }
        return allCases.first { target in
            target.hostSuffixes.contains { host == $0 || host.hasSuffix(".\($0)") }
        }
    }
}

// MARK: - Stored model

struct StoredCredential: Codable, Sendable {
    var username: String
    var password: String
    var autoLogin: Bool
    var updatedAt: Date
}

struct CredentialSummary: Identifiable, Sendable {
    let target: CredentialTarget
    let username: String
    let autoLogin: Bool
    let updatedAt: Date

    var id: String { target.rawValue }
}

enum CredentialError: LocalizedError {
    case keychain(OSStatus)
    case emptyUsername
    case missingPassword

    var errorDescription: String? {
        switch self {
        case .keychain(let status):
            let text = SecCopyErrorMessageString(status, nil) as String?
            return text ?? "钥匙串操作失败（\(status)）"
        case .emptyUsername:
            return "请填写账号"
        case .missingPassword:
            return "请填写密码，或先删除已保存的账号"
        }
    }
}

// MARK: - Keychain store

enum CredentialKeychain {
    static let service = "com.shiep.timetable.credentials"

    private static func baseQuery(for target: CredentialTarget) -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: target.rawValue,
            kSecAttrSynchronizable as String: kCFBooleanFalse as Any
        ]
    }

    static func load(_ target: CredentialTarget) -> StoredCredential? {
        var query = baseQuery(for: target)
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne

        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)
        guard status == errSecSuccess, let data = item as? Data else { return nil }
        return try? JSONDecoder().decode(StoredCredential.self, from: data)
    }

    static func save(_ credential: StoredCredential, for target: CredentialTarget) throws {
        let data = try JSONEncoder().encode(credential)
        let query = baseQuery(for: target)
        let attributes: [String: Any] = [
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        ]

        let updateStatus = SecItemUpdate(query as CFDictionary, attributes as CFDictionary)
        if updateStatus == errSecSuccess { return }
        guard updateStatus == errSecItemNotFound else {
            throw CredentialError.keychain(updateStatus)
        }

        var addQuery = query
        addQuery[kSecValueData as String] = data
        addQuery[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        let addStatus = SecItemAdd(addQuery as CFDictionary, nil)
        if addStatus == errSecDuplicateItem {
            let retry = SecItemUpdate(query as CFDictionary, attributes as CFDictionary)
            guard retry == errSecSuccess else { throw CredentialError.keychain(retry) }
        } else if addStatus != errSecSuccess {
            throw CredentialError.keychain(addStatus)
        }
    }

    static func delete(_ target: CredentialTarget) throws {
        let status = SecItemDelete(baseQuery(for: target) as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw CredentialError.keychain(status)
        }
    }

    static func deleteAll() throws {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrSynchronizable as String: kCFBooleanFalse as Any
        ]
        let status = SecItemDelete(query as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw CredentialError.keychain(status)
        }
    }
}

// MARK: - Observable store

@MainActor
final class CredentialStore: ObservableObject {
    @Published private(set) var summaries: [CredentialTarget: CredentialSummary] = [:]

    init() {
        refresh()
    }

    var savedCount: Int { summaries.count }

    func summary(for target: CredentialTarget) -> CredentialSummary? {
        summaries[target]
    }

    func refresh() {
        var next: [CredentialTarget: CredentialSummary] = [:]
        for target in CredentialTarget.allCases {
            if let credential = CredentialKeychain.load(target) {
                next[target] = CredentialSummary(
                    target: target,
                    username: credential.username,
                    autoLogin: credential.autoLogin,
                    updatedAt: credential.updatedAt
                )
            }
        }
        summaries = next
    }

    func save(target: CredentialTarget, username: String, newPassword: String?, autoLogin: Bool) throws {
        let trimmed = username.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw CredentialError.emptyUsername }

        let old = CredentialKeychain.load(target)
        let password: String
        if let newPassword, !newPassword.isEmpty {
            password = newPassword
        } else if let old {
            password = old.password
        } else {
            throw CredentialError.missingPassword
        }

        let credential = StoredCredential(
            username: trimmed,
            password: password,
            autoLogin: autoLogin,
            updatedAt: Date()
        )
        try CredentialKeychain.save(credential, for: target)
        refresh()
    }

    func setAutoLogin(_ enabled: Bool, for target: CredentialTarget) throws {
        guard var credential = CredentialKeychain.load(target) else { return }
        credential.autoLogin = enabled
        credential.updatedAt = Date()
        try CredentialKeychain.save(credential, for: target)
        refresh()
    }

    func delete(_ target: CredentialTarget) throws {
        try CredentialKeychain.delete(target)
        refresh()
    }

    func deleteAll() throws {
        try CredentialKeychain.deleteAll()
        refresh()
    }
}

// MARK: - Auto login script

enum AutoLoginScript {
    static let source = #"""
    const docs = [document];
    try {
        for (let i = 0; i < window.frames.length; i++) {
            try { docs.push(window.frames[i].document); } catch (e) {}
        }
    } catch (e) {}

    function isVisible(el) {
        if (!el || el.disabled || el.readOnly) { return false; }
        const win = el.ownerDocument && el.ownerDocument.defaultView ? el.ownerDocument.defaultView : window;
        const style = win.getComputedStyle(el);
        if (!style || style.display === "none" || style.visibility === "hidden" || style.opacity === "0") { return false; }
        const rect = el.getBoundingClientRect();
        return rect.width > 1 && rect.height > 1;
    }

    function setValue(el, value) {
        const win = el.ownerDocument && el.ownerDocument.defaultView ? el.ownerDocument.defaultView : window;
        const proto = el.tagName === "TEXTAREA" ? win.HTMLTextAreaElement.prototype : win.HTMLInputElement.prototype;
        const desc = Object.getOwnPropertyDescriptor(proto, "value");
        if (desc && desc.set) { desc.set.call(el, value); } else { el.value = value; }
        el.dispatchEvent(new win.Event("input", { bubbles: true }));
        el.dispatchEvent(new win.Event("change", { bubbles: true }));
        el.dispatchEvent(new win.Event("blur", { bubbles: true }));
    }

    function textOf(el) {
        return (el.innerText || el.value || el.getAttribute("aria-label") || el.getAttribute("title") || "").trim();
    }

    const result = {
        hasPassword: false,
        filled: false,
        submitted: false,
        needsCaptcha: false,
        userMissing: false,
        host: location.host,
        title: document.title || ""
    };

    for (const doc of docs) {
        let passwords = [];
        try {
            passwords = Array.from(doc.querySelectorAll('input[type="password"]')).filter(isVisible);
        } catch (e) {}
        if (!passwords.length) { continue; }

        result.hasPassword = true;
        const pwd = passwords[0];
        const scope = pwd.closest("form") || pwd.parentElement || doc;

        let candidates = [];
        try {
            candidates = Array.from(scope.querySelectorAll("input")).filter(function (el) {
                if (!isVisible(el)) { return false; }
                return ["password", "hidden", "submit", "button", "checkbox", "radio", "file", "image"].indexOf(el.type) === -1;
            });
        } catch (e) {}

        const preferred = candidates.find(function (el) {
            const hint = [el.name, el.id, el.placeholder, el.autocomplete, el.getAttribute("aria-label")].join(" ");
            return /user|name|account|phone|mobile|email|login|学号|账号|手机|邮箱/i.test(hint);
        }) || candidates[0];

        if (preferred) {
            setValue(preferred, username);
        } else {
            result.userMissing = true;
        }
        setValue(pwd, password);
        result.filled = true;

        let captcha = false;
        try {
            captcha = Array.from(scope.querySelectorAll("input")).some(function (el) {
                if (!isVisible(el)) { return false; }
                return /captcha|verify|vcode|checkcode|authcode|验证码/i.test([el.name, el.id, el.placeholder].join(" "));
            });
        } catch (e) {}
        result.needsCaptcha = captcha;

        if (!captcha) {
            let buttons = [];
            try {
                buttons = Array.from(scope.querySelectorAll('button, input[type="submit"], [role="button"], a')).filter(isVisible);
            } catch (e) {}
            let submit = buttons.find(function (el) {
                return /(登录|登 录|立即登录|login|sign in)/i.test(textOf(el));
            });
            if (!submit) {
                try { submit = scope.querySelector('button[type="submit"], input[type="submit"]'); } catch (e) {}
            }
            if (submit && isVisible(submit)) {
                result.submitted = true;
                submit.click();
            } else if (scope.requestSubmit) {
                result.submitted = true;
                scope.requestSubmit();
            }
        }
        break;
    }
    return result;
    """#
}

// MARK: - Provider bridge

extension LearningProvider {
    var credentialTarget: CredentialTarget? {
        switch self {
        case .zhihuishu: return .zhihuishu
        case .chaoxing: return .chaoxing
        case .mooc: return .mooc
        case .other: return nil
        }
    }
}
