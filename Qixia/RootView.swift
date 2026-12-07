import SwiftUI
import WebKit

final class WebController: ObservableObject {
    weak var webView: WKWebView?

    func reload() {
        webView?.reload()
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

    func fillAndSend(_ text: String, delay: Double = 0.6) {
        fill(text)
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
            self.send()
        }
    }
}

struct RootView: View {
    @StateObject private var store = CardStore()
    @StateObject private var web = WebController()
    @State private var showSettings = false
    @AppStorage("qx.fontScale") private var fontScale: Double = 1.0
    @Environment(\.colorScheme) private var scheme
    @State private var toast: String?

    private var card: PersonaCard { store.current }

    var body: some View {
        ZStack(alignment: .top) {
            Color(hex: 0xEFE7DE).ignoresSafeArea()

            VStack(spacing: 0) {
                header
                WebView(controller: web)
                    .background(Color(hex: 0xEFE7DE))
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
        .onAppear {
            web.applyTheme(dark: false, scale: fontScale)
        }
        .sheet(isPresented: $showSettings) {
            SettingsView(store: store, web: web, fontScale: $fontScale, showToast: showToast)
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
                Text("在线")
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
        let opening = store.openingText()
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
