import SwiftUI
import GoogleMobileAds

@main
struct MindGamesApp: App {
    @StateObject private var adManager = AdManager.shared

    init() {
        // Initialize Google Mobile Ads SDK
        GADMobileAds.sharedInstance().start { status in
            print("✅ AdMob SDK initialized in App init")
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                AdManager.shared.initialize()
            }
        }
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(adManager)
                .onAppear {
                    // Retry loading ads when app appears
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                        if !AdManager.shared.interstitialAdLoaded {
                            AdManager.shared.loadInterstitialAd()
                        }
                        if !AdManager.shared.rewardedAdLoaded {
                            AdManager.shared.loadRewardedAd()
                        }
                    }
                }
        }
    }
}
