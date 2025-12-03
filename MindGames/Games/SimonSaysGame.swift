import SwiftUI
import AVFoundation
import GoogleMobileAds

enum SimonColor: Int, CaseIterable {
    case red = 0
    case green = 1
    case blue = 2
    case yellow = 3

    var color: Color {
        switch self {
        case .red: return .red
        case .green: return .green
        case .blue: return .blue
        case .yellow: return .yellow
        }
    }

    var brightColor: Color {
        switch self {
        case .red: return Color(red: 1, green: 0.3, blue: 0.3)
        case .green: return Color(red: 0.3, green: 1, blue: 0.3)
        case .blue: return Color(red: 0.3, green: 0.5, blue: 1)
        case .yellow: return Color(red: 1, green: 1, blue: 0.3)
        }
    }
}

class SimonSaysViewModel: ObservableObject {
    @Published var sequence: [SimonColor] = []
    @Published var playerSequence: [SimonColor] = []
    @Published var highlightedColor: SimonColor?
    @Published var score = 0
    @Published var highScore = 0
    @Published var gameState: GameState = .waiting
    @Published var isPlayerTurn = false
    @Published var canUseContinue = true

    enum GameState {
        case waiting
        case showing
        case playing
        case gameOver
    }

    init() {
        highScore = UserDefaults.standard.integer(forKey: "SimonHighScore")
    }

    func startGame() {
        sequence = []
        playerSequence = []
        score = 0
        gameState = .playing
        canUseContinue = true
        addToSequence()
    }

    func addToSequence() {
        let newColor = SimonColor.allCases.randomElement()!
        sequence.append(newColor)
        isPlayerTurn = false
        showSequence()
    }

    func showSequence() {
        gameState = .showing
        var delay = 0.5

        for (index, color) in sequence.enumerated() {
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
                self.highlightedColor = color
            }

            DispatchQueue.main.asyncAfter(deadline: .now() + delay + 0.4) {
                self.highlightedColor = nil
            }

            delay += 0.6
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
            self.gameState = .playing
            self.isPlayerTurn = true
            self.playerSequence = []
        }
    }

    func playerTapped(_ color: SimonColor) {
        guard gameState == .playing && isPlayerTurn else { return }

        playerSequence.append(color)

        // Flash the button
        highlightedColor = color
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            self.highlightedColor = nil
        }

        let currentIndex = playerSequence.count - 1

        if playerSequence[currentIndex] != sequence[currentIndex] {
            // Wrong answer
            gameOver()
            return
        }

        if playerSequence.count == sequence.count {
            // Completed the sequence
            score += 1
            isPlayerTurn = false

            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                self.addToSequence()
            }
        }
    }

    func gameOver() {
        gameState = .gameOver
        if score > highScore {
            highScore = score
            UserDefaults.standard.set(highScore, forKey: "SimonHighScore")
        }
        // Show interstitial ad
        AdManager.shared.showInterstitialAd()
    }

    func continueGame() {
        canUseContinue = false
        gameState = .showing
        playerSequence = []
        showSequence()
    }
}

struct SimonSaysGame: View {
    @StateObject private var viewModel = SimonSaysViewModel()
    @ObservedObject private var adManager = AdManager.shared
    @Environment(\.dismiss) private var dismiss
    @State private var showAdNotReadyAlert = false

    var body: some View {
        ZStack {
            Color(.systemGroupedBackground)
                .ignoresSafeArea()

            VStack(spacing: 20) {
                // Header
                HStack {
                    Button(action: { dismiss() }) {
                        Image(systemName: "chevron.left")
                            .font(.title2)
                            .foregroundColor(.blue)
                    }

                    Spacer()

                    Text("Simon Says")
                        .font(.title2.bold())

                    Spacer()

                    Button(action: { viewModel.startGame() }) {
                        Image(systemName: "arrow.clockwise")
                            .font(.title2)
                            .foregroundColor(.blue)
                    }
                }
                .padding(.horizontal)

                // Score
                HStack(spacing: 30) {
                    VStack {
                        Text("Score")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text("\(viewModel.score)")
                            .font(.title2.bold())
                            .foregroundColor(.green)
                    }

                    VStack {
                        Text("High Score")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text("\(viewModel.highScore)")
                            .font(.title2.bold())
                            .foregroundColor(.orange)
                    }

                    VStack {
                        Text("Level")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text("\(viewModel.sequence.count)")
                            .font(.title2.bold())
                            .foregroundColor(.blue)
                    }
                }
                .padding()
                .background(
                    RoundedRectangle(cornerRadius: 15)
                        .fill(Color(.systemBackground))
                        .shadow(radius: 2)
                )

                Spacer()

                // Status
                Text(statusText)
                    .font(.headline)
                    .foregroundColor(.secondary)
                    .padding()

                // Simon Board
                VStack(spacing: 15) {
                    HStack(spacing: 15) {
                        SimonButton(
                            color: .red,
                            isHighlighted: viewModel.highlightedColor == .red,
                            action: { viewModel.playerTapped(.red) }
                        )
                        SimonButton(
                            color: .green,
                            isHighlighted: viewModel.highlightedColor == .green,
                            action: { viewModel.playerTapped(.green) }
                        )
                    }
                    HStack(spacing: 15) {
                        SimonButton(
                            color: .blue,
                            isHighlighted: viewModel.highlightedColor == .blue,
                            action: { viewModel.playerTapped(.blue) }
                        )
                        SimonButton(
                            color: .yellow,
                            isHighlighted: viewModel.highlightedColor == .yellow,
                            action: { viewModel.playerTapped(.yellow) }
                        )
                    }
                }
                .padding(20)
                .background(
                    RoundedRectangle(cornerRadius: 25)
                        .fill(Color.black.opacity(0.8))
                )

                Spacer()

                // Start Button
                if viewModel.gameState == .waiting {
                    Button(action: { viewModel.startGame() }) {
                        Text("Start Game")
                            .font(.headline)
                            .foregroundColor(.white)
                            .padding()
                            .frame(width: 200)
                            .background(Color.green)
                            .cornerRadius(15)
                    }
                }

                Spacer()
            }

            // Game Over overlay
            if viewModel.gameState == .gameOver {
                Color.black.opacity(0.5)
                    .ignoresSafeArea()

                VStack(spacing: 20) {
                    Text("😔")
                        .font(.system(size: 60))

                    Text("Game Over!")
                        .font(.largeTitle.bold())
                        .foregroundColor(.white)

                    Text("Score: \(viewModel.score)")
                        .font(.title2)
                        .foregroundColor(.white)

                    if viewModel.score == viewModel.highScore && viewModel.score > 0 {
                        Text("New High Score!")
                            .font(.headline)
                            .foregroundColor(.yellow)
                    }

                    // Rewarded Ad - Continue option
                    if viewModel.canUseContinue && viewModel.score > 0 {
                        Button(action: {
                            if adManager.rewardedAdLoaded {
                                AdManager.shared.showRewardedAd { success in
                                    if success {
                                        viewModel.continueGame()
                                    }
                                }
                            } else {
                                showAdNotReadyAlert = true
                            }
                        }) {
                            HStack {
                                Image(systemName: adManager.rewardedAdLoaded ? "play.circle.fill" : "hourglass")
                                Text(adManager.rewardedAdLoaded ? "Watch Ad to Continue" : "Ad Loading...")
                            }
                            .font(.headline)
                            .foregroundColor(.white)
                            .padding()
                            .frame(width: 250)
                            .background(adManager.rewardedAdLoaded ? Color.orange : Color.gray)
                            .cornerRadius(15)
                        }
                    }

                    Button(action: { viewModel.startGame() }) {
                        Text("Play Again")
                            .font(.headline)
                            .foregroundColor(.white)
                            .padding()
                            .frame(width: 200)
                            .background(Color.green)
                            .cornerRadius(15)
                    }
                }
                .padding(40)
                .background(
                    RoundedRectangle(cornerRadius: 25)
                        .fill(Color(.systemBackground).opacity(0.95))
                )
            }
        }
        .navigationBarHidden(true)
        .alert("Ad Not Ready", isPresented: $showAdNotReadyAlert) {
            Button("OK", role: .cancel) { }
        } message: {
            Text("The ad is still loading. New ad units can take up to an hour to start serving. Please try again later.")
        }
    }

    var statusText: String {
        switch viewModel.gameState {
        case .waiting:
            return "Press Start to begin"
        case .showing:
            return "Watch the sequence..."
        case .playing:
            return viewModel.isPlayerTurn ? "Your turn! Repeat the sequence" : "Get ready..."
        case .gameOver:
            return "Game Over"
        }
    }
}

struct SimonButton: View {
    let color: SimonColor
    let isHighlighted: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            RoundedRectangle(cornerRadius: 20)
                .fill(isHighlighted ? color.brightColor : color.color.opacity(0.7))
                .frame(width: 120, height: 120)
                .shadow(color: isHighlighted ? color.brightColor : .clear, radius: 15)
                .scaleEffect(isHighlighted ? 1.05 : 1.0)
                .animation(.easeInOut(duration: 0.1), value: isHighlighted)
        }
    }
}

#Preview {
    SimonSaysGame()
}
