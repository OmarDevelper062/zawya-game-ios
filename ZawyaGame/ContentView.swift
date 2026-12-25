import SwiftUI
import WebKit
import UIKit

/// لعبة زاوية — غلاف WKWebView حول النسخة الحية من اللعبة.
/// Live game: https://omardevelper062.github.io/zawya-game/
///
/// - JavaScript enabled, inline media playback allowed.
/// - Persistent website data store, so Firebase login / progress survive
///   relaunch (cookies + localStorage are kept by WKWebsiteDataStore.default()).
/// - Back/forward swipe gestures, pull-to-refresh, loading progress bar.
/// - Arabic offline/error view with retry.
/// - External links (YouTube etc.) open in Safari; the game host and the
///   Firebase/Google auth hosts stay inside the web view.
struct ContentView: View {
    @StateObject private var model = WebViewModel()

    var body: some View {
        ZStack(alignment: .top) {
            // Matches the game's dark navy background (#0b1220) so there is
            // no white flash while the page loads.
            Color(red: 11 / 255, green: 18 / 255, blue: 32 / 255)
                .ignoresSafeArea()

            GameWebView(model: model)
                .ignoresSafeArea(.container, edges: .bottom)

            if model.isLoading {
                ProgressView(value: model.progress)
                    .progressViewStyle(.linear)
                    .tint(Color(red: 255 / 255, green: 182 / 255, blue: 39 / 255))
            }

            if let message = model.errorMessage {
                errorView(message: message)
            }
        }
    }

    private func errorView(message: String) -> some View {
        VStack(spacing: 16) {
            Text("🎮")
                .font(.system(size: 56))
            Text("ما قدرنا نحمّل اللعبة")
                .font(.title2.bold())
                .foregroundStyle(.white)
            Text(message)
                .font(.body)
                .foregroundStyle(Color(red: 157 / 255, green: 180 / 255, blue: 212 / 255))
                .multilineTextAlignment(.center)
            Text("تأكد من اتصالك بالإنترنت وحاول مرة ثانية.")
                .font(.subheadline)
                .foregroundStyle(Color(red: 157 / 255, green: 180 / 255, blue: 212 / 255))
                .multilineTextAlignment(.center)
            Button {
                model.retry()
            } label: {
                Text("إعادة المحاولة")
                    .font(.headline)
                    .foregroundStyle(Color(red: 11 / 255, green: 18 / 255, blue: 32 / 255))
                    .padding(.horizontal, 28)
                    .padding(.vertical, 12)
                    .background(Color(red: 255 / 255, green: 182 / 255, blue: 39 / 255))
                    .clipShape(Capsule())
            }
        }
        .padding(28)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(red: 11 / 255, green: 18 / 255, blue: 32 / 255))
    }
}

// MARK: - View model

final class WebViewModel: ObservableObject {
    static let homeURL = URL(string: "https://omardevelper062.github.io/zawya-game/")!

    @Published var progress: Double = 0
    @Published var isLoading: Bool = true
    @Published var errorMessage: String?

    weak var webView: WKWebView?

    func retry() {
        errorMessage = nil
        isLoading = true
        if let webView, webView.url != nil {
            webView.reload()
        } else {
            webView?.load(URLRequest(url: Self.homeURL))
        }
    }
}

// MARK: - WKWebView wrapper

struct GameWebView: UIViewRepresentable {
    @ObservedObject var model: WebViewModel

    func makeCoordinator() -> Coordinator {
        Coordinator(model: model)
    }

    func makeUIView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        // Persistent store: login session, cookies and localStorage survive
        // app relaunch (this is the default, set explicitly for clarity).
        configuration.websiteDataStore = WKWebsiteDataStore.default()
        configuration.allowsInlineMediaPlayback = true
        configuration.mediaTypesRequiringUserActionForPlayback = []
        configuration.defaultWebpagePreferences.allowsContentJavaScript = true

        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.navigationDelegate = context.coordinator
        webView.uiDelegate = context.coordinator
        webView.allowsBackForwardNavigationGestures = true
        webView.isOpaque = false
        webView.backgroundColor = UIColor(red: 11 / 255, green: 18 / 255, blue: 32 / 255, alpha: 1)
        webView.scrollView.backgroundColor = webView.backgroundColor
        // Let the web page handle its own safe-area padding (viewport-fit=cover).
        webView.scrollView.contentInsetAdjustmentBehavior = .never

        let refresh = UIRefreshControl()
        refresh.tintColor = UIColor(red: 255 / 255, green: 182 / 255, blue: 39 / 255, alpha: 1)
        refresh.addTarget(context.coordinator,
                          action: #selector(Coordinator.pullToRefresh(_:)),
                          for: .valueChanged)
        webView.scrollView.refreshControl = refresh

        context.coordinator.observe(webView)
        model.webView = webView
        webView.load(URLRequest(url: WebViewModel.homeURL))
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        // Nothing to push from SwiftUI into the web view after creation.
    }

    // MARK: Coordinator

    final class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate {
        private let model: WebViewModel
        private var progressObservation: NSKeyValueObservation?
        private var loadingObservation: NSKeyValueObservation?

        init(model: WebViewModel) {
            self.model = model
        }

        func observe(_ webView: WKWebView) {
            progressObservation = webView.observe(\.estimatedProgress, options: [.new]) { [weak self] view, _ in
                DispatchQueue.main.async {
                    self?.model.progress = view.estimatedProgress
                }
            }
            loadingObservation = webView.observe(\.isLoading, options: [.new]) { [weak self] view, _ in
                DispatchQueue.main.async {
                    self?.model.isLoading = view.isLoading
                    if !view.isLoading {
                        view.scrollView.refreshControl?.endRefreshing()
                    }
                }
            }
        }

        @objc func pullToRefresh(_ sender: UIRefreshControl) {
            model.webView?.reload()
        }

        // Hosts that must stay inside the app: the game itself plus the
        // Firebase / Google sign-in flow. Everything else (YouTube,
        // Instagram, …) is an external link and opens in Safari.
        private func isInternal(_ url: URL) -> Bool {
            guard let host = url.host?.lowercased() else { return false }
            if host == "omardevelper062.github.io" { return true }
            if host == "accounts.google.com" { return true }
            if host.hasSuffix(".firebaseapp.com") { return true }
            if host.hasSuffix(".googleapis.com") { return true }
            if host.hasSuffix(".gstatic.com") { return true }
            return false
        }

        func webView(_ webView: WKWebView,
                     decidePolicyFor navigationAction: WKNavigationAction,
                     decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            guard let url = navigationAction.request.url else {
                decisionHandler(.allow)
                return
            }
            // mailto:, tel:, etc. — hand off to the system.
            if let scheme = url.scheme?.lowercased(), scheme != "http", scheme != "https" {
                if UIApplication.shared.canOpenURL(url) {
                    UIApplication.shared.open(url)
                }
                decisionHandler(.cancel)
                return
            }
            // A user-tapped link to an outside site opens in Safari.
            // Redirects / form posts / auth hops are left alone so the
            // Firebase login flow keeps working.
            if navigationAction.navigationType == .linkActivated, !isInternal(url) {
                UIApplication.shared.open(url)
                decisionHandler(.cancel)
                return
            }
            decisionHandler(.allow)
        }

        // target="_blank" links and window.open() (Firebase sign-in uses a
        // popup): external pages go to Safari, internal/auth pages load in
        // this same web view instead of being dropped.
        func webView(_ webView: WKWebView,
                     createWebViewWith configuration: WKWebViewConfiguration,
                     for navigationAction: WKNavigationAction,
                     windowFeatures: WKWindowFeatures) -> WKWebView? {
            if let url = navigationAction.request.url {
                if isInternal(url) {
                    webView.load(URLRequest(url: url))
                } else {
                    UIApplication.shared.open(url)
                }
            }
            return nil
        }

        func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
            DispatchQueue.main.async { [weak self] in
                self?.model.errorMessage = nil
            }
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            DispatchQueue.main.async { [weak self] in
                self?.model.errorMessage = nil
                self?.model.isLoading = false
                webView.scrollView.refreshControl?.endRefreshing()
            }
        }

        func webView(_ webView: WKWebView,
                     didFailProvisionalNavigation navigation: WKNavigation!,
                     withError error: Error) {
            handle(error)
        }

        func webView(_ webView: WKWebView,
                     didFail navigation: WKNavigation!,
                     withError error: Error) {
            handle(error)
        }

        private func handle(_ error: Error) {
            let nsError = error as NSError
            // -999 = navigation cancelled (e.g. a link we sent to Safari);
            // that is not a failure the player needs to see.
            if nsError.domain == NSURLErrorDomain, nsError.code == NSURLErrorCancelled {
                return
            }
            DispatchQueue.main.async { [weak self] in
                self?.model.isLoading = false
                self?.model.webView?.scrollView.refreshControl?.endRefreshing()
                if nsError.domain == NSURLErrorDomain,
                   nsError.code == NSURLErrorNotConnectedToInternet
                    || nsError.code == NSURLErrorNetworkConnectionLost
                    || nsError.code == NSURLErrorDataNotAllowed {
                    self?.model.errorMessage = "يبدو إنك غير متصل بالإنترنت."
                } else {
                    self?.model.errorMessage = "صار خطأ أثناء التحميل. جرّب مرة ثانية."
                }
            }
        }
    }
}
