import SwiftUI
import GoogleMobileAds
import AppTrackingTransparency

// MARK: - Ad Manager Singleton
class AdManager: NSObject, ObservableObject {
    static let shared = AdManager()

    @Published var interstitialAdLoaded = false
    @Published var rewardedAdLoaded = false
    @Published var bannerAdLoaded = false
    @Published var lastError: String = ""

    private var interstitialAd: GADInterstitialAd?
    private var rewardedAd: GADRewardedAd?

    // Toggle this to test with Google's test ads first
    // Set to TRUE for development, FALSE for App Store submission
    static let useTestAds = false

    // Test Ad Unit IDs (always work)
    static let testBannerAdUnitID = "ca-app-pub-3940256099942544/2934735716"
    static let testInterstitialAdUnitID = "ca-app-pub-3940256099942544/4411468910"
    static let testRewardedAdUnitID = "ca-app-pub-3940256099942544/1712485313"

    // Production Ad Unit IDs
    static let prodBannerAdUnitID = "ca-app-pub-1671168404001042/4811115181"
    static let prodInterstitialAdUnitID = "ca-app-pub-1671168404001042/6485614346"
    static let prodRewardedAdUnitID = "ca-app-pub-1671168404001042/4376000913"

    // Active Ad Unit IDs (switch based on useTestAds)
    static var bannerAdUnitID: String {
        useTestAds ? testBannerAdUnitID : prodBannerAdUnitID
    }
    static var interstitialAdUnitID: String {
        useTestAds ? testInterstitialAdUnitID : prodInterstitialAdUnitID
    }
    static var rewardedAdUnitID: String {
        useTestAds ? testRewardedAdUnitID : prodRewardedAdUnitID
    }

    private var gameCounter = 0
    private let gamesBeforeInterstitial = 3

    override init() {
        super.init()
    }

    // MARK: - Initialize SDK
    func initialize() {
        print("🔄 Starting AdMob ad loading...")
        print("📋 Using \(AdManager.useTestAds ? "TEST" : "PRODUCTION") ad units")
        print("   Banner: \(AdManager.bannerAdUnitID)")
        print("   Interstitial: \(AdManager.interstitialAdUnitID)")
        print("   Rewarded: \(AdManager.rewardedAdUnitID)")

        // Request App Tracking Transparency permission then load ads
        requestTrackingPermission()
    }

    private func requestTrackingPermission() {
        // Wait a moment for the app to be fully loaded
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            if #available(iOS 14, *) {
                ATTrackingManager.requestTrackingAuthorization { status in
                    print("📱 Tracking authorization status: \(status.rawValue)")
                    switch status {
                    case .authorized:
                        print("   ✅ Tracking authorized")
                    case .denied:
                        print("   ❌ Tracking denied")
                    case .notDetermined:
                        print("   ⏳ Tracking not determined")
                    case .restricted:
                        print("   🚫 Tracking restricted")
                    @unknown default:
                        print("   ❓ Unknown tracking status")
                    }

                    // Load ads after permission request (regardless of result)
                    DispatchQueue.main.async {
                        self.loadInterstitialAd()
                        self.loadRewardedAd()
                    }
                }
            } else {
                // iOS 13 and below - no permission needed
                self.loadInterstitialAd()
                self.loadRewardedAd()
            }
        }
    }

    // MARK: - Interstitial Ads
    func loadInterstitialAd() {
        print("🔄 Loading interstitial ad...")
        GADInterstitialAd.load(withAdUnitID: AdManager.interstitialAdUnitID, request: GADRequest()) { ad, error in
            DispatchQueue.main.async {
                if let error = error {
                    print("❌ Failed to load interstitial: \(error.localizedDescription)")
                    self.lastError = "Interstitial: \(error.localizedDescription)"
                    self.interstitialAdLoaded = false
                    return
                }
                self.interstitialAd = ad
                self.interstitialAdLoaded = true
                print("✅ Interstitial ad loaded successfully!")
            }
        }
    }

    func showInterstitialAd(from viewController: UIViewController? = nil) {
        gameCounter += 1

        // Only show ad every N games
        guard gameCounter >= gamesBeforeInterstitial else { return }

        guard let ad = interstitialAd else {
            print("Interstitial ad not ready")
            loadInterstitialAd()
            return
        }

        if let rootVC = viewController ?? UIApplication.shared.rootViewController {
            ad.present(fromRootViewController: rootVC)
            gameCounter = 0
            interstitialAdLoaded = false
            loadInterstitialAd() // Preload next ad
        }
    }

    // MARK: - Rewarded Ads
    func loadRewardedAd() {
        print("🔄 Loading rewarded ad...")
        GADRewardedAd.load(withAdUnitID: AdManager.rewardedAdUnitID, request: GADRequest()) { ad, error in
            DispatchQueue.main.async {
                if let error = error {
                    print("❌ Failed to load rewarded: \(error.localizedDescription)")
                    self.lastError = "Rewarded: \(error.localizedDescription)"
                    self.rewardedAdLoaded = false
                    return
                }
                self.rewardedAd = ad
                self.rewardedAdLoaded = true
                print("✅ Rewarded ad loaded successfully!")
            }
        }
    }

    func showRewardedAd(from viewController: UIViewController? = nil, completion: @escaping (Bool) -> Void) {
        guard let ad = rewardedAd else {
            print("Rewarded ad not ready")
            loadRewardedAd()
            completion(false)
            return
        }

        if let rootVC = viewController ?? UIApplication.shared.rootViewController {
            ad.present(fromRootViewController: rootVC) {
                // User earned reward
                let reward = ad.adReward
                print("User earned reward: \(reward.amount) \(reward.type)")
                completion(true)
            }
            rewardedAdLoaded = false
            loadRewardedAd() // Preload next ad
        } else {
            completion(false)
        }
    }
}

// MARK: - UIApplication Extension for Root View Controller
extension UIApplication {
    var rootViewController: UIViewController? {
        connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap { $0.windows }
            .first { $0.isKeyWindow }?
            .rootViewController
    }
}

// MARK: - Banner Ad View
struct BannerAdView: UIViewRepresentable {
    let adUnitID: String

    init(adUnitID: String = AdManager.bannerAdUnitID) {
        self.adUnitID = adUnitID
        print("🎯 BannerAdView created with ID: \(adUnitID)")
    }

    func makeCoordinator() -> BannerCoordinator {
        BannerCoordinator()
    }

    func makeUIView(context: Context) -> GADBannerView {
        print("🔄 Creating banner view...")
        let bannerView = GADBannerView(adSize: GADAdSizeBanner)
        bannerView.adUnitID = adUnitID
        bannerView.delegate = context.coordinator

        if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
           let rootViewController = windowScene.windows.first?.rootViewController {
            bannerView.rootViewController = rootViewController
            print("✅ Banner rootViewController set")
        } else {
            print("⚠️ Could not find rootViewController for banner")
        }

        print("🔄 Loading banner ad request...")
        bannerView.load(GADRequest())
        return bannerView
    }

    func updateUIView(_ uiView: GADBannerView, context: Context) {}

    class BannerCoordinator: NSObject, GADBannerViewDelegate {
        func bannerViewDidReceiveAd(_ bannerView: GADBannerView) {
            print("✅ Banner ad loaded successfully!")
            AdManager.shared.bannerAdLoaded = true
        }

        func bannerView(_ bannerView: GADBannerView, didFailToReceiveAdWithError error: Error) {
            print("❌ Banner ad failed to load: \(error.localizedDescription)")
            AdManager.shared.bannerAdLoaded = false
            AdManager.shared.lastError = "Banner: \(error.localizedDescription)"
        }

        func bannerViewDidRecordImpression(_ bannerView: GADBannerView) {
            print("📊 Banner ad recorded impression")
        }

        func bannerViewDidRecordClick(_ bannerView: GADBannerView) {
            print("👆 Banner ad clicked")
        }
    }
}

// MARK: - Adaptive Banner Ad View
struct AdaptiveBannerAdView: UIViewRepresentable {
    let adUnitID: String
    @Binding var adHeight: CGFloat

    init(adUnitID: String = AdManager.bannerAdUnitID, adHeight: Binding<CGFloat> = .constant(50)) {
        self.adUnitID = adUnitID
        self._adHeight = adHeight
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    func makeUIView(context: Context) -> GADBannerView {
        let bannerView = GADBannerView()
        bannerView.adUnitID = adUnitID
        bannerView.delegate = context.coordinator

        if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
           let rootViewController = windowScene.windows.first?.rootViewController {
            bannerView.rootViewController = rootViewController

            // Calculate adaptive banner size
            let frame = windowScene.windows.first?.frame ?? .zero
            let viewWidth = frame.size.width
            bannerView.adSize = GADCurrentOrientationAnchoredAdaptiveBannerAdSizeWithWidth(viewWidth)
        }

        bannerView.load(GADRequest())
        return bannerView
    }

    func updateUIView(_ uiView: GADBannerView, context: Context) {}

    class Coordinator: NSObject, GADBannerViewDelegate {
        var parent: AdaptiveBannerAdView

        init(_ parent: AdaptiveBannerAdView) {
            self.parent = parent
        }

        func bannerViewDidReceiveAd(_ bannerView: GADBannerView) {
            parent.adHeight = bannerView.adSize.size.height
        }
    }
}
