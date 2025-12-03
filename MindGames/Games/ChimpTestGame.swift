import SwiftUI
import GoogleMobileAds

class ChimpTestViewModel: ObservableObject {
    @Published var numbers: [(id: UUID, value: Int, position: CGPoint, isRevealed: Bool)] = []
    @Published var currentNumber = 1
    @Published var level = 4
    @Published var score = 0
    @Published var highScore = 0
    @Published var gameState: GameState = .ready
    @Published var showNumbers = true
    @Published var canUseContinue = true

    let gridWidth: CGFloat = 350
    let gridHeight: CGFloat = 450
    let cellSize: CGFloat = 60

    enum GameState {
        case ready
        case memorize
        case playing
        case correct
        case wrong
        case gameOver
    }

    init() {
        highScore = UserDefaults.standard.integer(forKey: "ChimpTestHighScore")
    }

    func startGame() {
        level = 4
        score = 0
        canUseContinue = true
        startLevel()
    }

    func startLevel() {
        currentNumber = 1
        showNumbers = true
        gameState = .memorize
        generateNumbers()

        // Hide numbers after first tap or after delay
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
            if self.gameState == .memorize {
                // Don't auto-hide, wait for first tap
            }
        }
    }

    func generateNumbers() {
        numbers = []
        var usedPositions: [CGPoint] = []

        for i in 1...level {
            var position: CGPoint
            var attempts = 0

            repeat {
                let x = CGFloat.random(in: cellSize/2...(gridWidth - cellSize/2))
                let y = CGFloat.random(in: cellSize/2...(gridHeight - cellSize/2))
                position = CGPoint(x: x, y: y)
                attempts += 1
            } while usedPositions.contains(where: { distance($0, position) < cellSize + 10 }) && attempts < 100

            usedPositions.append(position)
            numbers.append((id: UUID(), value: i, position: position, isRevealed: false))
        }
    }

    private func distance(_ p1: CGPoint, _ p2: CGPoint) -> CGFloat {
        sqrt(pow(p2.x - p1.x, 2) + pow(p2.y - p1.y, 2))
    }

    func tapNumber(at index: Int) {
        guard gameState == .memorize || gameState == .playing else { return }

        // Hide all numbers after first tap
        if gameState == .memorize {
            showNumbers = false
            gameState = .playing
        }

        let tappedValue = numbers[index].value

        if tappedValue == currentNumber {
            // Correct!
            numbers[index].isRevealed = true
            currentNumber += 1

            if currentNumber > level {
                // Level complete!
                score += level
                level += 1
                gameState = .correct

                if score > highScore {
                    highScore = score
                    UserDefaults.standard.set(highScore, forKey: "ChimpTestHighScore")
                }

                DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
                    self.startLevel()
                }
            }
        } else {
            // Wrong!
            gameState = .gameOver
            AdManager.shared.showInterstitialAd()
        }
    }

    func continueGame() {
        canUseContinue = false
        startLevel()
    }
}

struct ChimpTestGame: View {
    @StateObject private var viewModel = ChimpTestViewModel()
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

                    Text("Chimp Test")
                        .font(.title2.bold())

                    Spacer()

                    Button(action: { viewModel.startGame() }) {
                        Image(systemName: "arrow.clockwise")
                            .font(.title2)
                            .foregroundColor(.blue)
                    }
                }
                .padding(.horizontal)

                // Stats
                HStack(spacing: 20) {
                    VStack {
                        Text("Score")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text("\(viewModel.score)")
                            .font(.title2.bold())
                            .foregroundColor(.blue)
                    }

                    VStack {
                        Text("Level")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text("\(viewModel.level)")
                            .font(.title2.bold())
                            .foregroundColor(.green)
                    }

                    VStack {
                        Text("Best")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text("\(viewModel.highScore)")
                            .font(.title2.bold())
                            .foregroundColor(.orange)
                    }
                }
                .padding()
                .background(
                    RoundedRectangle(cornerRadius: 15)
                        .fill(Color(.systemBackground))
                        .shadow(radius: 2)
                )

                // Instructions
                if viewModel.gameState == .memorize {
                    Text("Tap numbers in order: 1, 2, 3...")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                } else if viewModel.gameState == .playing {
                    Text("Next: \(viewModel.currentNumber)")
                        .font(.headline)
                        .foregroundColor(.blue)
                }

                // Game Area
                ZStack {
                    RoundedRectangle(cornerRadius: 15)
                        .fill(Color(.systemBackground))
                        .frame(width: viewModel.gridWidth, height: viewModel.gridHeight)
                        .shadow(radius: 3)

                    ForEach(Array(viewModel.numbers.enumerated()), id: \.element.id) { index, number in
                        Button(action: {
                            viewModel.tapNumber(at: index)
                        }) {
                            ZStack {
                                Circle()
                                    .fill(number.isRevealed ? Color.green : Color.white)
                                    .frame(width: viewModel.cellSize, height: viewModel.cellSize)
                                    .shadow(radius: 2)

                                if viewModel.showNumbers || number.isRevealed {
                                    Text("\(number.value)")
                                        .font(.title2.bold())
                                        .foregroundColor(number.isRevealed ? .white : .primary)
                                }
                            }
                        }
                        .position(number.position)
                        .disabled(number.isRevealed)
                    }
                }
                .frame(width: viewModel.gridWidth, height: viewModel.gridHeight)

                // Start Button
                if viewModel.gameState == .ready {
                    Button(action: { viewModel.startGame() }) {
                        Text("Start Game")
                            .font(.headline)
                            .foregroundColor(.white)
                            .padding()
                            .frame(width: 200)
                            .background(Color.blue)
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
                    Text("🐒")
                        .font(.system(size: 60))

                    Text("Game Over!")
                        .font(.largeTitle.bold())
                        .foregroundColor(.white)

                    Text("Score: \(viewModel.score)")
                        .font(.title2)
                        .foregroundColor(.white)

                    Text("Level Reached: \(viewModel.level)")
                        .font(.title3)
                        .foregroundColor(.white.opacity(0.8))

                    if viewModel.score >= viewModel.highScore && viewModel.score > 0 {
                        Text("New High Score!")
                            .font(.headline)
                            .foregroundColor(.yellow)
                    }

                    // Rewarded Ad
                    if viewModel.canUseContinue && viewModel.level > 4 {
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
                            .background(Color.blue)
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
            Text("The ad is still loading. Please try again later.")
        }
    }
}

#Preview {
    ChimpTestGame()
}
