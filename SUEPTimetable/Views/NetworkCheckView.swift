import SwiftUI
import Network
import UIKit

struct NetworkCheckView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    @State private var outcomes: [NetworkCheckOutcome] = []
    @State private var isRunning = false
    @State private var hasRun = false
    @State private var copied = false
    @State private var pathText = "正在读取网络状态…"
    @State private var monitor: NWPathMonitor?

    private var orderedOutcomes: [NetworkCheckOutcome] {
        NetworkDiagnostics.endpoints.compactMap { endpoint in
            outcomes.first { $0.id == endpoint.id }
        }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                ThemeBackground(theme: store.theme, customImage: nil)
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        header
                        pathCard
                        checksCard
                        adviceCard
                    }
                    .padding(16)
                    .padding(.bottom, 40)
                }
            }
            .navigationTitle("网络诊断")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") { dismiss() }
                }
            }
        }
        .preferredColorScheme(store.theme.isDark ? .dark : .light)
        .onAppear { startPathMonitor() }
        .onDisappear {
            monitor?.cancel()
            monitor = nil
        }
        .task {
            guard !hasRun else { return }
            await runChecks()
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack(spacing: 9) {
                IconBadge(symbol: "stethoscope", tint: store.theme.accent, size: 38)
                VStack(alignment: .leading, spacing: 2) {
                    Text("为什么打不开教务系统？")
                        .font(.system(size: 18, weight: .heavy, design: .rounded))
                        .foregroundStyle(store.theme.ink)
                    Text("从这台 iPhone 直接测试校内地址，不登录、不提交账号。")
                        .font(.system(size: 10.5))
                        .foregroundStyle(store.theme.secondaryInk)
                }
            }
            Text("先看「教务系统」这一行：如果失败但「公网基准」成功，问题通常出在校园网、VPN 或学校服务，而不是 App 本身。")
                .font(.system(size: 11))
                .foregroundStyle(store.theme.secondaryInk)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var pathCard: some View {
        GlassCard(theme: store.theme) {
            HStack(spacing: 10) {
                Image(systemName: "wifi")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(store.theme.accent)
                    .frame(width: 28, height: 28)
                    .background(Circle().fill(store.theme.accent.opacity(0.12)))
                VStack(alignment: .leading, spacing: 2) {
                    Text("当前网络")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(store.theme.secondaryInk)
                    Text(pathText)
                        .font(.system(size: 12.5, weight: .bold, design: .rounded))
                        .foregroundStyle(store.theme.ink)
                }
                Spacer()
                if isRunning {
                    ProgressView().tint(store.theme.accent)
                } else {
                    Button("重新检测") {
                        Task { await runChecks() }
                    }
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(store.theme.accent)
                    .disabled(isRunning)
                }
            }
        }
    }

    private var checksCard: some View {
        GlassCard(theme: store.theme) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("连通性检测")
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .foregroundStyle(store.theme.ink)
                    Spacer()
                    if !orderedOutcomes.isEmpty {
                        Text("\(orderedOutcomes.filter { $0.isOK }.count) / \(orderedOutcomes.count) 通过")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(store.theme.secondaryInk)
                    }
                }

                ForEach(NetworkDiagnostics.endpoints) { endpoint in
                    checkRow(endpoint, outcome: outcomes.first { $0.id == endpoint.id })
                    if endpoint.id != NetworkDiagnostics.endpoints.last?.id {
                        Divider().overlay(store.theme.cardStroke)
                    }
                }
            }
        }
    }

    private func checkRow(_ endpoint: NetworkCheck, outcome: NetworkCheckOutcome?) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Circle()
                    .fill(statusColor(outcome))
                    .frame(width: 8, height: 8)
                Text(endpoint.title)
                    .font(.system(size: 12.5, weight: .bold, design: .rounded))
                    .foregroundStyle(store.theme.ink)
                Spacer()
                Text(statusText(outcome))
                    .font(.system(size: 9.5, weight: .bold))
                    .foregroundStyle(statusColor(outcome))
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(statusColor(outcome).opacity(0.12)))
            }

            Text(endpoint.urlString)
                .font(.system(size: 9, design: .monospaced))
                .foregroundStyle(store.theme.secondaryInk.opacity(0.9))
                .lineLimit(1)
                .minimumScaleFactor(0.7)

            Text(outcome?.detail ?? endpoint.note)
                .font(.system(size: 10))
                .foregroundStyle(store.theme.secondaryInk)
                .fixedSize(horizontal: false, vertical: true)
                .textSelection(.enabled)
        }
        .padding(.vertical, 2)
    }

    private var adviceCard: some View {
        GlassCard(theme: store.theme) {
            VStack(alignment: .leading, spacing: 10) {
                Text("按顺序排查")
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundStyle(store.theme.ink)

                adviceRow("1", "先确认手机连着校园网，或学校 VPN 处于「全局代理」。只代理浏览器、不代理 App 的 VPN 会让 WKWebView 仍然直连失败。")
                adviceRow("2", "到「设置 → 隐私与安全性 → 本地网络」，确认「上电课表」已打开。")
                adviceRow("3", "如果「公网基准」成功、只有校内地址失败，多半是校园网准入、VPN 分流或学校系统维护；可以先在 Safari 里打开同一地址验证。")
                adviceRow("4", "如果三个都失败，检查手机是否欠费/飞行模式，或切换 Wi-Fi 与蜂窝网络再测。")
                adviceRow("5", "临时要交课表时，可以回到导入页选择「粘贴文本」，不依赖教务系统网页。")

                HStack(spacing: 10) {
                    Button {
                        UIPasteboard.general.string = summaryText
                        copied = true
                    } label: {
                        Label(copied ? "已复制" : "复制诊断结果", systemImage: copied ? "checkmark" : "doc.on.doc")
                            .font(.system(size: 11.5, weight: .semibold))
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(SoftButtonStyle(theme: store.theme))

                    Button {
                        if let url = URL(string: "https://jw.shiep.edu.cn/eams/index.action") {
                            UIApplication.shared.open(url)
                        }
                    } label: {
                        Label("Safari 打开", systemImage: "safari")
                            .font(.system(size: 11.5, weight: .semibold))
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(PrimaryButtonStyle(accent: store.theme.accent))
                }
                .padding(.top, 4)

                Button {
                    if let url = vpnURL { UIApplication.shared.open(url) }
                } label: {
                    Label("打开学校 VPN 门户", systemImage: "lock.shield.fill")
                        .font(.system(size: 11.5, weight: .semibold))
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(SoftButtonStyle(theme: store.theme))

                if !copied {
                    Text("提示：诊断只访问公开登录页，不会提交你的账号密码。")
                        .font(.system(size: 9.5))
                        .foregroundStyle(store.theme.secondaryInk)
                }
            }
        }
    }

    private func adviceRow(_ number: String, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Text(number)
                .font(.system(size: 9, weight: .heavy, design: .rounded))
                .foregroundStyle(.white)
                .frame(width: 16, height: 16)
                .background(Circle().fill(store.theme.accent))
            Text(text)
                .font(.system(size: 10.5))
                .foregroundStyle(store.theme.secondaryInk)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var vpnURL: URL? {
        URL(string: "https://vpn.shiep.edu.cn")
    }

    private var summaryText: String {
        var lines = ["上电课表 · 网络诊断", "网络：\(pathText)", ""]
        for outcome in orderedOutcomes {
            lines.append("[\(outcome.isOK ? "通过" : "失败")] \(outcome.title) \(outcome.urlString)")
            lines.append(outcome.detail)
            lines.append("")
        }
        lines.append("时间：\(Date().formatted(date: .numeric, time: .standard))")
        return lines.joined(separator: "\n")
    }

    private func statusText(_ outcome: NetworkCheckOutcome?) -> String {
        guard let outcome else { return isRunning ? "检测中" : "未检测" }
        switch outcome.status {
        case .ok: return "通过"
        case .failed: return "失败"
        case .pending: return "检测中"
        }
    }

    private func statusColor(_ outcome: NetworkCheckOutcome?) -> Color {
        guard let outcome else { return store.theme.secondaryInk.opacity(0.55) }
        switch outcome.status {
        case .ok: return Color(hex: "22A67A")
        case .failed: return Color(hex: "E05A4F")
        case .pending: return Color(hex: "F0A43A")
        }
    }

    private func startPathMonitor() {
        guard monitor == nil else { return }
        let newMonitor = NWPathMonitor()
        monitor = newMonitor
        newMonitor.pathUpdateHandler = { path in
            let text = Self.pathDescription(path)
            DispatchQueue.main.async {
                pathText = text
            }
        }
        newMonitor.start(queue: DispatchQueue(label: "com.shiep.timetable.diagnostics.path"))
    }

    private static func pathDescription(_ path: NWPath) -> String {
        guard path.status == .satisfied else { return "没有可用网络（离线）" }
        var parts: [String] = []
        if path.usesInterfaceType(.wifi) { parts.append("Wi-Fi") }
        if path.usesInterfaceType(.cellular) { parts.append("蜂窝网络") }
        if path.usesInterfaceType(.wiredEthernet) { parts.append("有线网络") }
        if path.usesInterfaceType(.loopback) { parts.append("本机回环") }
        if parts.isEmpty { parts.append("已联网") }
        if path.isExpensive { parts.append("按流量计费") }
        if path.isConstrained { parts.append("低数据模式") }
        return parts.joined(separator: " · ")
    }

    @MainActor
    private func runChecks() async {
        guard !isRunning else { return }
        isRunning = true
        copied = false
        hasRun = true
        outcomes = NetworkDiagnostics.endpoints.map { endpoint in
            NetworkCheckOutcome(id: endpoint.id, title: endpoint.title, urlString: endpoint.urlString,
                                status: .pending, detail: "正在连接…", finalURL: nil, duration: 0)
        }

        await withTaskGroup(of: NetworkCheckOutcome.self) { group in
            for endpoint in NetworkDiagnostics.endpoints {
                group.addTask {
                    await NetworkDiagnostics.check(endpoint)
                }
            }
            for await result in group {
                if let index = outcomes.firstIndex(where: { $0.id == result.id }) {
                    outcomes[index] = result
                }
            }
        }
        isRunning = false
    }
}
