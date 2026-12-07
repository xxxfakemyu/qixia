import SwiftUI
import WebKit

final class WebController: ObservableObject {
    weak var webView: WKWebView?

    @Published var isLoading = true
    @Published var progress: Double = 0
    @Published var errorText: String?
    @Published var diagnostics: String?

    private var observations: [NSKeyValueObservation] = []

    func attach(_ wv: WKWebView) {
        webView = wv
        observations = [
            wv.observe(\.estimatedProgress, options: [.new]) { [weak self] view, _ in
                DispatchQueue.main.async {
                    self?.progress = view.estimatedProgress
                    if view.estimatedProgress >= 1.0 {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                            self?.checkPage()
                        }
                    }
                }
            }
        ]
    }

    func reload() {
        errorText = nil
        isLoading = true
        progress = 0
        webView?.reload()
    }

    func loadSignIn() {
        errorText = nil
        isLoading = true
        progress = 0
        if let url = URL(string: "https://chat.deepseek.com/sign_in") {
            webView?.load(URLRequest(url: url))
        }
    }

    func run(_ js: String, completion: ((Any?) -> Void)? = nil) {
        DispatchQueue.main.async {
            self.webView?.evaluateJavaScript(js) { result, _ in
                completion?(result)
            }
        }
    }

    func injectBase() {
        run(Injected.script)
    }

    func applyTheme(dark: Bool, scale: Double) {
        run("window.qixia && window.qixia.theme(\(dark ? "true" : "false"), \(scale));")
    }

    func fill(_ text: String) {
        let payload = Injected.jsString(text)
        run("window.qixia && window.qixia.fill(\(payload));")
    }

    func send() {
        run("window.qixia && window.qixia.send();")
    }

    func fillAndSend(_ text: String, delay: Double = 0.7) {
        fill(text)
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
            self.send()
        }
    }

    func checkPage() {
        run("window.qixia ? window.qixia.status() : 'no-qixia'") { result in
            DispatchQueue.main.async {
                self.isLoading = false
                guard let status = result as? String else { return }
                if status.contains("blank") || status == "no-qixia" {
                    self.run("window.qixia ? window.qixia.diagSummary() : '注入失败：网页里没有 qixia 对象'") { summary in
                        DispatchQueue.main.async {
                            let detail = (summary as? String) ?? "无"
                            self.errorText = "网页是空的。\n\(detail)"
                        }
                    }
                }
            }
        }
    }

    func makeDiagnostics() {
        run("window.qixia ? window.qixia.diag() : 'no-qixia'") { result in
            DispatchQueue.main.async {
                var parts: [String] = []
                parts.append("URL: \(self.webView?.url?.absoluteString ?? "nil")")
                parts.append("进度: \(Int(self.progress * 100))%")
                if let err = self.errorText { parts.append("错误: \(err)") }
                if let s = result as? String { parts.append(s) }
                self.diagnostics = parts.joined(separator: "\n")
            }
        }
    }
}

struct RootView: View {
    @StateObject private var store = CardStore()
    @StateObject private var web = WebController()
    @State private var showSettings = false
    @State private var showDiag = false
    @AppStorage("qx.fontScale") private var fontScale: Double = 1.0
    @State private var toast: String?

    private var card: PersonaCard { store.current }

    var body: some View {
        ZStack(alignment: .top) {
            Color(hex: 0xEFE7DE).ignoresSafeArea()

            VStack(spacing: 0) {
                header
                ZStack {
                    WebView(controller: web)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(Color(hex: 0xEFE7DE))

                    if web.isLoading {
                        VStack(spacing: 10) {
                            ProgressView()
                            Text("正在加载网页 \(Int(web.progress * 100))%")
                                .font(.system(size: 12))
                                .foregroundColor(.secondary)
                        }
                        .padding(18)
                        .background(RoundedRectangle(cornerRadius: 12).fill(Color.white.opacity(0.92)))
                    }

                    if let err = web.errorText {
                        VStack(spacing: 12) {
                            Image(systemName: "exclamationmark.triangle")
                                .font(.system(size: 26))
                                .foregroundColor(Color(hex: 0xB8860B))
                            Text(err)
                                .font(.system(size: 13))
                                .multilineTextAlignment(.center)
                                .foregroundColor(.primary)
                            Button("试一下登录页") { web.loadSignIn() }
                                .font(.system(size: 12))
                                .foregroundColor(Color(hex: 0x008069))
                            HStack(spacing: 10) {
                                Button("重试") { web.reload() }
                                    .buttonStyle(.bordered)
                                Button("诊断") {
                                    web.makeDiagnostics()
                                    showDiag = true
                                }
                                .buttonStyle(.borderedProminent)
                                .tint(Color(hex: 0x008069))
                            }
                        }
                        .padding(18)
                        .background(RoundedRectangle(cornerRadius: 14).fill(Color.white))
                        .padding(30)
                    }
                }
            }

            if let toast = toast {
                Text(toast)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(Capsule().fill(Color.black.opacity(0.72)))
                    .padding(.top, 4)
                    .transition(.opacity)
            }
        }
        .preferredColorScheme(.light)
        .sheet(isPresented: $showSettings) {
            SettingsView(store: store, web: web, fontScale: $fontScale, showToast: showToast, showDiag: $showDiag)
        }
        .sheet(isPresented: $showDiag) {
            NavigationView {
                ScrollView {
                    Text(web.diagnostics ?? "还没取到诊断信息")
                        .font(.system(size: 12, design: .monospaced))
                        .padding()
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .navigationBarTitle("诊断", displayMode: .inline)
                .navigationBarItems(trailing: Button("完成") { showDiag = false })
            }
        }
    }

    private var header: some View {
        HStack(spacing: 10) {
            ZStack {
                Circle()
                    .fill(Color.white.opacity(0.22))
                    .frame(width: 36, height: 36)
                Text(String(card.name.prefix(1)))
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.white)
            }

            VStack(alignment: .leading, spacing: 1) {
                Text(card.name)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.white)
                Text(web.errorText == nil ? "在线" : "网页异常")
                    .font(.system(size: 11))
                    .foregroundColor(.white.opacity(0.75))
            }

            Spacer()

            Button {
                openChat()
            } label: {
                Image(systemName: "square.and.pencil")
                    .font(.system(size: 18, weight: .medium))
                    .foregroundColor(.white)
                    .frame(width: 40, height: 34)
            }

            Button {
                showSettings = true
            } label: {
                Image(systemName: "ellipsis")
                    .font(.system(size: 18, weight: .medium))
                    .foregroundColor(.white)
                    .frame(width: 40, height: 34)
            }
        }
        .padding(.horizontal, 10)
        .padding(.top, 6)
        .padding(.bottom, 8)
        .background(Color(hex: 0x008069).ignoresSafeArea(edges: .top))
    }

    private func openChat() {
        let opening = store.openingText().trimmingCharacters(in: .whitespacesAndNewlines)
        guard !opening.isEmpty else {
            showToast("这张卡还没写开场，先去设置里编辑")
            return
        }
        web.fillAndSend(opening)
        showToast("已铺好开场")
    }

    private func showToast(_ text: String) {
        withAnimation { toast = text }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) {
            withAnimation { toast = nil }
        }
    }
}
