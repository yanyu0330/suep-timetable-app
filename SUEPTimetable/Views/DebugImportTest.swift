import SwiftUI
import WebKit

/// 用一张模拟的金智 EAMS 课表页面，端到端验证 extractionJS 与解析器。
struct DebugImportTestView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var status = "正在加载测试页面…"
    @State private var raw = ""
    @State private var courses: [ParsedCourse] = []

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text(status)
                        .font(.headline)
                    ForEach(courses) { course in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(course.name).font(.subheadline.weight(.semibold))
                            Text("\(course.weekdayName) \(course.periodText) · \(course.weeksText)")
                                .font(.caption)
                            Text("教师：\(course.teacher)　教室：\(course.classroom)")
                                .font(.caption)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(10)
                        .background(Color.gray.opacity(0.12), in: RoundedRectangle(cornerRadius: 10))
                    }
                    Text("原始返回")
                        .font(.caption.weight(.semibold))
                    Text(raw)
                        .font(.system(size: 10, design: .monospaced))
                        .textSelection(.enabled)
                }
                .padding()
            }
            .navigationTitle("导入解析测试")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("关闭") { dismiss() }
                }
            }
            .background {
                ImportTestWebView { json in
                    raw = json
                    let result = TimetableParser.parseEAMSPayload(json, totalWeeks: 20)
                    courses = result.courses
                    status = "\(result.message)（原始格 \(result.rawCellCount)）"
                    if let debug = result.debug, !debug.isEmpty {
                        status += "\n\(debug)"
                    }
                }
                .frame(width: 1, height: 1)
                .opacity(0.02)
            }
        }
    }
}

private struct ImportTestWebView: UIViewRepresentable {
    let onFinish: (String) -> Void

    func makeCoordinator() -> Coordinator { Coordinator(onFinish: onFinish) }

    func makeUIView(context: Context) -> WKWebView {
        let webView = WKWebView(frame: .zero)
        webView.navigationDelegate = context.coordinator
        webView.loadHTMLString(Self.eamsSampleHTML, baseURL: URL(string: "https://jw.shiep.edu.cn/eams/index.action"))
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {}

    final class Coordinator: NSObject, WKNavigationDelegate {
        let onFinish: (String) -> Void
        init(onFinish: @escaping (String) -> Void) { self.onFinish = onFinish }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            webView.evaluateJavaScript(EAMSImportView.extractionJS) { value, error in
                if let error {
                    self.onFinish("{\"ok\":false,\"message\":\"\(error.localizedDescription)\"}")
                } else {
                    self.onFinish((value as? String) ?? "null")
                }
            }
        }

        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
            onFinish("{\"ok\":false,\"message\":\"\(error.localizedDescription)\"}")
        }
    }

    private static let sampleHTML = #"""
    <!DOCTYPE html>
    <html><head><meta charset="utf-8"><title>我的课程表</title>
    <style>td{border:1px solid #ccc;padding:4px;vertical-align:top}</style></head>
    <body>
    <div class="nav">首页 | 我的课程表 | 选课</div>
    <table id="manualArrangeCourseTable" class="course-table">
      <tr><th>节次</th><th>星期一</th><th>星期二</th><th>星期三</th><th>星期四</th><th>星期五</th><th>星期六</th><th>星期日</th></tr>
      <tr>
        <td>1<br>08:20-09:05</td>
        <td rowspan="2">高等数学 A(上)<br>周一第1,2节{第1-16周}<br>张明<br>一教 A101</td>
        <td></td><td></td><td></td><td></td><td></td><td></td>
      </tr>
      <tr><td>2<br>09:10-09:55</td><td></td><td></td><td></td><td></td><td></td><td></td></tr>
      <tr>
        <td>3<br>10:10-10:55</td>
        <td></td>
        <td rowspan="2">大学物理<br>周二第3,4节{第3-16周}<br>刘洋<br>一教 A203<br><br>大学物理实验<br>周二第3,4节{第5-8周}<br>刘洋<br>实验楼 C305</td>
        <td></td>
        <td rowspan="2">电路原理<br>周四第3,4节{第1-8周,10-16周}<br>王强<br>实验楼 C305</td>
        <td></td><td></td><td></td>
      </tr>
      <tr><td>4<br>11:00-11:45</td><td></td><td></td><td></td><td></td><td></td></tr>
      <tr>
        <td>5<br>11:50-12:30</td>
        <td></td><td></td><td></td>
        <td>体育(三)<br>周四第5节{第1-16周}<br>孙浩<br>风雨操场</td>
        <td></td><td></td><td></td>
      </tr>
    </table>
    </body></html>
    """#

    /// 模拟真实 EAMS：顶层是框架页，课表在名为 main 的 iframe 里，
    /// 由 `table0.activities` 提供课程、教师、教室和周次位串。
    private static let eamsSampleHTML = #"""
    <!DOCTYPE html>
    <html><head><meta charset="utf-8"><title>我的课表</title></head>
    <body>
    <iframe name="main" style="width:1px;height:1px"></iframe>
    <script>
    (function () {
      var frame = window.frames[0];
      var doc = frame.document;
      doc.open();
      doc.write('<!DOCTYPE html><html><body></body></html>');
      doc.close();
      frame.unitCount = 13;
      var activities = [];
      for (var i = 0; i < 91; i++) activities.push([]);
      function bits(a, b) {
        var s = '';
        for (var i = 0; i < 53; i++) s += (i >= a && i <= b) ? '1' : '0';
        return s;
      }
      function add(dayIndex, periodIndex, name, teacher, room, weeks) {
        activities[dayIndex * 13 + periodIndex].push({
          courseName: name,
          teacherName: teacher,
          roomName: room,
          vaildWeeks: weeks
        });
      }
      add(0, 2, '高等数学A(1)', '贺君燕', '(临港)三教411', bits(3, 18));
      add(3, 9, '大学英语B听说', '付宁', '(临港)三教208', bits(3, 18));
      add(3, 10, '大学英语B听说', '付宁', '(临港)三教208', bits(3, 18));
      frame.table0 = { activities: activities };
    })();
    </script>
    </body></html>
    """#
}
