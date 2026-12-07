import SwiftUI
import WebKit

struct WebView: UIViewRepresentable {
    @ObservedObject var controller: WebController

    private static let safariUA = "Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Mobile/15E148 Safari/604.1"

    private static let errorCatcher = """
    (function(){
      window.__qxErrors = [];
      window.addEventListener('error', function(e){
        try { window.__qxErrors.push('error: ' + (e.message || '') + ' @ ' + (e.filename || '')); } catch(_) {}
      });
      window.addEventListener('unhandledrejection', function(e){
        try { window.__qxErrors.push('reject: ' + String(e.reason).slice(0, 300)); } catch(_) {}
      });
    })();
    """

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.websiteDataStore = WKWebsiteDataStore.default()
        config.defaultWebpagePreferences.allowsContentJavaScript = true
        config.preferences.javaScriptCanOpenWindowsAutomatically = true
        config.preferences.setValue(true, forKey: "javaScriptEnabled")
        config.customUserAgent = Self.safariUA

        let content = WKUserContentController()
        content.addUserScript(WKUserScript(source: Self.errorCatcher,
                                           injectionTime: .atDocumentStart,
                                           forMainFrameOnly: false))
        config.userContentController = content

        let wv = WKWebView(frame: .zero, configuration: config)
        wv.navigationDelegate = context.coordinator
        wv.uiDelegate = context.coordinator
        wv.allowsBackForwardNavigationGestures = true
        wv.scrollView.contentInsetAdjustmentBehavior = .never
        wv.isOpaque = false
        wv.backgroundColor = UIColor(red: 0.937, green: 0.906, blue: 0.871, alpha: 1)
        wv.scrollView.backgroundColor = wv.backgroundColor
        wv.load(URLRequest(url: URL(string: "https://chat.deepseek.com/")!))

        controller.attach(wv)
        return wv
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(controller: controller)
    }

    final class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate {
        let controller: WebController

        init(controller: WebController) {
            self.controller = controller
        }

        func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
            DispatchQueue.main.async {
                self.controller.errorText = nil
                self.controller.isLoading = true
            }
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            controller.injectBase()
        }

        func webView(_ webView: WKWebView,
                     createWebViewWith configuration: WKWebViewConfiguration,
                     for navigationAction: WKNavigationAction,
                     windowFeatures: WKWindowFeatures) -> WKWebView? {
            if let url = navigationAction.request.url {
                webView.load(URLRequest(url: url))
            }
            return nil
        }

        func webView(_ webView: WKWebView,
                     didFailProvisionalNavigation navigation: WKNavigation!,
                     withError error: Error) {
            report(error)
        }

        func webView(_ webView: WKWebView,
                     didFail navigation: WKNavigation!,
                     withError error: Error) {
            report(error)
        }

        private func report(_ error: Error) {
            let ns = error as NSError
            var msg = "加载失败：\(ns.localizedDescription)（\(ns.domain) \(ns.code)）"
            if ns.domain == NSURLErrorDomain && ns.code == NSURLErrorCancelled {
                msg = "加载被中断"
            }
            DispatchQueue.main.async {
                self.controller.isLoading = false
                self.controller.errorText = msg
            }
        }
    }
}
