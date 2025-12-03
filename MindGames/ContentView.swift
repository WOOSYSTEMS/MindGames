import SwiftUI
import GoogleMobileAds

struct ContentView: View {
    @EnvironmentObject var adManager: AdManager
    @State private var showDebug = false

    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Debug banner - tap title 5 times to show
                if showDebug {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Ad Debug Info:")
                            .font(.caption.bold())
                        Text("Banner: \(adManager.bannerAdLoaded ? "✅" : "❌")")
                        Text("Interstitial: \(adManager.interstitialAdLoaded ? "✅" : "❌")")
                        Text("Rewarded: \(adManager.rewardedAdLoaded ? "✅" : "❌")")
                        Text("Error: \(adManager.lastError)")
                            .lineLimit(3)
                    }
                    .font(.caption)
                    .padding(8)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.yellow.opacity(0.3))
                }

                ScrollView {
                    VStack(spacing: 20) {
                        Text("Games for Brain")
                            .font(.system(size: 36, weight: .bold))
                            .foregroundColor(.primary)
                            .padding(.top, 30)
                            .onTapGesture(count: 3) {
                                showDebug.toggle()
                            }

                        Text("Train Your Brain")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .padding(.bottom, 20)

                        LazyVGrid(columns: [
                            GridItem(.flexible()),
                            GridItem(.flexible())
                        ], spacing: 16) {
                            GameCard(
                                title: "Memory Cards",
                                icon: "rectangle.grid.2x2.fill",
                                color: .blue,
                                description: "Flip and match hidden pairs to boost visual memory",
                                destination: AnyView(MemoryCardGame())
                            )

                            GameCard(
                                title: "Simon Says",
                                icon: "circle.grid.2x2.fill",
                                color: .green,
                                description: "Repeat growing color sequences to train recall",
                                destination: AnyView(SimonSaysGame())
                            )

                            GameCard(
                                title: "2048",
                                icon: "square.grid.3x3.fill",
                                color: .orange,
                                description: "Slide and merge tiles to reach 2048",
                                destination: AnyView(Game2048View())
                            )

                            GameCard(
                                title: "Pattern Match",
                                icon: "eye.fill",
                                color: .purple,
                                description: "Identify the matching pattern quickly",
                                destination: AnyView(PatternMatchGame())
                            )

                            GameCard(
                                title: "Color Match",
                                icon: "paintpalette.fill",
                                color: .pink,
                                description: "Test focus by matching word meaning to color",
                                destination: AnyView(ColorMatchGame())
                            )

                            GameCard(
                                title: "Number Memory",
                                icon: "number.circle.fill",
                                color: .red,
                                description: "Memorize and recall increasingly long numbers",
                                destination: AnyView(NumberMemoryGame())
                            )

                            GameCard(
                                title: "Chimp Test",
                                icon: "hand.tap.fill",
                                color: .indigo,
                                description: "Tap numbers in order after they vanish",
                                destination: AnyView(ChimpTestGame())
                            )

                            GameCard(
                                title: "Reaction Time",
                                icon: "bolt.fill",
                                color: .cyan,
                                description: "Measure how fast you can respond to a signal",
                                destination: AnyView(ReactionTimeGame())
                            )

                            GameCard(
                                title: "Math Speed",
                                icon: "function",
                                color: Color(red: 0.6, green: 0.3, blue: 0.7),
                                description: "Solve math problems under time pressure",
                                destination: AnyView(MathSpeedGame())
                            )

                            GameCard(
                                title: "Whack-a-Mole",
                                icon: "target",
                                color: .brown,
                                description: "Tap targets as they pop up to sharpen reflexes",
                                destination: AnyView(WhackAMoleGame())
                            )

                            GameCard(
                                title: "Typing Speed",
                                icon: "keyboard",
                                color: .teal,
                                description: "Type words accurately at top speed",
                                destination: AnyView(TypingSpeedGame())
                            )

                            GameCard(
                                title: "Find Number",
                                icon: "magnifyingglass",
                                color: Color(red: 1.0, green: 0.6, blue: 0.2),
                                description: "Locate target numbers in a grid of digits",
                                destination: AnyView(FindTheNumberGame())
                            )
                        }
                        .padding(.horizontal)
                    }
                    .padding(.bottom, 20)
                }
                .background(Color(.systemGroupedBackground))

                // Banner Ad at bottom
                BannerAdView()
                    .frame(height: 50)
                    .background(Color(.systemBackground))
            }
            .navigationBarHidden(true)
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }
}

struct GameCard: View {
    let title: String
    let icon: String
    let color: Color
    let description: String
    let destination: AnyView

    var body: some View {
        NavigationLink(destination: destination) {
            VStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 40))
                    .foregroundColor(.white)

                Text(title)
                    .font(.headline)
                    .foregroundColor(.white)

                Text(description)
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.8))
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 150)
            .background(
                RoundedRectangle(cornerRadius: 20)
                    .fill(color.gradient)
                    .shadow(color: color.opacity(0.4), radius: 8, x: 0, y: 4)
            )
        }
    }
}

#Preview {
    ContentView()
}
