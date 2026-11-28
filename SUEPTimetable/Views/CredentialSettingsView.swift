import SwiftUI

struct CredentialSettingsView: View {
    @EnvironmentObject private var store: AppStore
    @EnvironmentObject private var credentials: CredentialStore
    @Environment(\.dismiss) private var dismiss

    @State private var editingTarget: CredentialTarget?
    @State private var showDeleteAll = false
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            ZStack {
                ThemeBackground(theme: store.theme, customImage: nil)
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 14) {
                        introCard
                        ForEach(CredentialTarget.allCases) { target in
                            accountRow(target)
                        }
                        securityCard
                        if credentials.savedCount > 0 {
                            deleteAllButton
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 12)
                    .padding(.bottom, 28)
                }
            }
            .navigationTitle("平台账号与自动登录")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") { dismiss() }
                }
            }
            .sheet(item: $editingTarget) { target in
                CredentialEditorView(target: target)
                    .environmentObject(store)
                    .environmentObject(credentials)
            }
            .alert("操作失败", isPresented: Binding(
                get: { errorMessage != nil },
                set: { if !$0 { errorMessage = nil } }
            )) {
                Button("好", role: .cancel) { errorMessage = nil }
            } message: {
                Text(errorMessage ?? "")
            }
            .alert("删除全部平台密码？", isPresented: $showDeleteAll) {
                Button("全部删除", role: .destructive) {
                    do { try credentials.deleteAll() } catch { errorMessage = error.localizedDescription }
                }
                Button("取消", role: .cancel) {}
            } message: {
                Text("已保存的账号和密码会从本机 Keychain 中删除，自动登录随即失效。")
            }
        }
        .preferredColorScheme(store.theme.isDark ? .dark : .light)
    }

    private var introCard: some View {
        GlassCard(theme: store.theme) {
            VStack(alignment: .leading, spacing: 9) {
                HStack(spacing: 9) {
                    IconBadge(symbol: "lock.shield.fill", tint: store.theme.accent, size: 34)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("登录一次，之后自动填写")
                            .font(.system(size: 14, weight: .bold, design: .rounded))
                            .foregroundStyle(store.theme.ink)
                        Text("已保存 \(credentials.savedCount) / \(CredentialTarget.allCases.count) 个平台")
                            .font(.system(size: 10))
                            .foregroundStyle(store.theme.secondaryInk)
                    }
                }
                Text("账号密码保存在 iOS Keychain，只在这台设备可用，不会上传到服务器，也不会随数据备份导出。")
                    .font(.system(size: 10))
                    .foregroundStyle(store.theme.secondaryInk)
                    .lineSpacing(3)
            }
        }
    }

    private func accountRow(_ target: CredentialTarget) -> some View {
        let summary = credentials.summary(for: target)
        return Button {
            editingTarget = target
        } label: {
            GlassCard(theme: store.theme, padding: 12) {
                HStack(spacing: 11) {
                    IconBadge(symbol: target.icon, tint: Color(hex: target.tintHex), size: 36)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(target.title)
                            .font(.system(size: 12.5, weight: .bold, design: .rounded))
                            .foregroundStyle(store.theme.ink)
                        Text(summary?.username ?? target.subtitle)
                            .font(.system(size: 9.5))
                            .foregroundStyle(store.theme.secondaryInk)
                            .lineLimit(1)
                    }
                    Spacer(minLength: 0)
                    if let summary {
                        Text(summary.autoLogin ? "自动登录" : "已保存")
                            .font(.system(size: 8.5, weight: .bold))
                            .foregroundStyle(summary.autoLogin ? Color(hex: "22A67A") : store.theme.secondaryInk)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 4)
                            .background(
                                Capsule().fill(
                                    (summary.autoLogin ? Color(hex: "22A67A") : store.theme.secondaryInk).opacity(0.12)
                                )
                            )
                    } else {
                        Text("未保存")
                            .font(.system(size: 8.5, weight: .medium))
                            .foregroundStyle(store.theme.secondaryInk)
                    }
                    Image(systemName: "chevron.right")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(store.theme.secondaryInk.opacity(0.7))
                }
            }
        }
        .buttonStyle(.plain)
    }

    private var securityCard: some View {
        GlassCard(theme: store.theme) {
            VStack(alignment: .leading, spacing: 8) {
                Text("关于自动登录")
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundStyle(store.theme.ink)
                bullet("自动登录只会填写登录表单；遇到验证码、滑块、短信或学校二次验证时会停下，需要你手动完成。")
                bullet("如果平台改版或更换登录域名，自动登录可能失效，此时可手动登录，已保存的账号不会丢。")
                bullet("删除 App 不会自动删除 Keychain 中的密码；可在这里删除，或在「清空所有数据」时一并清除。")
            }
        }
    }

    private func bullet(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 7) {
            Circle()
                .fill(store.theme.accent.opacity(0.65))
                .frame(width: 4, height: 4)
                .padding(.top, 5)
            Text(text)
                .font(.system(size: 9.5))
                .foregroundStyle(store.theme.secondaryInk)
                .lineSpacing(2)
        }
    }

    private var deleteAllButton: some View {
        Button {
            showDeleteAll = true
        } label: {
            Text("删除全部平台密码")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(Color(hex: "E05252"))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(Color(hex: "E05252").opacity(0.09))
                )
        }
        .buttonStyle(.plain)
    }
}

struct CredentialEditorView: View {
    let target: CredentialTarget

    @EnvironmentObject private var store: AppStore
    @EnvironmentObject private var credentials: CredentialStore
    @Environment(\.dismiss) private var dismiss

    @State private var username = ""
    @State private var password = ""
    @State private var autoLogin = true
    @State private var errorMessage: String?
    @State private var showDelete = false

    private var existing: CredentialSummary? {
        credentials.summary(for: target)
    }

    var body: some View {
        NavigationStack {
            ZStack {
                ThemeBackground(theme: store.theme, customImage: nil)
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 14) {
                        header
                        GlassCard(theme: store.theme) {
                            VStack(alignment: .leading, spacing: 13) {
                                ThemedField(
                                    title: "账号",
                                    placeholder: "学号 / 手机号 / 邮箱",
                                    text: $username,
                                    theme: store.theme
                                )

                                ThemedSecureField(
                                    title: "密码",
                                    placeholder: existing == nil ? "输入平台密码" : "已保存，留空保持不变",
                                    text: $password,
                                    theme: store.theme
                                )

                                if existing != nil {
                                    Text("密码不会回显。留空保存会沿用已保存的密码。")
                                        .font(.system(size: 9))
                                        .foregroundStyle(store.theme.secondaryInk)
                                }

                                Toggle(isOn: $autoLogin) {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("打开登录页时自动填写并登录")
                                            .font(.system(size: 11.5, weight: .semibold))
                                            .foregroundStyle(store.theme.ink)
                                        Text("验证码、滑块或二次验证仍需手动完成")
                                            .font(.system(size: 8.5))
                                            .foregroundStyle(store.theme.secondaryInk)
                                    }
                                }
                                .tint(store.theme.accent)

                                Button {
                                    save()
                                } label: {
                                    Text(existing == nil ? "保存并启用自动登录" : "保存修改")
                                        .font(.system(size: 13, weight: .bold))
                                        .foregroundStyle(.white)
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 13)
                                        .background(
                                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                                .fill(store.theme.accent)
                                        )
                                }
                                .buttonStyle(.plain)
                                .disabled(username.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                                .opacity(username.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? 0.55 : 1)

                                if existing != nil {
                                    Button {
                                        showDelete = true
                                    } label: {
                                        Text("删除这个平台的账号")
                                            .font(.system(size: 10.5, weight: .semibold))
                                            .foregroundStyle(Color(hex: "E05252"))
                                            .frame(maxWidth: .infinity)
                                            .padding(.vertical, 8)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }

                        Text("密码通过 iOS Keychain 保存（本机、解锁后可用），不会写入课表 JSON，也不会出现在导出的备份里。")
                            .font(.system(size: 9))
                            .foregroundStyle(store.theme.secondaryInk)
                            .lineSpacing(3)
                            .padding(.horizontal, 4)
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 12)
                    .padding(.bottom, 28)
                }
            }
            .navigationTitle(existing == nil ? "添加平台账号" : "编辑平台账号")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("取消") { dismiss() }
                }
            }
            .onAppear {
                if let existing {
                    username = existing.username
                    autoLogin = existing.autoLogin
                }
            }
            .alert("操作失败", isPresented: Binding(
                get: { errorMessage != nil },
                set: { if !$0 { errorMessage = nil } }
            )) {
                Button("好", role: .cancel) { errorMessage = nil }
            } message: {
                Text(errorMessage ?? "")
            }
            .alert("删除 \(target.shortTitle) 的账号？", isPresented: $showDelete) {
                Button("删除", role: .destructive) {
                    do {
                        try credentials.delete(target)
                        dismiss()
                    } catch {
                        errorMessage = error.localizedDescription
                    }
                }
                Button("取消", role: .cancel) {}
            } message: {
                Text("删除后，下次打开登录页不会再自动填写。")
            }
        }
        .preferredColorScheme(store.theme.isDark ? .dark : .light)
    }

    private var header: some View {
        HStack(spacing: 11) {
            IconBadge(symbol: target.icon, tint: Color(hex: target.tintHex), size: 44)
            VStack(alignment: .leading, spacing: 3) {
                Text(target.title)
                    .font(.system(size: 17, weight: .heavy, design: .rounded))
                    .foregroundStyle(store.theme.ink)
                Text(target.subtitle)
                    .font(.system(size: 9.5, design: .monospaced))
                    .foregroundStyle(store.theme.secondaryInk)
            }
            Spacer()
        }
    }

    private func save() {
        do {
            try credentials.save(
                target: target,
                username: username,
                newPassword: password.isEmpty ? nil : password,
                autoLogin: autoLogin
            )
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
