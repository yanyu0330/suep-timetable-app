# 上电课表 · SUEP Timetable

面向上海电力大学本科生的课表 App。iOS 版为原生 SwiftUI、零第三方依赖；另提供 Android APK、Windows 安装包、macOS DMG，以及可安装到桌面、支持离线打开的 PWA 网页版。数据默认只保存在本机。

> 非学校官方 App。教务系统与校园邮箱通过官方网页登录，App 不代理、不破解、不上传账号密码。平台账号可自愿保存到本机 Keychain，用于登录页自动填充。QQ 群文件通过 iOS 系统「用其他应用打开」导入，App 不读取 QQ 登录态，也不保存 QQ 密码。智慧树/学习通/中国大学 MOOC 的在线抓取与 PDF 自动下载已移除。

![课表](docs/screenshots/shot-timetable-light.png)

**下载**

- iOS / iPadOS：源码在本仓库，用 Xcode 打开 `SUEPTimetable.xcodeproj` 运行。
- macOS：[`release/SUEPTimetable-1.0-macOS.dmg`](release/SUEPTimetable-1.0-macOS.dmg)（macOS 14+，Apple Silicon / Intel）。
- Android：[`release/SUEPTimetable-0.1-android.apk`](release/SUEPTimetable-0.1-android.apk)（Android 7.0+）。
- Windows：[`release/SUEPTimetable-0.1-Windows-Setup.exe`](release/SUEPTimetable-0.1-Windows-Setup.exe)（Windows 10/11 x64）。
- PWA 网页版：[yanyu0330.github.io/suep-timetable-app/pwa](https://yanyu0330.github.io/suep-timetable-app/pwa/)（手机/电脑浏览器打开，可安装到桌面，离线可看课表）。

GitHub 仓库：[yanyu0330/suep-timetable-app](https://github.com/yanyu0330/suep-timetable-app)。

## 功能

### 1. 课表

- 周一至周日 × 13 节的周课表，支持显示/隐藏周末。
- 每个课程块直接显示 **课程名、教室、教师、起止时间、上课周数**；单节课和连堂课自适应排版。
- 左侧时间列按上电 13 节作息显示每节的 **节号、开始时间、结束时间**，不是只显示第一节。
- 周切换器显示每周日期范围，点击「本周」回到当前周；支持左右切换和横向滚动。
- 今日课程、下一节课卡片；当前时间红线。
- 点击课程块查看详情：教师、教室、学分、考试日期、周次网格、笔记、同一课程的其他时段。
- 新建/编辑/删除课程，可改名称、教师、教室、学分、星期、起止节、周次（全选/单周/双周/清空）、考试日期、颜色、备注。
- 保存时检测同一时间段冲突，冲突可确认后继续保存。
- 上课前自动提醒：默认提前 10 分钟发送本地通知（可选上课时、提前 5/10/15/20/30 分钟），按周次和课程自动排程，课程或学期变化后自动重排；系统最多保留 64 条待发通知。可在「我的 → 上课提醒」开关、改提前时间或去系统设置开权限。

### 2. 课表导入

三种方式，均在「课表 → 导入」中：

- **教务系统（内置浏览器）**：初始页直接打开 `https://jw.shiep.edu.cn/eams/index.action`。入口一的「统一身份认证」不再依赖旧页面的 `bg.Go`：App 会把它改成蓝色大按钮，并在页面底部注入「统一身份认证登录」按钮；点击后由原生直接载入预取好的 CAS 表单，不会卡在入口选择或白屏。登录后点左侧「我的 → 我的课表」，等表格加载完成后点「读取课表」。

  右上角还有两个入口：「本科生院」回到 `https://jwc.shiep.edu.cn/`，「统一认证登录」直接用学校 CAS 登录页。网页底部固定有「直接进入统一身份认证」按钮，入口一/入口二区域点不动时直接用它。底部还有后退、前进、刷新，网页右下角可缩放 60%–300%。如果教务系统 9 秒还没加载出来，会出现「先看本科生院」的提示。
- **图片识别**：选一张课表截图或照片，App 用本机 Vision 识别文字，按星期列/节次行还原课程，再进入导入预览；识别不准时可以展开「识别出的文字」手动修正。
- **粘贴文本**：从教务系统网页或截图整理后粘贴，一行一门课，例如：

  ```
  高等数学 A(上) | 张明 | 一教 A101 | 周一 1-2节 | 1-16周
  大学物理 | 刘洋 | 一教 A203 | 周二 3-4节 | 3-16周
  电路原理 | 王强 | 实验楼 C305 | 周四 3-4节 | 1-8周,10-16周
  ```

导入前会显示预览，默认勾选「覆盖现有课表」，避免重复导入产生重复课程；取消勾选则追加到现有课表。解析器支持：

- 金智 EAMS 课表优先直接读取页面里的 `CourseTable` / `TaskActivity` 数据（自动兼容顶部页面与 `main` iframe），直接得到课程、教师、教室和 53 位周次，不会再把课程号、教师姓名拆成单独课程；读取失败才回退表格解析。
- 表格的 `rowspan` / `colspan`、星期表头、节次行。
- 同一单元格内多门课程（空行或分隔线拆分）。
- `1-16周`、`1-8周,10-16周`、`1-16周(单)`、`单周/双周` 等周次写法。
- 行顺序不固定：先识别周次，再识别教室、教师，最后取课程名；「电磁场与电磁波」「大学物理实验」等课程名不会被误判成教室。
- 教务页面结构变化时，会继续回退扫描页面里的 `activities` / `courseTable` 等全局数据，并在诊断信息里给出原因。
- 图片识别会过滤左侧菜单、底部课程列表、TabBar、星期表头等噪声，按课程名锚点聚合单元格；去掉 `(2800001.42)` 这类课程代码，拆分教师、教室和周次。
- 同一格里的多门课会拆成多条（例如周五 1-2 的 C 语言两行、周六 1-2 的军事技能/军事理论）；同名、同星期、同节次的重复课程会合并，周次取并集。
- 中文节次「第一节…第十三节」和阿拉伯数字节次都支持；课程块跨多节时会按文字行范围估算起止节次，导入后建议核对一遍。

> 校外网络通常无法直连教务系统。请连接校园网/VPN，或改用粘贴导入。导入页的「Safari」按钮只用于排查网络/查看页面，Safari 的登录 Cookie 不会共享给 App。
>
> 教务系统是老的桌面页面，App 内做了兼容：去掉挡住点击的「请使用 IE8」提示层；把 `target="_blank"` 链接改成当前页打开；把网页容器固定在稳定的布局位置，避免加载进度条出现时反复重建 WKWebView 导致页面闪烁、点击失效。
>
> 统一认证登录页的 form action 里带 `service=http://jw.shiep.edu.cn/...`，iOS WKWebView 会预连接这个校外不可达的 HTTP 地址，页面在超时前一直白屏。现在改为先用 `URLSession` 取回同一份 HTML，把 `service` 从 action 挪到隐藏字段，再用 `loadHTMLString` 渲染；登录 POST 仍然提交到 `/authserver/login`，参数和验证码逻辑不变。登录页因此可以直接显示。入口一的旧 `onclick` 不可靠时，页面会发消息给原生并调用同一个预取函数；底部「直接进入统一身份认证」按钮也走这条路径。已用测试账号验证：服务端返回「您提供的用户名或者密码有误」，而不是「应用未注册」，说明 `service` 被 CAS 正常接受。
>
> 导入页右上角新增「网络诊断」：并行测试教务系统、学校 VPN 门户、统一身份认证和公网基准，显示 HTTP 状态、耗时和错误码；失败时会直接说明是超时、DNS、端口拦截还是 ATS，并提供 Safari 与「打开学校 VPN 门户」按钮。实测校外网络常见结果是「教务系统 -1001 超时，VPN 门户/统一认证/公网 200」，说明需要先连校园网或学校 VPN，而不是 App 崩溃。

> 统一身份认证登录成功后，学校会回跳到 `http://jw.shiep.edu.cn/...`。Safari 允许 HTTP，但 `WKWebView` 默认会被 ATS 拦截；因此 `Config/Info.plist` 对 `*.shiep.edu.cn` 以及学习平台域名（`zhihuishu.com`、`chaoxing.com`、`icourse163.org`）开启了 `NSExceptionAllowsInsecureHTTPLoads`。这个例外只影响这些特定域名，不影响其他网站。

### 3. 主题与背景

- 6 套内置主题：晨光、深海、纸墨、松林、晚樱、夜航（含两套深色 OLED 友好主题）。
- 「我的 → 外观主题」或课表右上角调色盘进入。
- 支持从相册选择一张照片作为自定义背景，自动压缩后保存在本机；可随时更换或移除。
- 所有页面、课程块、TabBar 都会跟随主题变色。

### 4. 学习空间

#### 从 QQ 群文件导入课件（推荐）

- 在 QQ 群聊里打开「群文件」，点文件右侧「···」或下载后选择 **用其他应用打开**，在应用列表里选 **上电课表**；文件会直接进入「学习 → 课件库」。也可以把文件先存到「文件」App，再点学习页的「从文件选择」。
- 支持 PDF、Word、PowerPoint、Excel、ZIP、视频、图片和纯文本，可一次多选；同名文件自动加 `-2`、`-3` 后缀，不会覆盖已有课件。
- 课件统一复制到 App 自己的 `Application Support/Courseware`，QQ 清理缓存或原文件被删除后仍可查看；可在课件库预览、分享到「文件」、删除或清空。
- 学习页顶部显示课件数量，课件库展示最近 3 个文件；点「全部」进入 QQ 导入页，里面包含完整步骤、文件选择和课件列表。
- **为什么不能直接列出 QQ 群？** 腾讯没有开放个人 QQ 群/群文件的第三方接口：网页版群管理只支持扫码登录且只管理群主/管理员群，群文件页依赖 PC QQ 的登录态，未登录无法读取。App 不做协议逆向、不绕过 QQ 登录，所以用 iOS 系统分享/文件选择这条合规路径；你仍然是在 QQ 里选中群文件，只是由系统把文件交给上电课表。

#### 学习资源

- 线上抓取已全部移除：不再有「平台导入」「抓取课程 / 抓取资源」「PDF 扫描 / PDF 资料库」入口，也不会在后台访问智慧树、学习通或中国大学 MOOC。
- 仍可点学习页右上角「+」手动添加一个资源链接，填写标题、链接、关联课程和备注；资源支持收藏、筛选、打开、编辑和删除。
- 课件统一从 QQ 群文件导入（见上一节），导入后进入本机课件库，可预览、分享和删除。

### 5. 复习路线与待办

- 输入课程和考试日期，自动均分为 4 个阶段：诊断 → 基础回顾 → 专题突破 → 模拟冲刺。
- 每个阶段生成一条可勾选的待办，显示 D-Day 倒计时和完成进度。
- 待办清单支持今天/逾期/已完成筛选，优先级、截止时间、关联课程、预计用时；可新建、编辑、勾选、删除、清除已完成。
- 复习路线与待办均为本地确定性生成，不依赖任何在线 AI 服务。

### 6. 校园邮箱

- 内置打开上海电力大学学生邮箱（网易企业邮）`https://webmail.shiep.edu.cn`，支持邮箱账号密码登录。
- 使用系统持久 Cookie，关闭 App 后仍保持登录；邮箱登录页的密码 App **不读取、不保存**（平台账号密码另存于 Keychain，见「我的」）。
- 可保存邮箱地址方便查看，可一键清除网页登录状态。
- 邮箱服务信息（IMAP/SMTP、注册入口）在页面底部。

### 7. 桌面小组件

- 提供 **课表** 和 **待办** 两种 widget，均支持 **小 / 中 / 大** 三种尺寸。
- 课表小号显示当前/下一节的起止时间，中号显示今天最多 3 门课及 `时间 · 教室`，大号显示 7 天（隐藏周末时 5 天）× 13 节整周课表，左侧每节带节号、开始与结束时间，今天有课格高亮。
- 待办小号显示今日完成环与逾期数，中号显示接下来 4 项，大号按逾期 / 今天 / 接下来分组。
- 添加方式：长按桌面空白处 → 左上角「+」→ 搜索「上电课表」→ 选择「课表」或「待办」→ 挑小/中/大尺寸。
- 点击 widget 通过 sueptimetable://timetable / sueptimetable://todo 打开对应 Tab；课表每 20 分钟、待办每 15 分钟刷新，App 内数据变更时也会立即刷新。
- 数据通过 App Group group.com.shiep.timetable 共享快照，不上传服务器。

### 8. 我的

- 姓名、学号、学期名称、开学日期、总周数、是否显示周末，修改后自动保存。
- 课程数、总学分、资源数、已完成待办统计。
- 「桌面小组件」说明卡：显示当前课程/待办数量、三种尺寸用途和添加步骤。
- 「上课提醒」卡：开关、提前时间、通知授权状态、已安排条数；拒绝权限时可跳转系统设置。
- 「平台账号与自动登录」：统一认证、智慧树、学习通、中国大学 MOOC 四个平台分别保存账号；编辑时密码留空表示沿用旧密码，不回显已保存密码；可单独删除，也可一键删除全部平台密码。
- 导出 JSON 备份（系统分享面板，不含平台密码）、恢复示例数据、清空全部数据（同时清除 Keychain 中的平台密码）。
- 教务系统、本科生院、统一身份认证快捷入口。

## 技术栈

- SwiftUI，iOS 17.0+；Swift 6 工具链、Swift 5 语言模式。
- `@MainActor ObservableObject` 单一状态容器 `AppStore`。
- `Codable` + JSON 持久化到 `Application Support/suep-timetable.json`；自定义背景存为 `custom-background.jpg`。
- QQ/文件 App 传入的课件由 `CoursewareLibrary` 复制到 `Application Support/Courseware`；`.onOpenURL` 接收 `file://`，同名文件自动加序号。
- `Config/Info.plist` 声明 PDF、Office、ZIP、视频、图片、纯文本等文档类型（Viewer / Alternate），以及 `mqq`、`mqqapi` 查询白名单，用于「用其他应用打开」和跳转 QQ。
- 平台账号密码使用 `Security.framework` 存入 Keychain（service `com.shiep.timetable.credentials`，`kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly`，不 iCloud 同步）；自动登录脚本通过 `callAsyncJavaScript` 传参，密码不拼进 JS 源码。
- `WKWebView` 负责教务导入与校园邮箱；默认 `WKWebsiteDataStore` 持久 Cookie；`WKUIDelegate` 接管新窗口、JS 弹窗，`pageZoom` + 手机版/电脑版内容模式适配手机屏幕；`CSS 注入` 修正旧教务页与统一认证页。
- `UserNotifications`：`ClassReminderManager` 按周次、星期和节次生成最多 64 条本地通知，课程或学期变化后自动重排；`QLPreviewController` 预览本地课件。
- `WidgetKit`：课表/待办两组 widget，小/中/大三种尺寸，App 与扩展通过 App Group `group.com.shiep.timetable` 共享 JSON 快照，`widgetURL` 深链回对应 Tab。
- `NWPathMonitor` + 前台恢复监听，在校园网/VPN 恢复后自动重试失败页面；已声明本地网络权限用途。
- `NetworkDiagnostics`：用 ephemeral URLSession 并行探测教务系统、学校 VPN、统一认证与公网基准，把 NSURLError 错误码翻译成中文排查建议。
- `PhotosPicker` 选择背景，无需相册权限弹窗。
- 跨平台 Web 版使用原生 HTML/CSS/JavaScript，无框架；数据存 `localStorage`。PWA 通过 `manifest.webmanifest` + `sw.js` 实现安装、独立窗口、App Shell 离线缓存与更新提示；`docs/pwa` 由 `scripts/build-pwa.sh` 生成，部署到 GitHub Pages。
- macOS 发行版使用 **Mac Catalyst** 复用同一套 SwiftUI/UIKit 代码；`MacWindowConfigurator` 设置窗口最小/最大尺寸与默认 1000×740 窗口。
- 无网络请求库、无数据库、无分析 SDK、无第三方包。

## 目录

```
SUEPTimetable/
  SUEPTimetableApp.swift       App 入口
  Models/
    Models.swift               课程、节次、资源、待办、复习路线、设置
    Themes.swift               6 套主题、玻璃卡片、主题背景
    AppStore.swift             状态、持久化、导入、统计
    SeedData.swift             首次启动示例数据
    ScheduleParser.swift       教务 HTML/JSON 与粘贴文本解析
    TimetableOCR.swift         课表截图 Vision 识别与表格还原
    SSOLoginLoader.swift       统一认证登录页预取、service 改写与 Cookie 传递
    ClassReminderManager.swift 上课前本地通知排程
    CoursewareLibrary.swift   QQ/文件 App 课件导入、本机课件库
    CredentialStore.swift     平台账号 Keychain、自动登录脚本
    NetworkDiagnostics.swift  教务/VPN/统一认证/公网连通性探测
    WidgetShared.swift        App 与 widget 共享快照、周次计算
    WidgetSync.swift          课表/待办变更后写入 App Group 并刷新 widget
  Views/
    RootTabView.swift          5 Tab 胶囊导航
    WelcomeView.swift          首次启动引导
    TimetableScreen.swift      周课表
    CourseViews.swift          课程详情 / 编辑器
    ImportViews.swift          教务/图片/粘贴导入、统一认证页与预览 + 提取 JS
    ThemeSheet.swift           主题与相册背景
    LearningScreen.swift       学习资源 / QQ 课件库
    QuickLookPreview.swift     课件 QuickLook 预览
    CoursewareImportView.swift QQ 群文件导入步骤、文件选择与课件列表
    CredentialSettingsView.swift 平台账号与自动登录设置
    StudyViews.swift           复习路线生成 / 详情
    TodoScreen.swift           待办清单 / 编辑器
    MailScreen.swift           校园邮箱
    ProfileScreen.swift        学期设置 / 数据管理 / 关于
    Components.swift           通用组件、WebView、浏览器
    MacWindowConfigurator.swift macOS 窗口尺寸适配（仅 Catalyst 编译）
    NetworkCheckView.swift     网络诊断页
    DebugPreview.swift         启动参数调试入口（仅开发用）
    DebugImportTest.swift      导入解析端到端自测页（仅开发用）
SUEPTimetableWidgets/
  Widgets.swift              课表/待办 widget（小/中/大）
  WidgetShared.swift         与主 App 相同的共享快照模型
Config/
  Info.plist                   本地网络权限、校内与学习平台域名 HTTP 例外
scripts/
  build-macos-dmg.sh           构建 universal Catalyst App 并打包 DMG
  build-pwa.sh                 把 crossplatform/web 复制到 docs/pwa（GitHub Pages）
release/
  SUEPTimetable-1.0-macOS.dmg        macOS 发行包
  SUEPTimetable-0.1-android.apk      Android APK
  SUEPTimetable-0.1-Windows-Setup.exe Windows NSIS 安装包
crossplatform/
  web/                         Android / Windows / PWA 共用的响应式 Web UI
    index.html                 页面外壳、PWA meta 与图标声明
    styles.css                 6 套主题、响应式布局、standalone 安全区
    app.js                     课表/待办/学习/复习路线/邮箱/安装引导/SW 注册
    manifest.webmanifest       PWA 清单、快捷方式、图标与截图
    sw.js                      App Shell 缓存、离线回退与后台更新
    icons/                     32/180/192/512 与 maskable 图标
    screenshots/               PWA 安装提示用的手机/桌面截图
  android/                     Android WebView 壳（Gradle）
  desktop/                     Electron 壳与 NSIS 安装脚本
docs/
  index.html                   GitHub Pages 落地页（自动跳转 /pwa/）
  pwa/                         PWA 部署副本（由 scripts/build-pwa.sh 生成）
parsercheck/
  check.swift                  解析器命令行自测
```

## 运行

1. 用 Xcode 16+ 打开 `SUEPTimetable.xcodeproj`。
2. 选择 `SUEPTimetable` target → Signing & Capabilities，选择自己的 Team，按需修改 Bundle Identifier。
3. 选择 iPhone 模拟器或真机运行。

命令行构建（模拟器）：

```bash
xcodebuild -project SUEPTimetable.xcodeproj \
  -scheme SUEPTimetable \
  -sdk iphonesimulator \
  -destination 'platform=iOS Simulator,name=iPhone 18 Pro' \
  -configuration Debug \
  -derivedDataPath ./DerivedData \
  CODE_SIGNING_ALLOWED=YES \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGN_IDENTITY='-' \
  OTHER_SWIFT_FLAGS='-Xfrontend -disable-sandbox' \
  build
```

> `-Xfrontend -disable-sandbox` 用于 macOS 26 / Xcode 27 环境下 SwiftUI `@State` 宏插件被 sandbox 拒绝的问题；在普通 Xcode 环境可去掉。
>
> 平台账号使用 Keychain，模拟器构建也需要代码签名。不要用 `CODE_SIGNING_ALLOWED=NO`，否则保存账号会报 `A required entitlement is not present`；上面的 ad-hoc 签名（Sign to Run Locally）已验证可用。真机请在 Xcode 里选择自己的 Team。

安装到已启动的模拟器：

```bash
xcrun simctl install booted ./DerivedData/Build/Products/Debug-iphonesimulator/SUEPTimetable.app
xcrun simctl launch booted com.shiep.timetable
```

### 安装到自己的 iPhone（免费 Apple ID）

不需要 99 美元开发者账号，用免费 Apple ID 就能装到自己的手机上调试；签名 7 天后过期，重新用 Xcode 运行一次即可续期。

1. 用数据线连接 iPhone 和 Mac，手机上点「信任此电脑」。
2. iPhone 打开「设置 → 隐私与安全性 → 开发者模式」，打开后重启手机（iOS 16 及以上需要）。
3. Xcode 打开「Xcode → Settings → Accounts」，点「+」登录自己的 Apple ID，选中账号后点「Manage Certificates」，确认有 **Apple Development** 证书。
4. 用 Xcode 打开 `SUEPTimetable.xcodeproj`，选中左侧 `SUEPTimetable` 工程 → TARGETS 下的 `SUEPTimetable` → **Signing & Capabilities**：
   - 勾选 **Automatically manage signing**
   - **Team** 选择自己的名字（Personal Team）
   - **Bundle Identifier** 如果提示已被占用，改成唯一的，例如 `com.你的名字.sueptimetable`
5. 在 Xcode 顶部设备菜单里选择自己的 iPhone，点运行按钮（⌘R）。第一次安装后如果打不开，去手机「设置 → 通用 → VPN 与设备管理 → 开发者 App」里信任自己的 Apple ID。
6. 打开 App 后按正常流程导入课表；平台账号/自动登录使用 Keychain，必须用签名后的 App，不能用在模拟器里 `CODE_SIGNING_ALLOWED=NO` 的包。

常见报错：

- **Signing for "SUEPTimetable" requires a development team**：第 4 步没有选 Team。
- **The request was denied by service delegate / Unable to install**：先删除手机上旧的同 Bundle ID App，再改一个唯一 Bundle ID 重装。
- **Untrusted Developer**：到「设置 → 通用 → VPN 与设备管理」信任开发者。
- **免费账号 7 天后打不开**：属正常过期，重新用 Xcode 运行一次。

> 命令行安装真机需要先有 Team 和描述文件，直接运行 `xcodebuild` 不会自动创建免费证书；第一次建议用 Xcode 图形界面跑通，之后再用命令行。

### 免费账号：先装到手机，还是先用小组件？

小组件通过 **App Group**（`group.com.shiep.timetable`）和主 App 共享课表/待办。免费 Apple ID 的 Personal Team **不支持 App Group 能力**，Xcode 自动签名会报类似 `does not include the App Groups capability`，App 装不上手机。

- **只想用免费账号装到手机**：选择 `SUEPTimetable-Free` scheme（对应 `Free` 配置），它不包含 App Group entitlement，可以正常签名安装；App 全部功能可用，但添加到桌面的 widget 拿不到主 App 数据，会显示空状态。
- **想让小组件真正显示课表/待办**：需要付费 Apple Developer Program。付费后使用 `SUEPTimetable` scheme 的 `Debug`/`Release`，并在主 App 和 `SUEPTimetableWidgets` 两个 target 的 Signing & Capabilities 里都保留 App Groups → `group.com.shiep.timetable`。
- 命令行验证 Free 配置：

  ```bash
  xcodebuild -project SUEPTimetable.xcodeproj \
    -scheme SUEPTimetable-Free \
    -configuration Free \
    -sdk iphonesimulator \
    -destination 'platform=iOS Simulator,name=iPhone 18 Pro' \
    -derivedDataPath ./DerivedDataFree \
    CODE_SIGNING_ALLOWED=YES CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY='-' \
    OTHER_SWIFT_FLAGS='-Xfrontend -disable-sandbox' build
  ```

## PWA 网页版（可安装 / 离线）

地址：**[yanyu0330.github.io/suep-timetable-app/pwa](https://yanyu0330.github.io/suep-timetable-app/pwa/)**。不需要应用商店，也不会上传课表数据；首次打开后浏览器会缓存页面，断网仍能看已缓存的课表与待办。

| 平台 | 安装方式 |
| --- | --- |
| iPhone / iPad | **必须用 Safari** 打开链接 → 底部「分享」→「添加到主屏幕」→ 添加。微信、Chrome 等内置浏览器不能直接添加，可先复制链接到 Safari。 |
| Android | Chrome / Edge 打开 → 右上角菜单 →「安装应用」或「添加到主屏幕」。 |
| Windows / macOS | Chrome / Edge 打开 → 地址栏右侧的安装图标，或菜单 →「安装上电课表 / 安装应用」。 |

安装后以独立窗口运行，不受浏览器地址栏干扰；桌面图标与启动页使用上电课表图标。页面内「我的」也有「安装到桌面」卡片和分平台步骤。

- 离线范围：只保证已缓存的 App Shell（课表页面、样式、脚本、图标）。课表/待办/学习资源/复习路线数据保存在浏览器 `localStorage`，不经过服务器。
- 数据备份：清除浏览器网站数据或卸载 PWA 会删除本地数据。建议在「我的 → 数据」里导出 JSON 备份。
- 与 iOS 版的差异：PWA 复用 Android / Windows 的共享 Web 核心，**没有**教务系统网页登录、课表图片 OCR、QQ 群文件导入、Keychain 自动登录、桌面小组件和上课本地通知；导入目前使用「粘贴文本」。邮箱按钮打开网页版邮箱。
- 主题、相册背景、周课表、今日课程、课程编辑、周次/单双周、待办、学习资源、复习路线、JSON 导入导出均可使用。

本地预览与部署：

```bash
# 本地预览（http://127.0.0.1:8765）
cd crossplatform/web
python3 -m http.server 8765

# 更新 GitHub Pages 的部署副本
./scripts/build-pwa.sh
```

GitHub Pages 设置为 **Source: Deploy from a branch → main → /docs**。`docs/index.html` 会自动跳到 `docs/pwa/`；`docs/pwa/` 是 `crossplatform/web/` 的完整副本，包含 `manifest.webmanifest`、`sw.js`、图标和截图。

> Service Worker 需要 HTTPS 或 localhost；直接双击 `index.html`（`file://`）不会注册离线缓存，但页面功能仍可使用。

## macOS 版（DMG）

发行包在 [`release/SUEPTimetable-1.0-macOS.dmg`](release/SUEPTimetable-1.0-macOS.dmg)（3.8 MB），直接从 DMG 把「上电课表.app」拖进 Applications 即可。

- 系统要求：macOS 14 或更高；同时包含 Apple Silicon 与 Intel（universal）。
- 首次打开：如果提示「无法验证开发者」，在 Finder 里右键 App → 打开；仍被拦截时执行：

  ```bash
  xattr -dr com.apple.quarantine /Applications/上电课表.app
  ```

- 校验：SHA256 `8e6c3015d1ae2de89f0bf87488add77fa2c970ab9c75562fbf3cb2fcb1373ea0`。
- 这是 **Mac Catalyst** 版本，复用 iOS 代码，因此界面是 iPad 布局、字号偏小，**不包含 macOS 桌面小组件**；课表/待办/学习/邮箱/账号/导入等主功能都可用，数据与 iPhone 不互通。
- DMG 内的 App 使用 ad-hoc 签名，未经过 Apple 公证；公开分发正式版应使用付费开发者账号签名并 notarize。

重新打包 DMG（脚本会在 `/tmp` 复制一份源码，移除 widget 与 App Group entitlement，再做 ad-hoc 签名，避免 Catalyst 构建时报证书错误）：

```bash
./scripts/build-macos-dmg.sh
```

输出会覆盖 `release/SUEPTimetable-1.0-macOS.dmg`，并打印 SHA256。

## 跨平台版（Android / Windows / PWA）

iOS 版是完整原生实现；Android、Windows 与 PWA 共用同一套响应式 Web UI，分别用原生 WebView、Electron 与 Service Worker 承载，属于 **v0.1 核心版**，不是 iOS 功能的完全对等移植。

| 功能 | iOS | Android / Windows / PWA |
| --- | --- | --- |
| 周课表、今日课程、课程编辑、周次/单双周 | ✅ | ✅ |
| 粘贴文本导入 | ✅ | ✅ |
| 教务系统网页登录、图片 OCR、QQ 群文件导入 | ✅ | ❌ |
| 6 套主题、相册自定义背景 | ✅ | ✅（相册选图） |
| 学习资源链接、复习路线、待办、邮箱、数据导出 | ✅ | ✅ |
| 上课自动通知、桌面小组件、Keychain 自动登录 | ✅ | ❌ |

### Android APK

- 文件：[`release/SUEPTimetable-0.1-android.apk`](release/SUEPTimetable-0.1-android.apk)，约 118 KB，debug 签名。
- 要求：Android 7.0（API 24）及以上；targetSdk 35。
- 安装：传到手机后点开，允许「安装未知来源应用」；部分手机会提示「未经 Play 保护扫描」，选择仍要安装。
- 已在 Android 15（API 35）arm64 模拟器安装并验证：课表、学习、待办、我的四个页面正常切换，底部导航与横向课表滚动可用。
- 校验：SHA256 `1ffad90f661f047adcb4d35a1e1e11753646f33803876f264fe5a0099769e8a4`。
- 这是 debug 包，未上架 Google Play；正式分发应使用 release keystore 重新签名。

重新构建（JDK 17 + Android SDK 35）：

```bash
cd crossplatform/android
JAVA_HOME=/path/to/jdk-17 \
ANDROID_SDK_ROOT=/path/to/android-sdk \
GRADLE_USER_HOME=/path/to/gradle-home \
/path/to/gradle-8.7/bin/gradle --no-daemon assembleDebug
```

产物在 `app/build/outputs/apk/debug/app-debug.apk`。共享网页在 `crossplatform/web/`，Gradle 通过 `assets.srcDirs` 直接打包，不需要复制。

### Windows 安装包

- 文件：[`release/SUEPTimetable-0.1-Windows-Setup.exe`](release/SUEPTimetable-0.1-Windows-Setup.exe)，约 79 MB，NSIS 安装包（Windows 10/11 x64）。
- 安装：双击后按向导安装到当前用户目录（默认 `%LOCALAPPDATA%\Programs\上电课表`），会创建桌面和开始菜单快捷方式，可在「应用和功能」卸载。
- 未签名、未公证：Windows SmartScreen 可能提示「已保护你的电脑」，点「更多信息」→「仍要运行」。正式分发应购买代码签名证书。
- 校验：SHA256 `8a78b0e033b4e09d12876d72e700c537624b75e21e7adbd25933c546bffc9639`。
- **未在真实 Windows 机器上运行过**：当前只在 macOS 上编译 NSIS、校验 PE 结构，并用同一份 Electron `resources/app` 在 macOS 启动验证页面；正式发布前应在 Windows 10/11 实机安装测试。

重新构建：

```bash
# 1. 准备 Electron Windows 运行时，放到 release/windows/上电课表/
# 2. 把 crossplatform/desktop 的 main.js/preload.js/package.json 和 crossplatform/web 放进 resources/app/
# 3. 生成安装包
cd crossplatform/desktop
/path/to/nsis/makensis installer.nsi
```

安装包输出到 `release/SUEPTimetable-0.1-Windows-Setup.exe`。

### PWA / 直接运行 Web 版

PWA 的安装步骤、离线说明与部署方式见上面的 [PWA 网页版](#pwa-网页版可安装--离线)。`crossplatform/web/index.html` 也可以直接用浏览器打开，或放到任意静态服务器；数据保存在浏览器 `localStorage`，不上传。

## TestFlight 发布

TestFlight **不能使用免费 Personal Team 上传**。当前 Mac 上登录的是「贝妮 张 (Personal Team)」，Team ID 为 `ZJ2J83SU6H`，只能装到本机调试；要发布 TestFlight，需要先加入 Apple Developer Program（99 美元/年，个人或组织均可）。

1. 用同一个 Apple ID 在 [developer.apple.com/programs](https://developer.apple.com/programs/) 注册付费计划，等待审核通过。
2. Xcode → Settings → Accounts 选择付费 Team；TARGETS → Signing & Capabilities → Team 改成付费 Team，Bundle Identifier 改成唯一值（例如 `com.zhangbeini.sueptimetable`），让 Xcode 自动生成 App Store 分发描述文件。
3. App Store Connect → My Apps → + → New App，选择对应 Bundle ID，填写名称、SKU、隐私政策 URL、支持 URL。
4. Xcode 顶部选择 **Any iOS Device** → Product → Archive；Organizer → Distribute App → App Store Connect → Upload。
5. App Store Connect → TestFlight → Internal Testing，添加测试员；内部测试最多 100 人，通常不需要 Beta 审核。
6. 外部测试需要 Beta App Review，最多 10,000 人，需要公开链接、隐私政策、测试说明。
7. 构建处理完成后才能安装；TestFlight 构建 90 天过期，过期前重新上传。

上传前配置已处理：`Config/Info.plist` 设置了 `ITSAppUsesNonExemptEncryption=false`；新增 `SUEPTimetable/PrivacyInfo.xcprivacy` 声明文件时间戳与磁盘空间 API 用途；版本为 1.0（build 1）。正式提交前仍需补隐私政策页面、App Store 截图、审核备注，并确认使用学校名称/教务系统已获得授权。

## 自测

- 构建：`** BUILD SUCCEEDED **`（iPhone 18 Pro 模拟器，iOS 27.2 SDK，Swift 6.4.2）；加入 Mac 窗口适配后重新构建并启动 iOS 版验证，课表显示正常。
- macOS：`scripts/build-macos-dmg.sh` 构建 universal Catalyst App（x86_64 + arm64），`hdiutil verify` 校验 VALID；从挂载的 DMG 直接启动「上电课表」，课表/学习页正常，截图 `docs/screenshots/mac-timetable.png`。
- PWA（`crossplatform/web`，127.0.0.1:8765）：Chromium `Page.getAppManifest` errors 为空、`Page.getInstallabilityErrors` 为空；Service Worker 缓存键 `suep-timetable-pwa-v1` 包含首页、样式、脚本、manifest、5 个图标；`?tab=timetable|todo|study` 能直接打开对应页面并同步 URL；CDP 断网后 `reload()` 仍显示课表（`controlled:true`）。
- PWA 部署路径（`docs/pwa`，127.0.0.1:8766/pwa/）：controller 为 `/pwa/sw.js`，缓存条目全部在 `/pwa/` 下，manifest 无错误、安装资格检查通过；断网刷新仍可打开；访问 `/` 会自动跳到 `/pwa/`。
- 公开 GitHub Pages（`https://yanyu0330.github.io/suep-timetable-app/pwa/`）：HTTP 200；controller 为同目录 `sw.js`，manifest 与 `sw.js` MIME 正确（`application/manifest+json`、`application/javascript`）；`Page.getInstallabilityErrors` 为空；CDP 断网刷新后仍显示课表（`controlled:true`）。
- 5 个 Tab、6 套主题、课程详情/编辑、导入预览、复习路线、邮箱登录页均已截图验证。
- 课表图片识别在 iPhone 18 Pro 模拟器验证：真实课表截图 OCR 得到 85 行文字、7 个星期表头、6 门次课程（高等数学 A(1)/贺君燕/3-18 周、大学英语B听说/付宁、绿色电网与低碳系统/李晓露 等）；合成表格测试能正确还原跨节课程与教师/教室，识别不准的课程可展开文字手动修正。
- 统一认证登录页在 iPhone 18 Pro 模拟器验证：直接用原始 URL 时 WKWebView 日志显示预连接 `jw.shiep.edu.cn:80` 卡住，约 40 秒后 `-1001`；改用 `SSOLoginLoader` 预取 HTML 后登录表单能立即显示。入口一按钮改为发 `ssoLogin` 消息，原生收到后载入预取表单；WKWebView 自动点击测试返回 `COUNT 1`，截图 `shot-sso-native.png` 显示统一身份认证登录表单。用测试账号 POST 验证：服务端返回「您提供的用户名或者密码有误」，没有出现「应用未注册」，说明隐藏 `service` 的登录提交参数被 CAS 接受。
- 导入端到端测试页用模拟金智 EAMS 表格（含 rowspan、同一单元格两门课、时间段）验证：4 个原始课程格解析出 5 门次课程，节次、周次、教师、教室全部正确。
- 真实 EAMS 课表片段（33 个 `TaskActivity`，7×13 网格）验证：解析出 16 门次课程；顶部页面直连与 `main` iframe 两种结构都能识别，课程名/教师/教室/周次全部正确。
- App 内 `-preview importTest` 用「顶层框架页 + `main` iframe + `table0.activities`」模拟真实 EAMS，在 WKWebView 中跑完整提取 JS：3 个活动解析出 2 门次课程，周四第 10-11 节自动合并，教师、教室、3-18 周全部正确。
- 解析器单元测试：`parsercheck/check.swift`，覆盖带标签/不带标签、单双周、逗号周次、课程名含「场/实验」等场景。
- 课表时间列在 iPhone 18 Pro 模拟器验证：13 节每节都显示节号、开始时间和结束时间，课程块额外显示起止时间与周次，截图 `shot-time-final2.png`。
- 小组件大号在一周网格左侧显示每节的节号、开始与结束时间，中号每行显示 `timeText · 教室`，小号显示当前/下一节的起止时间。
- 上课提醒在 iPhone 18 Pro 模拟器验证：首次启动会弹出系统通知授权，授权后按 1...总周数 × 课程生成最多 64 条本地通知；「我的」页显示开关、提前时间、授权状态和待安排数量，截图 `shot-reminder-final.png`。
- 线上抓取入口已删除，grep 确认无 `LearningImportView`、`LearningScraper`、`PDFLibrary`、`PDFScanner`、`PDFLink`、`pdfClickJS` 残留。
- 自动登录脚本在 macOS WKWebView mock 登录页验证：账号/密码均写入表单、登录按钮被点击；带验证码的页面能识别 `needsCaptcha=1` 且不自动提交。
- Keychain 在 iPhone 18 Pro 模拟器（ad-hoc 签名）验证：保存后能读回账号与密码，`deleteAll()` 后读不到；`-preview credentials / credentialEditor` 页面已截图检查。
- QQ 课件导入在 iPhone 18 Pro 模拟器验证：同一 PDF 连续导入两次，`CoursewareLibrary` 生成 `第一章 函数与极限 课件.pdf` 和 `...-2.pdf` 两个文件，课件库数量、总大小、导入时间正常；`-preview coursewareImport` 截图验证步骤、文件选择、课件列表和清空入口。
- 「学习空间」截图验证 QQ 导入卡、课件库最近 3 个文件和资源列表；界面不再有平台导入或 PDF 资料库入口。
- 网络诊断在 iPhone 18 Pro 模拟器验证：4 个端点并行检测，教务系统返回 `-1001` 超时，学校 VPN 门户、统一身份认证、公网基准均 HTTP 200；页面显示「3 / 4 通过」、错误域/错误码和排查建议，截图 `shot-network-check4.png`。
- 小组件扩展已嵌入主 App：`SUEPTimetable.app/PlugIns/SUEPTimetableWidgets.appex`，`NSExtensionPointIdentifier=com.apple.widgetkit-extension`；App Group 容器里能看到约 3.9 KB 的课表/待办 JSON 快照，说明主 App 写入正常；`系统Small/Medium/Large` 的布局已通过编译，但模拟器无 GUI，未在桌面实际添加 widget 做点击验证。
- `Free` 配置（无 App Group）构建并安装成功，用于免费 Apple ID 真机；`SUEPTimetable` 配置保留 App Group，用于付费账号/完整小组件。

运行解析器测试：

```bash
swiftc -module-cache-path ./ModuleCache \
  SUEPTimetable/Models/Models.swift \
  SUEPTimetable/Models/ScheduleParser.swift \
  parsercheck/check.swift -o /tmp/parser_check
/tmp/parser_check
```

开发用启动参数：

```bash
xcrun simctl launch booted com.shiep.timetable -skipWelcome -tab learning
xcrun simctl launch booted com.shiep.timetable -skipWelcome -theme midnight
xcrun simctl launch booted com.shiep.timetable -skipWelcome -preview importTest
xcrun simctl launch booted com.shiep.timetable -skipWelcome -preview learningImport
xcrun simctl launch booted com.shiep.timetable -skipWelcome -preview pdfLibrary
xcrun simctl launch booted com.shiep.timetable -skipWelcome -preview coursewareImport
xcrun simctl launch booted com.shiep.timetable -skipWelcome -preview coursePicker
xcrun simctl launch booted com.shiep.timetable -skipWelcome -preview resourcePicker
xcrun simctl launch booted com.shiep.timetable -skipWelcome -preview networkCheck
xcrun simctl launch booted com.shiep.timetable -skipWelcome -preview credentials
xcrun simctl launch booted com.shiep.timetable -skipWelcome -preview credentialEditor
```

## 隐私

- 课程、资源、待办、学期设置只写入本机沙盒，不上传服务器。
- QQ 群文件导入只接收系统交给 App 的文件副本，不读取 QQ 登录态、不保存 QQ 密码；课件只存在本机 `Application Support/Courseware`，不会上传。
- 平台账号密码只有在用户主动填写并保存后，才写入 iOS Keychain；使用 `kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly`，仅本机可用，不 iCloud 同步，不写入课表 JSON，也不随 JSON 备份导出。
- 自动登录只把已保存的账号密码填入当前登录页并尝试点登录，不读取、不上传页面内容；密码不拼进 `evaluateJavaScript` 源码，而是通过 `callAsyncJavaScript` 参数传入。
- 设置页不回显已保存密码；编辑时留空表示沿用旧密码。删除平台账号或「清空全部数据」会删除对应 Keychain 条目。卸载 App 不会自动删除 Keychain，需要先在设置里删除。
- 邮箱页面仍使用网页版登录，App 不保存邮箱密码；只有用户单独保存的学校统一认证账号会在 `jw.shiep.edu.cn` / `ids.shiep.edu.cn` 登录页自动填充（不会匹配 `mail.shiep.edu.cn`）。
- 自定义背景只保存在本机。
- PWA 的课表、待办、资源与背景保存在浏览器 `localStorage`，不上传；Service Worker 只缓存 App 自身的静态文件，不接入第三方统计或广告脚本。
- 导出备份由用户主动通过系统分享面板处理，不包含平台密码。

## 校园网打开超时怎么排查

App 内的教务/邮箱页面使用系统 `WKWebView`，网络出口和 Safari 相同，但它是独立的 Cookie/缓存容器，也不会在 Wi-Fi/VPN 切换后自动重试。常见原因和对策：

1. **校内地址需要「本地网络」权限**：如果校园网 DNS 把 `jw.shiep.edu.cn` 解析到 `10.x`/`192.168.x` 内网地址，iOS 会要求 App 获得本地网络权限。首次访问请允许；若已拒绝，到「设置 → 隐私与安全性 → 本地网络」重新打开「上电课表」。Safari 是系统 App，不受这个限制。
2. **Safari 只是打开了缓存页**：Safari 可能直接显示上次缓存的教务页面，而 App 的全新 WebView 需要真实联网。以 Safari 能否完成一次登录/刷新为准。
3. **网络切换后没有重试**：先连校园网/VPN，再回到 App 点「重新加载」。当前版本已监听网络状态，网络恢复后会对超时/断网类错误自动重试一次。
4. **Cookie 不共享**：在 Safari 登录过，不等于 App 内已登录；App 使用自己的网页数据，需要在内置页面再登录一次。
5. **模拟器走 Mac 的网络**：如果 Mac 上的 VPN/代理只对浏览器生效，模拟器里的 App 可能仍然超时；这种情况请用真机，或把 VPN 设为全局路由。

## 已知限制

- 教务系统页面结构由学校维护，若改版导致表格无法识别，可先用粘贴导入；诊断信息会显示识别到的表格数量和课程格数量。统一认证登录页现在能直接显示，但登录成功后学校会回跳 `http://jw.shiep.edu.cn/...`，校外仍需校园网或学校 VPN 才能完成课表加载。
- 课表图片识别依赖本机 Vision：小字、彩色背景、手写、截图缩放或反光可能导致漏识别/误识别（例如 `C` 被读成 `IC`），跨多节的课程块也可能多算 1 节；导入预览里请核对，识别不准时可展开文字手动修正。
- 腾讯没有开放个人 QQ 群/群文件接口，App **不能直接枚举你的 QQ 群**，也不能在 App 内浏览群文件；需要在 QQ 里选中文件，用「用其他应用打开」交给上电课表，或先保存到「文件」App 再选择。
- 在线抓取课程资源、PDF 自动下载和 PDF 资料库已移除；需要课件时请从 QQ 群文件导入，或手动添加资源链接。
- 自动提醒依赖 iOS 通知权限：用户拒绝后不会再排程，可在「我的 → 上课提醒 → 去系统设置开启」恢复；系统最多保留 64 条待发通知，超出部分不会排入。
- 自动登录依赖平台当前登录页结构，平台改版、换域名、验证码、滑块、短信或学校二次验证都可能让它停下；已保存的账号不会因此丢失，可手动完成登录。
- 邮箱使用网页版，因此首次登录仍需在网页表单输入账号密码；不提供系统「邮件」App 的 IMAP 后台收信。
- TestFlight/App Store 需要付费 Apple Developer Program；当前工程使用免费 Personal Team，只能真机调试。上传前的加密声明和 PrivacyInfo.xcprivacy 已补，仍需隐私政策、审核截图和学校授权材料。
- 桌面小组件依赖 App Group，免费 Personal Team 不支持该能力：请用 `SUEPTimetable-Free` scheme 装到手机（小组件会显示空数据），或升级付费账号后使用 `SUEPTimetable` scheme 获得完整 widget 数据。
- macOS 版是 Mac Catalyst：界面为 iPad 布局、字号偏小，不支持桌面小组件，数据与 iPhone 分开存储；DMG 使用 ad-hoc 签名、未公证，首次打开需右键 → 打开或移除 quarantine 属性。公开分发应使用付费开发者账号签名并 notarize。
- 示例课程为演示数据，首次启动后可在「我的 → 清空全部数据」后导入自己的课表。
- Android / Windows / PWA 为 v0.1 核心版，共用 Web UI：没有教务网页自动登录、图片 OCR、QQ 群文件导入、上课通知、桌面小组件和 Keychain 自动登录；导入使用粘贴文本。
- PWA 需要 HTTPS 或 localhost 才能注册 Service Worker；iPhone/iPad 必须用 Safari「添加到主屏幕」，微信/Chrome 内置浏览器不行。数据在浏览器 `localStorage`，清除网站数据或卸载 PWA 会丢失，请先导出 JSON；离线只保证已缓存的 App Shell，首次打开仍需联网。
- Windows 安装包未签名、未在真实 Windows 机器上运行过，只校验了 NSIS/PE 结构并验证了同一份 Electron 资源；首次运行可能触发 SmartScreen。Android 为 debug 签名，未上架应用商店。

## 截图

| PWA 手机（课表） | PWA 桌面（学习） | PWA 安装引导（iOS） |
| --- | --- | --- |
| ![](docs/pwa/screenshots/timetable-mobile.png) | ![](docs/pwa/screenshots/study-desktop.png) | ![](docs/pwa/screenshots/ios-install-help.png) |

| Android 版（课表） | Android 版（学习） | Windows 版（Electron） |
| --- | --- | --- |
| ![](docs/screenshots/android-timetable.png) | ![](docs/screenshots/android-study.png) | ![](docs/screenshots/windows-electron.png) |

| macOS 版（Catalyst） |
| --- |
| ![](docs/screenshots/mac-timetable.png) |

| 课表（浅色） | 课表（夜航） | 主题 |
| --- | --- | --- |
| ![](docs/screenshots/shot-timetable-light.png) | ![](docs/screenshots/shot-timetable-dark.png) | ![](docs/screenshots/shot-theme.png) |

| QQ 群文件导入 | 学习空间（QQ 课件） |
| --- | --- |
| ![](docs/screenshots/shot-qq-import-list.png) | ![](docs/screenshots/shot-learning-clean-final.png) |

| 教务入口（统一认证按钮） | 统一认证登录表单 |
| --- | --- |
| ![](docs/screenshots/shot-sso-entry-final.png) | ![](docs/screenshots/shot-sso-native.png) |

| 内置教务浏览器（加载慢提示） | 课表图片识别 |
| --- | --- |
| ![](docs/screenshots/shot-import-browser-final.png) | ![](docs/screenshots/shot-import-image-final.png) |

| 课表时间列 | 上课提醒 |
| --- | --- |
| ![](docs/screenshots/shot-time-final2.png) | ![](docs/screenshots/shot-reminder-final.png) |

| 平台账号与自动登录 | 添加平台账号 |
| --- | --- |
| ![](docs/screenshots/shot-credentials-final.png) | ![](docs/screenshots/shot-credential-editor.png) |

| 网络诊断 | 桌面小组件说明 |
| --- | --- |
| ![](docs/screenshots/shot-network-check4.png) | ![](docs/screenshots/shot-reminder-final.png) |

| 学习空间 | 待办 | 复习路线 |
| --- | --- | --- |
| ![](docs/screenshots/shot-learning-clean-final.png) | ![](docs/screenshots/shot-todo.png) | ![](docs/screenshots/shot-plan.png) |

| 课程详情 | 编辑课程 | 校园邮箱 |
| --- | --- | --- |
| ![](docs/screenshots/shot-course.png) | ![](docs/screenshots/shot-editor.png) | ![](docs/screenshots/shot-mailbrowser3.png) |

---

版本 1.0 · 2026-11-28
