import SwiftUI

extension Color {
    init(hex: String) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var value: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&value)
        let r, g, b, a: Double
        switch cleaned.count {
        case 8:
            r = Double((value >> 24) & 0xFF) / 255
            g = Double((value >> 16) & 0xFF) / 255
            b = Double((value >> 8) & 0xFF) / 255
            a = Double(value & 0xFF) / 255
        default:
            r = Double((value >> 16) & 0xFF) / 255
            g = Double((value >> 8) & 0xFF) / 255
            b = Double(value & 0xFF) / 255
            a = 1
        }
        self.init(.sRGB, red: r, green: g, blue: b, opacity: a)
    }
}

extension UIColor {
    convenience init(hex: String) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var value: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&value)
        self.init(
            red: CGFloat((value >> 16) & 0xFF) / 255,
            green: CGFloat((value >> 8) & 0xFF) / 255,
            blue: CGFloat(value & 0xFF) / 255,
            alpha: 1
        )
    }
}

enum ThemeDecoration: String {
    case sunrise
    case aurora
    case ink
    case forest
    case blossom
    case midnight
    case slate
}

struct AppTheme: Identifiable, Hashable {
    let id: String
    let name: String
    let subtitle: String
    let startHex: String
    let endHex: String
    let accentHex: String
    let inkHex: String
    let isDark: Bool
    let decoration: ThemeDecoration

    var start: Color { Color(hex: startHex) }
    var end: Color { Color(hex: endHex) }
    var accent: Color { Color(hex: accentHex) }
    var ink: Color { Color(hex: inkHex) }
    var secondaryInk: Color { Color(hex: inkHex).opacity(isDark ? 0.62 : 0.55) }
    var cardFill: Color { isDark ? Color.white.opacity(0.10) : Color.white.opacity(0.78) }
    var cardStroke: Color { isDark ? Color.white.opacity(0.16) : Color.white.opacity(0.85) }
    var fieldFill: Color { isDark ? Color.white.opacity(0.12) : Color.white.opacity(0.72) }

    var gradient: LinearGradient {
        LinearGradient(colors: [start, end], startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    static let custom = AppTheme(
        id: "custom",
        name: "我的背景",
        subtitle: "从相册选择一张照片",
        startHex: "101828",
        endHex: "20304C",
        accentHex: "4F8CFF",
        inkHex: "FFFFFF",
        isDark: true,
        decoration: .midnight
    )
}

enum ThemeCatalog {
    static let all: [AppTheme] = [
        AppTheme(id: "dawn", name: "晨光", subtitle: "暖白与海蓝，清爽的日常", startHex: "EAF3FF", endHex: "FDF8F0", accentHex: "2F6BFF", inkHex: "10213B", isDark: false, decoration: .sunrise),
        AppTheme(id: "ocean", name: "深海", subtitle: "深海军蓝，专注学习", startHex: "07182F", endHex: "103B63", accentHex: "5CA8FF", inkHex: "F2F7FF", isDark: true, decoration: .aurora),
        AppTheme(id: "paper", name: "纸墨", subtitle: "米白纸张，安静克制", startHex: "F7F1E6", endHex: "EDE3D1", accentHex: "A45A34", inkHex: "2B2620", isDark: false, decoration: .slate),
        AppTheme(id: "forest", name: "松林", subtitle: "雾绿与苔色，柔和护眼", startHex: "E9F4EC", endHex: "F6F1E4", accentHex: "2C8C67", inkHex: "142C24", isDark: false, decoration: .forest),
        AppTheme(id: "sakura", name: "晚樱", subtitle: "粉色渐变，轻盈浪漫", startHex: "FCEBF2", endHex: "F4EEFF", accentHex: "D25588", inkHex: "38202C", isDark: false, decoration: .blossom),
        AppTheme(id: "midnight", name: "夜航", subtitle: "纯黑与电光蓝，OLED 友好", startHex: "020507", endHex: "0A1424", accentHex: "59B0FF", inkHex: "EDF5FF", isDark: true, decoration: .midnight)
    ]

    static func theme(id: String) -> AppTheme {
        all.first { $0.id == id } ?? all[0]
    }
}

struct ThemeBackground: View {
    let theme: AppTheme
    var customImage: UIImage?

    var body: some View {
        ZStack {
            if let customImage {
                Image(uiImage: customImage)
                    .resizable()
                    .scaledToFill()
                    .overlay(Color.black.opacity(0.28))
                    .overlay(
                        LinearGradient(
                            colors: [Color.black.opacity(0.30), Color.clear, Color.black.opacity(0.36)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
            } else {
                theme.gradient
                decoration
            }
        }
        .ignoresSafeArea()
    }

    @ViewBuilder
    private var decoration: some View {
        GeometryReader { proxy in
            let w = proxy.size.width
            let h = proxy.size.height
            ZStack {
                switch theme.decoration {
                case .sunrise:
                    Circle()
                        .fill(Color(hex: "FFD8A8").opacity(0.55))
                        .frame(width: w * 0.8)
                        .blur(radius: 4)
                        .offset(x: w * 0.3, y: -h * 0.33)
                    Circle()
                        .fill(Color(hex: "9CC8FF").opacity(0.5))
                        .frame(width: w * 0.7)
                        .blur(radius: 10)
                        .offset(x: -w * 0.36, y: h * 0.30)
                case .aurora:
                    Circle()
                        .fill(Color(hex: "37B6FF").opacity(0.28))
                        .frame(width: w * 0.9)
                        .blur(radius: 60)
                        .offset(x: w * 0.35, y: -h * 0.35)
                    Circle()
                        .fill(Color(hex: "6C5CFF").opacity(0.22))
                        .frame(width: w * 0.8)
                        .blur(radius: 70)
                        .offset(x: -w * 0.35, y: h * 0.12)
                case .ink:
                    Text("上电")
                        .font(.system(size: 180, weight: .black, design: .serif))
                        .foregroundStyle(Color.black.opacity(0.04))
                        .rotationEffect(.degrees(-12))
                        .offset(x: w * 0.22, y: -h * 0.22)
                case .forest:
                    Circle()
                        .fill(Color(hex: "8BC7A6").opacity(0.34))
                        .frame(width: w * 0.85)
                        .blur(radius: 40)
                        .offset(x: -w * 0.3, y: -h * 0.35)
                    Circle()
                        .fill(Color(hex: "E9C46A").opacity(0.22))
                        .frame(width: w * 0.7)
                        .blur(radius: 50)
                        .offset(x: w * 0.35, y: h * 0.24)
                case .blossom:
                    Circle()
                        .fill(Color(hex: "FFB6D0").opacity(0.45))
                        .frame(width: w * 0.8)
                        .blur(radius: 40)
                        .offset(x: w * 0.32, y: -h * 0.30)
                    Circle()
                        .fill(Color(hex: "C6B5FF").opacity(0.35))
                        .frame(width: w * 0.72)
                        .blur(radius: 55)
                        .offset(x: -w * 0.30, y: h * 0.28)
                case .midnight:
                    Circle()
                        .fill(Color(hex: "2E7CFF").opacity(0.20))
                        .frame(width: w * 0.95)
                        .blur(radius: 90)
                        .offset(x: w * 0.42, y: -h * 0.38)
                case .slate:
                    RoundedRectangle(cornerRadius: 60, style: .continuous)
                        .fill(Color.white.opacity(0.32))
                        .frame(width: w * 0.8, height: w * 0.8)
                        .rotationEffect(.degrees(18))
                        .offset(x: w * 0.36, y: -h * 0.20)
                }
            }
        }
        .allowsHitTesting(false)
    }
}

struct GlassCard<Content: View>: View {
    let theme: AppTheme
    var padding: CGFloat = 16
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(padding)
            .background(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(theme.cardFill)
                    .overlay(
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .stroke(theme.cardStroke, lineWidth: 1)
                    )
            )
    }
}

struct SectionTitle: View {
    let title: String
    var subtitle: String?
    let theme: AppTheme

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .font(.system(size: 18, weight: .bold, design: .rounded))
                .foregroundStyle(theme.ink)
            if let subtitle {
                Text(subtitle)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(theme.secondaryInk)
            }
            Spacer()
        }
    }
}
