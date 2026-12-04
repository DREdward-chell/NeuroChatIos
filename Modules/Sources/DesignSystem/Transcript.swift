import UIKit
import WebKit

public struct MessageLine: Equatable {
    public let id: String, text: String
    public let assistant: Bool
    public init(id: String, text: String, assistant: Bool) {
        self.id = id
        self.text = text
        self.assistant = assistant
    }
}

// One scrolling document preserves selection across paragraphs and avoids a web process per cell.
public final class Transcript: UIView, WKNavigationDelegate {
    private let web = WKWebView()
    private var ready = false
    private var lines: [MessageLine] = []
    private var conversation: String?
    public override init(frame: CGRect) {
        super.init(frame: frame)
        web.navigationDelegate = self
        web.isOpaque = false
        web.backgroundColor = .clear
        web.scrollView.backgroundColor = .clear
        web.scrollView.keyboardDismissMode = .interactive
        fill(web)
        if let page = Bundle(for: Transcript.self).url(forResource: "index", withExtension: "html", subdirectory: "Renderer") {
            web.loadFileURL(page, allowingReadAccessTo: page.deletingLastPathComponent())
        }
    }
    public func display(_ messages: [MessageLine], conversation id: String) {
        guard messages != lines || conversation != id else { return }
        lines = messages
        conversation = id
        if ready { render() }
    }
    public func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        ready = true
        updatePalette()
        render()
    }
    public func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        ready = false
        webView.reload()
    }
    public override func traitCollectionDidChange(_ previous: UITraitCollection?) {
        super.traitCollectionDidChange(previous)
        if ready && traitCollection.hasDifferentColorAppearance(comparedTo: previous) { updatePalette() }
    }

    private func updatePalette() {
        func cssColor(_ color: UIColor) -> String {
            var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0
            color.resolvedColor(with: traitCollection).getRed(&r, green: &g, blue: &b, alpha: nil)
            return String(format: "#%02x%02x%02x", Int((r * 255).rounded()), Int((g * 255).rounded()), Int((b * 255).rounded()))
        }
        let colors = ["ink": cssColor(Style.ink), "bubble": cssColor(Style.bubble), "action": cssColor(Style.action)]
        web.callAsyncJavaScript("window.setPalette(colors)", arguments: ["colors": colors], in: nil, in: .page,
                                completionHandler: nil)
    }

    private func render() {
        let rows: [[String: Any]] = lines.map { ["id": $0.id, "text": $0.text, "assistant": $0.assistant] }
        web.callAsyncJavaScript("window.showMessages(rows, chat)", arguments: ["rows": rows, "chat": conversation ?? ""],
                                in: nil, in: .page, completionHandler: nil)
    }
    public func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction,
                        decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        if action.navigationType == .linkActivated {
            if let url = action.request.url, ["http", "https"].contains(url.scheme?.lowercased() ?? "") {
                UIApplication.shared.open(url)
            }
            decisionHandler(.cancel)
        } else {
            decisionHandler(action.request.url?.isFileURL == true ? .allow : .cancel)
        }
    }
    required init?(coder: NSCoder) { fatalError() }
}
