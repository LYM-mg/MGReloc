import SwiftUI
import WebKit

struct FAQView: View {
    var body: some View {
        FAQWebView()
            .navigationTitle(L10n.tr("faq.title"))
            .navigationBarTitleDisplayMode(.inline)
    }
}

private struct FAQWebView: UIViewRepresentable {
    func makeUIView(context: Context) -> WKWebView {
        let webView = WKWebView(frame: .zero)
        webView.isOpaque = false
        webView.backgroundColor = .clear
        webView.scrollView.backgroundColor = .clear
        webView.scrollView.contentInsetAdjustmentBehavior = .automatic

        if let url = Bundle.main.url(forResource: "FAQ", withExtension: "html") {
            webView.loadFileURL(url, allowingReadAccessTo: url.deletingLastPathComponent())
        } else {
            webView.loadHTMLString(
                "<meta name='viewport' content='width=device-width, initial-scale=1'><p>FAQ content is unavailable.</p>",
                baseURL: nil
            )
        }
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {}
}
