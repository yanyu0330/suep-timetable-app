import SwiftUI
import PhotosUI

struct ThemeSheet: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    @State private var photoItem: PhotosPickerItem?
    @State private var isLoadingPhoto = false
    @State private var photoError: String?

    var body: some View {
        NavigationStack {
            ZStack {
                ThemeBackground(theme: store.theme, customImage: store.customBackgroundForTheme)
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 16) {
                        header
                        themeGrid
                        customSection
                        tip
                    }
                    .padding(16)
                    .padding(.bottom, 28)
                }
            }
            .navigationTitle("主题与背景")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") { dismiss() }
                        .fontWeight(.semibold)
                }
            }
            .onChange(of: photoItem) { _, newValue in
                guard let newValue else { return }
                loadPhoto(newValue)
            }
            .alert("无法读取照片", isPresented: Binding(
                get: { photoError != nil },
                set: { if !$0 { photoError = nil } }
            )) {
                Button("好", role: .cancel) { photoError = nil }
            } message: {
                Text(photoError ?? "")
            }
        }
        .preferredColorScheme(store.theme.isDark ? .dark : .light)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("给课表换一种心情")
                .font(.system(size: 22, weight: .heavy, design: .rounded))
                .foregroundStyle(store.theme.ink)
            Text("内置 6 套精心调校的主题，也可以从相册选一张自己的照片。")
                .font(.system(size: 12))
                .foregroundStyle(store.theme.secondaryInk)
                .lineSpacing(3)
        }
    }

    private var themeGrid: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
            ForEach(ThemeCatalog.all) { theme in
                themeCard(theme)
            }
        }
    }

    private func themeCard(_ theme: AppTheme) -> some View {
        let selected = store.settings.themeID == theme.id
        return Button {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.82)) {
                store.selectTheme(theme.id)
            }
        } label: {
            VStack(alignment: .leading, spacing: 0) {
                preview(theme)
                    .frame(height: 108)
                    .clipped()
                HStack(spacing: 5) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(theme.name)
                            .font(.system(size: 13, weight: .bold, design: .rounded))
                            .foregroundStyle(store.theme.ink)
                        Text(theme.subtitle)
                            .font(.system(size: 9))
                            .foregroundStyle(store.theme.secondaryInk)
                            .lineLimit(1)
                    }
                    Spacer(minLength: 0)
                    if selected {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(theme.accent)
                    }
                }
                .padding(10)
            }
            .background(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(store.theme.cardFill)
                    .overlay(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .stroke(selected ? theme.accent : store.theme.cardStroke, lineWidth: selected ? 2 : 1)
                    )
            )
            .overlay(alignment: .topTrailing) {
                if selected {
                    Text("使用中")
                        .font(.system(size: 8.5, weight: .bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(theme.accent))
                        .padding(8)
                }
            }
        }
        .buttonStyle(.plain)
    }

    private func preview(_ theme: AppTheme) -> some View {
        ZStack {
            theme.gradient
            Circle()
                .fill(theme.accent.opacity(0.28))
                .frame(width: 100, height: 100)
                .blur(radius: 16)
                .offset(x: 38, y: -30)
            Circle()
                .fill(Color.white.opacity(theme.isDark ? 0.10 : 0.38))
                .frame(width: 80, height: 80)
                .blur(radius: 10)
                .offset(x: -46, y: 40)
            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 4) {
                    ForEach(0..<3, id: \.self) { index in
                        RoundedRectangle(cornerRadius: 2)
                            .fill(theme.ink.opacity(index == 0 ? 0.85 : 0.35))
                            .frame(width: index == 0 ? 26 : 13, height: 4)
                    }
                    Spacer()
                }
                ForEach(0..<3, id: \.self) { row in
                    HStack(spacing: 4) {
                        ForEach(0..<4, id: \.self) { column in
                            RoundedRectangle(cornerRadius: 3, style: .continuous)
                                .fill(column == 1 && row != 2 ? theme.accent.opacity(0.9) : theme.ink.opacity(0.13))
                                .frame(height: 17)
                        }
                    }
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
        }
    }

    private var customSection: some View {
        let hasCustomBackground = store.customBackground != nil
        let accent = store.theme.accent
        return GlassCard(theme: store.theme) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 8) {
                    Image(systemName: "photo.on.rectangle.angled")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(store.theme.accent)
                    Text("自定义背景")
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundStyle(store.theme.ink)
                    Spacer()
                    if store.settings.themeID == "custom" {
                        Text("使用中")
                            .font(.system(size: 9.5, weight: .bold))
                            .foregroundStyle(store.theme.accent)
                    }
                }

                if let image = store.customBackground {
                    ZStack(alignment: .bottomLeading) {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFill()
                            .frame(height: 150)
                            .frame(maxWidth: .infinity)
                            .clipped()
                            .overlay(
                                LinearGradient(
                                    colors: [.clear, .black.opacity(0.55)],
                                    startPoint: .center,
                                    endPoint: .bottom
                                )
                            )
                        Text("我的课表背景")
                            .font(.system(size: 12, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                            .padding(12)
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                }

                HStack(spacing: 9) {
                    PhotosPicker(selection: $photoItem, matching: .images, photoLibrary: .shared()) {
                        HStack(spacing: 6) {
                            if isLoadingPhoto {
                                ProgressView()
                                    .tint(.white)
                                    .scaleEffect(0.75)
                            } else {
                                Image(systemName: "photo.badge.plus")
                                    .font(.system(size: 12, weight: .semibold))
                            }
                            Text(hasCustomBackground ? "更换照片" : "从相册选择")
                                .font(.system(size: 12, weight: .semibold))
                        }
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 11)
                        .background(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(accent)
                        )
                    }
                    .buttonStyle(.plain)
                    .disabled(isLoadingPhoto)

                    if hasCustomBackground {
                        Button {
                            withAnimation(.easeInOut(duration: 0.2)) {
                                store.clearCustomBackground()
                                if store.settings.themeID == "custom" { store.selectTheme("dawn") }
                            }
                        } label: {
                            Image(systemName: "trash")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundStyle(Color(hex: "E05252"))
                                .padding(.horizontal, 14)
                                .padding(.vertical, 11)
                                .background(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .fill(Color(hex: "E05252").opacity(0.12))
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }

                if store.customBackground != nil && store.settings.themeID != "custom" {
                    Button {
                        store.selectTheme("custom")
                    } label: {
                        Text("使用这张照片作为课表背景")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(store.theme.accent)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var tip: some View {
        HStack(alignment: .top, spacing: 7) {
            Image(systemName: "lock.shield")
                .font(.system(size: 10, weight: .semibold))
            Text("主题与背景只保存在这台设备上，不会上传到任何服务器。照片会自动压缩，节省存储空间。")
                .font(.system(size: 10))
                .lineSpacing(3)
        }
        .foregroundStyle(store.theme.secondaryInk)
        .padding(.horizontal, 4)
    }

    private func loadPhoto(_ item: PhotosPickerItem) {
        isLoadingPhoto = true
        Task {
            defer { isLoadingPhoto = false }
            do {
                guard let data = try await item.loadTransferable(type: Data.self),
                      let image = UIImage(data: data) else {
                    await MainActor.run { photoError = "这张照片无法读取，请换一张试试。" }
                    return
                }
                await MainActor.run {
                    store.setCustomBackground(image)
                    store.selectTheme("custom")
                }
            } catch {
                await MainActor.run { photoError = error.localizedDescription }
            }
        }
    }
}
