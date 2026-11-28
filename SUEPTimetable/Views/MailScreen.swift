import SwiftUI
import WebKit

struct MailScreen: View {
    @EnvironmentObject private var store: AppStore

    @State private var emailDraft = ""
    @State private var showMailBrowser = false
    @State private var showClearAlert = false
    @State private var showSavedAlert = false
    @State private var showClearedAlert = false
    @State private var browser: BrowserTarget?

    private let mailURL = URL(string: "https://webmail.shiep.edu.cn")!

    var body: some View {
        NavigationStack {
            ZStack {
                ThemeBackground(theme: store.theme, customImage: store.customBackgroundForTheme)
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 16) {
                        header
                        hero
                        accountCard
                        loginCard
                        serviceCard
                        footnote
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 10)
                    .padding(.bottom, 24)
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar(.hidden, for: .navigationBar)
            .onAppear {
                if emailDraft.isEmpty {
                    emailDraft = store.settings.mailAddress
                }
            }
            .fullScreenCover(isPresented: $showMailBrowser) {
                BrowserView(title: "校园邮箱", url: mailURL, theme: store.theme)
            }
            .sheet(item: $browser) { target in
                BrowserView(title: target.title, url: target.url, theme: store.theme)
            }
            .alert("已保存邮箱地址", isPresented: $showSavedAlert) {
                Button("好", role: .cancel) {}
            } message: {
                Text("下次进入邮箱时会自动带上这个账号。")
            }
            .alert("登录状态已清除", isPresented: $showClearedAlert) {
                Button("好", role: .cancel) {}
            } message: {
                Text("下次打开邮箱需要重新登录。不会影响你的邮箱密码。")
            }
            .alert("清除网页登录状态？", isPresented: $showClearAlert) {
                Button("清除", role: .destructive) { clearWebData() }
                Button("取消", role: .cancel) {}
            } message: {
                Text("会清除 App 内所有网页的 Cookie 和缓存，包括教务系统与课程平台的登录状态。")
            }
        }
        .preferredColorScheme(store.theme.isDark ? .dark : .light)
    }

    private var header: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text("校园邮箱")
                    .font(.system(size: 26, weight: .heavy, design: .rounded))
                    .foregroundStyle(store.theme.ink)
                Text("上海电力大学学生邮箱 · 网易企业邮")
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundStyle(store.theme.secondaryInk)
            }
            Spacer()
            Image(systemName: "envelope.badge.fill")
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(store.theme.accent)
                .frame(width: 38, height: 38)
                .background(Circle().fill(store.theme.accent.opacity(0.12)))
        }
    }

    private var hero: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 5) {
                    Text(store.settings.mailAddress.isEmpty ? "学号@mail.shiep.edu.cn" : store.settings.mailAddress)
                        .font(.system(size: 17, weight: .heavy, design: .rounded))
                        .foregroundStyle(store.theme.ink)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                    Text("在 App 内直接登录网页邮箱，收发课程通知、作业与教务邮件。")
                        .font(.system(size: 10.5))
                        .foregroundStyle(store.theme.secondaryInk)
                        .lineSpacing(3)
                }
                Spacer()
                Image(systemName: "paperplane.fill")
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 48, height: 48)
                    .background(
                        RoundedRectangle(cornerRadius: 15, style: .continuous)
                            .fill(store.theme.accent)
                    )
                    .rotationEffect(.degrees(-8))
            }

            HStack(spacing: 9) {
                Button {
                    showMailBrowser = true
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "envelope.open.fill")
                            .font(.system(size: 11, weight: .semibold))
                        Text("进入邮箱")
                            .font(.system(size: 12.5, weight: .bold))
                    }
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 11)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(store.theme.accent)
                    )
                }
                .buttonStyle(.plain)

                Button {
                    UIApplication.shared.open(mailURL)
                } label: {
                    Image(systemName: "safari")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(store.theme.accent)
                        .frame(width: 44, height: 41)
                        .background(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(store.theme.accent.opacity(0.12))
                        )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 23, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [store.theme.accent.opacity(store.theme.isDark ? 0.24 : 0.13), store.theme.cardFill],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 23, style: .continuous)
                        .stroke(store.theme.accent.opacity(0.18), lineWidth: 1)
                )
        )
    }

    private var accountCard: some View {
        GlassCard(theme: store.theme) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 7) {
                    Image(systemName: "person.crop.circle")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(store.theme.accent)
                    Text("我的邮箱账号")
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundStyle(store.theme.ink)
                    Spacer()
                }

                ThemedField(
                    title: "邮箱地址",
                    placeholder: "例：2026xxxxxx@mail.shiep.edu.cn",
                    text: $emailDraft,
                    theme: store.theme,
                    keyboard: .emailAddress
                )

                Text("App 不会保存邮箱密码，仅记录账号方便下次登录。")
                    .font(.system(size: 9.5))
                    .foregroundStyle(store.theme.secondaryInk)

                Button {
                    store.updateSettings { settings in
                        settings.mailAddress = emailDraft.trimmingCharacters(in: .whitespacesAndNewlines)
                    }
                    showSavedAlert = true
                } label: {
                    Text("保存账号")
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(store.theme.accent)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 9)
                        .background(
                            RoundedRectangle(cornerRadius: 11, style: .continuous)
                                .fill(store.theme.accent.opacity(0.10))
                        )
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var loginCard: some View {
        GlassCard(theme: store.theme) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 7) {
                    Image(systemName: "lock.shield.fill")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(Color(hex: "22A67A"))
                    Text("登录与隐私")
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundStyle(store.theme.ink)
                    Spacer()
                }
                infoLine(symbol: "checkmark.circle", text: "使用网页版邮箱登录，支持统一身份认证与邮箱账号密码。")
                infoLine(symbol: "checkmark.circle", text: "密码只在网页中提交，App 不读取、不存储。")
                infoLine(symbol: "checkmark.circle", text: "登录 Cookie 保存在系统网页数据中，可随时清除。")

                Button {
                    showClearAlert = true
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "trash")
                            .font(.system(size: 10, weight: .semibold))
                        Text("清除网页登录状态")
                            .font(.system(size: 11, weight: .semibold))
                    }
                    .foregroundStyle(Color(hex: "E05252"))
                    .padding(.horizontal, 11)
                    .padding(.vertical, 7)
                    .background(
                        Capsule().fill(Color(hex: "E05252").opacity(0.10))
                    )
                }
                .buttonStyle(.plain)
                .padding(.top, 2)
            }
        }
    }

    private var serviceCard: some View {
        GlassCard(theme: store.theme) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 7) {
                    Image(systemName: "server.rack")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(store.theme.accent)
                    Text("邮箱服务信息")
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundStyle(store.theme.ink)
                    Spacer()
                }
                serviceRow("网页版", "webmail.shiep.edu.cn")
                serviceRow("学生邮箱", "学号@mail.shiep.edu.cn")
                serviceRow("IMAP", "imap.shiep.edu.cn")
                serviceRow("SMTP", "smtp.shiep.edu.cn")
                serviceRow("邮箱注册", "mailreg.shiep.edu.cn")

                Button {
                    browser = BrowserTarget(title: "邮箱注册指引", url: URL(string: "http://mailreg.shiep.edu.cn/reg/")!)
                } label: {
                    HStack(spacing: 5) {
                        Text("查看邮箱注册指引")
                            .font(.system(size: 11, weight: .semibold))
                        Image(systemName: "arrow.up.right")
                            .font(.system(size: 9, weight: .bold))
                    }
                    .foregroundStyle(store.theme.accent)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func infoLine(symbol: String, text: String) -> some View {
        HStack(alignment: .top, spacing: 7) {
            Image(systemName: symbol)
                .font(.system(size: 9, weight: .semibold))
                .foregroundStyle(Color(hex: "22A67A"))
                .padding(.top, 1)
            Text(text)
                .font(.system(size: 10))
                .foregroundStyle(store.theme.secondaryInk)
                .lineSpacing(2)
        }
    }

    private func serviceRow(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title)
                .font(.system(size: 10.5))
                .foregroundStyle(store.theme.secondaryInk)
            Spacer()
            Text(value)
                .font(.system(size: 10.5, weight: .medium, design: .monospaced))
                .foregroundStyle(store.theme.ink)
        }
    }

    private var footnote: some View {
        Text("校园邮箱由上海电力大学信息化中心提供。本 App 为第三方课表工具，与学校官方无隶属关系。")
            .font(.system(size: 9))
            .foregroundStyle(store.theme.secondaryInk)
            .lineSpacing(2)
            .padding(.horizontal, 3)
    }

    private func clearWebData() {
        let types = WKWebsiteDataStore.allWebsiteDataTypes()
        WKWebsiteDataStore.default().removeData(ofTypes: types, modifiedSince: .distantPast) {
            Task { @MainActor in
                showClearedAlert = true
            }
        }
    }
}
