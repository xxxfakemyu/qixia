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

    func setHideChrome(_ on: Bool) {
        run("window.qixia && window.qixia.setHideChrome(\(on ? "true" : "false"));")
    }

    func openHistory() {
        run("window.qixia && window.qixia.openHistory();")
    }

    func fill(_ text: String) {
        let payload = Injected.jsString(text)
        run("window.qixia && window.qixia.fill(\(payload));")
    }

    func send() {
        run("window.qixia && window.qixia.send();") { _ in
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                self.run("window.qixia && window.qixia.scrollBottom();")
            }
        }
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
                    self.run("window.qixia ? window.qixia.diagSummary() : '注入失败'") { summary in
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

    @State private var draft = ""
    @State private var sending = false
    @State private var showSettings = false
    @State private var showDiag = false
    @State private var toast: String?

    @AppStorage("qx.fontScale") private var fontScale: Double = 1.0
    @AppStorage("qx.hideChrome") private var hideChrome: Bool = true

    private var card: PersonaCard { store.current }

    var body: some View {
        VStack(spacing: 0) {
            header
            ZStack {
                WebView(controller: web)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                if web.isLoading {
                    VStack(spacing: 10) {
                        ProgressView()
                        Text("正在加载 \(Int(web.progress * 100))%")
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
                        Button("重试") { web.reload() }
                            .buttonStyle(.bordered)
                        HStack(spacing: 10) {
                            Button("登录页") { web.loadSignIn() }
                            Button("诊断") {
                                web.makeDiagnostics()
                                showDiag = true
                            }
                        }
                        .font(.system(size: 12))
                    }
                    .padding(18)
                    .background(RoundedRectangle(cornerRadius: 14).fill(Color.white))
                    .padding(30)
                }
            }

            composer
        }
        .background(Color(hex: 0xEFE7DE))
        .overlay(alignment: .top) {
            if let toast = toast {
                Text(toast)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(Capsule().fill(Color.black.opacity(0.72)))
                    .padding(.top, 4)
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .preferredColorScheme(.light)
        .onAppear {
            web.setHideChrome(hideChrome)
            web.applyTheme(dark: false, scale: fontScale)
        }
        .onChange(of: hideChrome) { on in
            web.setHideChrome(on)
        }
        .sheet(isPresented: $showSettings) {
            SettingsView(store: store, web: web, fontScale: $fontScale, hideChrome: $hideChrome, showToast: showToast, showDiag: $showDiag)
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
        HStack(spacing: 8) {
            Button {
                web.openHistory()
            } label: {
                Image(systemName: "line.3.horizontal")
                    .font(.system(size: 18, weight: .medium))
                    .foregroundColor(.white)
                    .frame(width: 34, height: 34)
            }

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
            .animation(.easeInOut(duration: 0.25), value: card.name)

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

    private var composer: some View {
        HStack(spacing: 8) {
            TextField("输入消息…", text: $draft, onCommit: sendDraft)
                .textFieldStyle(PlainTextFieldStyle())
                .font(.system(size: 15))
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(Capsule().fill(Color.white))
                .overlay(Capsule().stroke(Color.black.opacity(0.06), lineWidth: 0.5))
                .submitLabel(.send)

            Button(action: sendDraft) {
                ZStack {
                    Circle()
                        .fill(draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                              ? Color(hex: 0xBFC9C6)
                              : Color(hex: 0x008069))
                        .frame(width: 38, height: 38)
                    Image(systemName: "paperplane.fill")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.white)
                }
                .scaleEffect(sending ? 0.86 : 1.0)
                .animation(.spring(response: 0.25, dampingFraction: 0.6), value: sending)
            }
            .buttonStyle(PlainButtonStyle())
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .background(Color(hex: 0xEFE7DE).ignoresSafeArea(edges: .bottom))
    }

    private func sendDraft() {
        let text = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        draft = ""
        sending = true
        web.fillAndSend(text, delay: 0.4)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            sending = false
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.6) {
            web.run("window.qixia ? String(window.qixia.__lastSendOk) : 'nil'") { result in
                if let value = result as? String, value == "false" {
                    self.showToast("没发出去，已自动打开网页输入框，手动按一下发送")
                }
            }
        }
    }

    private func openChat() {
        let opening = store.openingText().trimmingCharacters(in: .whitespacesAndNewlines)
        guard !opening.isEmpty else {
            showToast("这张卡还没写开场，先去设置里编辑")
            return
        }
        web.fillAndSend(opening, delay: 0.8)
        showToast("已铺好开场")
    }

    private func showToast(_ text: String) {
        withAnimation(.easeOut(duration: 0.2)) { toast = text }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) {
            withAnimation(.easeIn(duration: 0.2)) { toast = nil }
        }
    }
}
