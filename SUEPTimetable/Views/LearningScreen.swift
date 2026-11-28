import SwiftUI

struct LearningScreen: View {
    @EnvironmentObject private var store: AppStore

    @State private var filter: ResourceFilter = .all
    @State private var browser: BrowserTarget?
    @State private var showNewResource = false
    @State private var editingResource: LearningResource?
    @State private var showPlanGenerator = false
    @State private var showCoursewareImport = false
    @State private var previewCourseware: CoursewareFile?
    @ObservedObject private var coursewareLibrary = CoursewareLibrary.shared

    private var filteredResources: [LearningResource] {
        store.resources.filter { filter.matches($0) }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                ThemeBackground(theme: store.theme, customImage: store.customBackgroundForTheme)
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 16) {
                        header
                        overviewCard
                        coursewareBanner
                        coursewareSection
                        resourceSection
                        planSection
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 10)
                    .padding(.bottom, 24)
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar(.hidden, for: .navigationBar)
            .sheet(item: $browser) { target in
                BrowserView(title: target.title, url: target.url, theme: store.theme) { pageTitle, pageURL in
                    saveResource(pageTitle: pageTitle, pageURL: pageURL, fallbackTitle: target.title)
                }
            }
            .sheet(isPresented: $showNewResource) {
                ResourceEditorView(resource: nil)
                    .environmentObject(store)
            }
            .sheet(item: $editingResource) { resource in
                ResourceEditorView(resource: resource)
                    .environmentObject(store)
            }
            .sheet(isPresented: $showPlanGenerator) {
                PlanGeneratorSheet()
                    .environmentObject(store)
            }
            .fullScreenCover(isPresented: $showCoursewareImport) {
                CoursewareImportView()
                    .environmentObject(store)
            }
            .sheet(item: $previewCourseware) { file in
                PDFQuickLook(url: file.url)
                    .ignoresSafeArea()
            }
        }
        .preferredColorScheme(store.theme.isDark ? .dark : .light)
    }

    private func saveResource(pageTitle: String, pageURL: URL, fallbackTitle: String) {
        let urlString = pageURL.absoluteString
        if let existing = store.resources.first(where: { $0.urlString == urlString }) {
            store.touchResource(existing)
            return
        }
        let host = (pageURL.host ?? "").lowercased()
        let provider: LearningProvider
        if host.contains("zhihuishu") {
            provider = .zhihuishu
        } else if host.contains("chaoxing") || host.contains("xuexitong") {
            provider = .chaoxing
        } else if host.contains("icourse163") {
            provider = .mooc
        } else {
            provider = .other
        }
        let trimmed = pageTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        let title = trimmed.isEmpty ? fallbackTitle : String(trimmed.prefix(40))
        store.addResource(LearningResource(title: title, urlString: urlString, provider: provider))
    }

    private var header: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text("学习空间")
                    .font(.system(size: 26, weight: .heavy, design: .rounded))
                    .foregroundStyle(store.theme.ink)
                Text("把课程、资源和复习计划放在一起")
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundStyle(store.theme.secondaryInk)
            }
            Spacer()
            Button {
                showCoursewareImport = true
            } label: {
                ZStack(alignment: .topTrailing) {
                    Image(systemName: "folder.fill")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(Color(hex: "12B7F5"))
                        .frame(width: 38, height: 38)
                        .background(Circle().fill(store.theme.cardFill))
                    if !coursewareLibrary.files.isEmpty {
                        Text("\(coursewareLibrary.files.count)")
                            .font(.system(size: 7, weight: .bold))
                            .foregroundStyle(.white)
                            .padding(3)
                            .background(Circle().fill(Color(hex: "12B7F5")))
                            .offset(x: 2, y: -2)
                    }
                }
            }
            .buttonStyle(.plain)
            .accessibilityLabel("QQ 群文件课件库")
            Button {
                showNewResource = true
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 38, height: 38)
                    .background(Circle().fill(store.theme.accent))
            }
            .buttonStyle(.plain)
        }
    }

    private var overviewCard: some View {
        GlassCard(theme: store.theme, padding: 15) {
            HStack(spacing: 0) {
                stat(value: "\(store.resources.count)", label: "学习资源", symbol: "books.vertical.fill", tint: store.theme.accent)
                divider
                stat(value: "\(store.resources.filter(\.isFavorite).count)", label: "收藏", symbol: "star.fill", tint: Color(hex: "F0A43A"))
                divider
                stat(value: "\(store.activePlans.count)", label: "复习路线", symbol: "point.topleft.down.to.point.bottomright.curvepath", tint: Color(hex: "22A67A"))
                divider
                stat(value: "\(coursewareLibrary.files.count)", label: "课件", symbol: "folder.fill", tint: Color(hex: "12B7F5"))
            }
        }
    }

    private var divider: some View {
        Rectangle()
            .fill(store.theme.ink.opacity(0.08))
            .frame(width: 1, height: 34)
    }

    private func stat(value: String, label: String, symbol: String, tint: Color) -> some View {
        VStack(spacing: 4) {
            HStack(spacing: 4) {
                Image(systemName: symbol)
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(tint)
                Text(value)
                    .font(.system(size: 19, weight: .heavy, design: .rounded))
                    .foregroundStyle(store.theme.ink)
            }
            Text(label)
                .font(.system(size: 9.5, weight: .medium))
                .foregroundStyle(store.theme.secondaryInk)
        }
        .frame(maxWidth: .infinity)
    }

    private var coursewareBanner: some View {
        Button {
            showCoursewareImport = true
        } label: {
            HStack(spacing: 11) {
                IconBadge(symbol: "folder.fill", tint: Color(hex: "12B7F5"), size: 38)
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text("从 QQ 群导入课件")
                            .font(.system(size: 12.5, weight: .bold, design: .rounded))
                            .foregroundStyle(store.theme.ink)
                        Text("推荐")
                            .font(.system(size: 8, weight: .bold))
                            .foregroundStyle(Color(hex: "12B7F5"))
                            .padding(.horizontal, 5)
                            .padding(.vertical, 2)
                            .background(Capsule().fill(Color(hex: "12B7F5").opacity(0.12)))
                    }
                    Text("QQ 群文件 → 用其他应用打开 → 上电课表")
                        .font(.system(size: 9.2))
                        .foregroundStyle(store.theme.secondaryInk)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                }
                Spacer(minLength: 0)
                Text("开始")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(Color(hex: "12B7F5"))
                    .padding(.horizontal, 9)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(Color(hex: "12B7F5").opacity(0.12)))
            }
            .padding(12)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(store.theme.cardFill)
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .stroke(Color(hex: "12B7F5").opacity(0.25), lineWidth: 1)
                    )
            )
        }
        .buttonStyle(.plain)
    }

    private var coursewareSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            if !coursewareLibrary.files.isEmpty {
                HStack {
                    SectionTitle(
                        title: "课件库",
                        subtitle: "\(coursewareLibrary.files.count) 个 · \(coursewareLibrary.totalSizeText)",
                        theme: store.theme
                    )
                    Spacer(minLength: 0)
                    Button {
                        showCoursewareImport = true
                    } label: {
                        Text("全部")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(Color(hex: "12B7F5"))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(Capsule().fill(Color(hex: "12B7F5").opacity(0.12)))
                    }
                    .buttonStyle(.plain)
                }

                ForEach(Array(coursewareLibrary.files.prefix(3))) { file in
                    coursewareRow(file)
                }
            }
        }
    }

    private func coursewareRow(_ file: CoursewareFile) -> some View {
        HStack(spacing: 11) {
            Button {
                previewCourseware = file
            } label: {
                HStack(spacing: 11) {
                    IconBadge(symbol: file.icon, tint: Color(hex: file.tintHex), size: 36)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(file.title)
                            .font(.system(size: 12.5, weight: .semibold, design: .rounded))
                            .foregroundStyle(store.theme.ink)
                            .lineLimit(1)
                        Text("\(file.displayExtension) · \(file.sizeText) · \(file.dateText)")
                            .font(.system(size: 9.5))
                            .foregroundStyle(store.theme.secondaryInk)
                    }
                    Spacer(minLength: 0)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            ShareLink(item: file.url) {
                Image(systemName: "square.and.arrow.up")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(store.theme.accent)
                    .frame(width: 28, height: 30)
            }

            Menu {
                Button {
                    previewCourseware = file
                } label: {
                    Label("预览", systemImage: "eye")
                }
                ShareLink(item: file.url) {
                    Label("分享 / 存储到文件", systemImage: "square.and.arrow.up")
                }
                Button(role: .destructive) {
                    coursewareLibrary.delete(file)
                } label: {
                    Label("删除", systemImage: "trash")
                }
            } label: {
                Image(systemName: "ellipsis")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(store.theme.secondaryInk)
                    .frame(width: 24, height: 30)
            }
        }
        .padding(11)
        .background(
            RoundedRectangle(cornerRadius: 17, style: .continuous)
                .fill(store.theme.cardFill)
                .overlay(
                    RoundedRectangle(cornerRadius: 17, style: .continuous)
                        .stroke(store.theme.cardStroke, lineWidth: 1)
                )
        )
    }

    private var resourceSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                SectionTitle(title: "学习资源", subtitle: "\(filteredResources.count) 个", theme: store.theme)
                Button {
                    showCoursewareImport = true
                } label: {
                    Text("QQ 导入")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(Color(hex: "12B7F5"))
                        .padding(.horizontal, 9)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(Color(hex: "12B7F5").opacity(0.12)))
                }
                .buttonStyle(.plain)
                Button {
                    showNewResource = true
                } label: {
                    Text("添加")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(store.theme.accent)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(store.theme.accent.opacity(0.12)))
                }
                .buttonStyle(.plain)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 7) {
                    ForEach(ResourceFilter.allCases) { item in
                        Chip(text: item.title, isSelected: filter == item, theme: store.theme) {
                            withAnimation(.easeInOut(duration: 0.18)) { filter = item }
                        }
                    }
                }
                .padding(.vertical, 2)
            }

            if filteredResources.isEmpty {
                EmptyState(
                    symbol: "books.vertical",
                    title: "还没有学习资源",
                    message: "把课件、网课或资料链接收藏到这里，也可以从 QQ 群导入课件。",
                    theme: store.theme,
                    actionTitle: "添加第一个资源"
                ) {
                    showNewResource = true
                }
            } else {
                VStack(spacing: 9) {
                    ForEach(filteredResources) { resource in
                        resourceRow(resource)
                    }
                }
            }
        }
    }

    private func resourceRow(_ resource: LearningResource) -> some View {
        HStack(spacing: 11) {
            Button {
                open(resource)
            } label: {
                HStack(spacing: 11) {
                    Image(systemName: resource.provider.icon)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Color(hex: resource.provider.tintHex))
                        .frame(width: 38, height: 38)
                        .background(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(Color(hex: resource.provider.tintHex).opacity(0.13))
                        )

                    VStack(alignment: .leading, spacing: 3) {
                        Text(resource.title)
                            .font(.system(size: 13, weight: .bold, design: .rounded))
                            .foregroundStyle(store.theme.ink)
                            .lineLimit(1)
                        HStack(spacing: 5) {
                            Text(resource.provider.name)
                                .font(.system(size: 9, weight: .semibold))
                                .foregroundStyle(Color(hex: resource.provider.tintHex))
                            if !resource.courseName.isEmpty {
                                Text("·")
                                    .font(.system(size: 9))
                                    .foregroundStyle(store.theme.secondaryInk)
                                Text(resource.courseName)
                                    .font(.system(size: 9))
                                    .foregroundStyle(store.theme.secondaryInk)
                                    .lineLimit(1)
                            }
                            if let last = resource.lastOpenedAt {
                                Text("· \(relativeDate(last))")
                                    .font(.system(size: 9))
                                    .foregroundStyle(store.theme.secondaryInk)
                            }
                        }
                    }
                    Spacer(minLength: 0)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            Button {
                store.toggleFavorite(resource)
            } label: {
                Image(systemName: resource.isFavorite ? "star.fill" : "star")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(resource.isFavorite ? Color(hex: "F0A43A") : store.theme.secondaryInk.opacity(0.7))
                    .frame(width: 30, height: 30)
            }
            .buttonStyle(.plain)

            Menu {
                Button {
                    editingResource = resource
                } label: {
                    Label("编辑", systemImage: "pencil")
                }
                Button {
                    UIApplication.shared.open(resource.url ?? resource.provider.startURL)
                } label: {
                    Label("在 Safari 打开", systemImage: "safari")
                }
                Divider()
                Button(role: .destructive) {
                    store.deleteResource(resource)
                } label: {
                    Label("删除", systemImage: "trash")
                }
            } label: {
                Image(systemName: "ellipsis")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(store.theme.secondaryInk)
                    .frame(width: 24, height: 30)
            }
        }
        .padding(11)
        .background(
            RoundedRectangle(cornerRadius: 17, style: .continuous)
                .fill(store.theme.cardFill)
                .overlay(
                    RoundedRectangle(cornerRadius: 17, style: .continuous)
                        .stroke(store.theme.cardStroke, lineWidth: 1)
                )
        )
    }

    private var planSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                SectionTitle(title: "复习路线", subtitle: "按考试日期自动拆解", theme: store.theme)
                Button {
                    showPlanGenerator = true
                } label: {
                    Text("制定")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 11)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(store.theme.accent))
                }
                .buttonStyle(.plain)
            }

            if store.activePlans.isEmpty {
                Button {
                    showPlanGenerator = true
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: "point.topleft.down.to.point.bottomright.curvepath")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(store.theme.accent)
                            .frame(width: 40, height: 40)
                            .background(Circle().fill(store.theme.accent.opacity(0.12)))
                        VStack(alignment: .leading, spacing: 3) {
                            Text("制定第一条复习路线")
                                .font(.system(size: 13, weight: .bold, design: .rounded))
                                .foregroundStyle(store.theme.ink)
                            Text("诊断 → 基础回顾 → 专题突破 → 模拟冲刺")
                                .font(.system(size: 9.5))
                                .foregroundStyle(store.theme.secondaryInk)
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(store.theme.secondaryInk)
                    }
                    .padding(13)
                    .background(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .fill(store.theme.cardFill)
                            .overlay(
                                RoundedRectangle(cornerRadius: 18, style: .continuous)
                                    .stroke(store.theme.accent.opacity(0.25), lineWidth: 1)
                            )
                    )
                }
                .buttonStyle(.plain)
            } else {
                VStack(spacing: 9) {
                    ForEach(store.activePlans) { plan in
                        NavigationLink(value: plan) {
                            planRow(plan)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .navigationDestination(for: StudyPlan.self) { plan in
            PlanDetailView(plan: plan)
                .environmentObject(store)
        }
    }

    private func planRow(_ plan: StudyPlan) -> some View {
        let tasks = store.tasks(for: plan)
        let completed = tasks.filter(\.isDone).count
        let progress = tasks.isEmpty ? 0.0 : Double(completed) / Double(tasks.count)
        let days = Calendar.current.dateComponents([.day], from: Calendar.current.startOfDay(for: Date()), to: Calendar.current.startOfDay(for: plan.examDate)).day ?? 0
        return VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(plan.title)
                        .font(.system(size: 13.5, weight: .bold, design: .rounded))
                        .foregroundStyle(store.theme.ink)
                        .lineLimit(1)
                    Text("\(plan.courseName) · 考试 \(shortDate(plan.examDate))")
                        .font(.system(size: 9.5))
                        .foregroundStyle(store.theme.secondaryInk)
                }
                Spacer()
                Text(days >= 0 ? "D-\(days)" : "已结束")
                    .font(.system(size: 10, weight: .heavy, design: .rounded))
                    .foregroundStyle(days <= 7 ? Color(hex: "E05252") : store.theme.accent)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Capsule().fill((days <= 7 ? Color(hex: "E05252") : store.theme.accent).opacity(0.12)))
            }
            ProgressBar(value: progress, color: store.theme.accent, height: 6, track: store.theme.fieldFill)
            HStack {
                Text("\(plan.stages.count) 个阶段 · \(completed)/\(tasks.count) 项完成")
                    .font(.system(size: 9.5, weight: .medium))
                    .foregroundStyle(store.theme.secondaryInk)
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(store.theme.secondaryInk)
            }
        }
        .padding(13)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(store.theme.cardFill)
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(store.theme.cardStroke, lineWidth: 1)
                )
        )
    }

    private func open(_ resource: LearningResource) {
        store.touchResource(resource)
        browser = BrowserTarget(title: resource.title, url: resource.url ?? resource.provider.startURL)
    }

    private func shortDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "M月d日"
        return formatter.string(from: date)
    }

    private func relativeDate(_ date: Date) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.unitsStyle = .short
        return formatter.localizedString(for: date, relativeTo: Date())
    }
}

// MARK: - Filter

enum ResourceFilter: String, CaseIterable, Identifiable {
    case all
    case favorite

    var id: String { rawValue }

    var title: String {
        switch self {
        case .all: return "全部"
        case .favorite: return "收藏"
        }
    }

    func matches(_ resource: LearningResource) -> Bool {
        switch self {
        case .all: return true
        case .favorite: return resource.isFavorite
        }
    }
}

struct BrowserTarget: Identifiable {
    let id = UUID()
    let title: String
    let url: URL
}

// MARK: - Resource editor

struct ResourceEditorView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    private let original: LearningResource?
    @State private var title: String
    @State private var urlString: String
    @State private var provider: LearningProvider
    @State private var courseName: String
    @State private var note: String
    @State private var showValidation = false

    init(resource: LearningResource?) {
        original = resource
        _title = State(initialValue: resource?.title ?? "")
        _urlString = State(initialValue: resource?.urlString ?? "")
        _provider = State(initialValue: resource?.provider ?? .other)
        _courseName = State(initialValue: resource?.courseName ?? "")
        _note = State(initialValue: resource?.note ?? "")
    }

    private var isNew: Bool { original == nil }

    var body: some View {
        NavigationStack {
            ZStack {
                ThemeBackground(theme: store.theme, customImage: nil)
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 14) {
                        GlassCard(theme: store.theme) {
                            VStack(alignment: .leading, spacing: 13) {
                                ThemedField(title: "资源名称", placeholder: "例：高等数学 第 3 章 网课", text: $title, theme: store.theme)
                                ThemedField(title: "链接地址", placeholder: "https://", text: $urlString, theme: store.theme, keyboard: .URL)
                                ThemedField(title: "关联课程", placeholder: "可选，例：高等数学 A(上)", text: $courseName, theme: store.theme)

                                ThemedTextEditor(title: "备注", placeholder: "章节、作业要求、观看进度…", text: $note, theme: store.theme, minHeight: 75)
                            }
                        }

                        Button {
                            save()
                        } label: {
                            Text(isNew ? "添加资源" : "保存修改")
                        }
                        .buttonStyle(PrimaryButtonStyle(accent: store.theme.accent))
                        .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty || urlString.trimmingCharacters(in: .whitespaces).isEmpty)
                    }
                    .padding(16)
                }
            }
            .navigationTitle(isNew ? "添加学习资源" : "编辑资源")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("保存") { save() }
                        .fontWeight(.semibold)
                }
            }
            .alert("链接格式不对", isPresented: $showValidation) {
                Button("好", role: .cancel) {}
            } message: {
                Text("请填写以 http:// 或 https:// 开头的完整链接。")
            }
        }
        .preferredColorScheme(store.theme.isDark ? .dark : .light)
    }

    private func save() {
        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        var cleanURL = urlString.trimmingCharacters(in: .whitespacesAndNewlines)
        if !cleanURL.lowercased().hasPrefix("http://") && !cleanURL.lowercased().hasPrefix("https://") {
            cleanURL = "https://" + cleanURL
        }
        guard let url = URL(string: cleanURL), url.host != nil, !cleanTitle.isEmpty else {
            showValidation = true
            return
        }

        if var resource = original {
            resource.title = cleanTitle
            resource.urlString = cleanURL
            resource.provider = provider
            resource.courseName = courseName.trimmingCharacters(in: .whitespacesAndNewlines)
            resource.note = note.trimmingCharacters(in: .whitespacesAndNewlines)
            store.updateResource(resource)
        } else {
            store.addResource(LearningResource(
                title: cleanTitle,
                urlString: cleanURL,
                provider: provider,
                courseName: courseName.trimmingCharacters(in: .whitespacesAndNewlines),
                note: note.trimmingCharacters(in: .whitespacesAndNewlines)
            ))
        }
        dismiss()
    }
}
