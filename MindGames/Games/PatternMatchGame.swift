import SwiftUI
import GoogleMobileAds

class PatternMatchViewModel: ObservableObject {
    @Published var pattern: [[Bool]] = []
    @Published var userPattern: [[Bool]] = []
    @Published var showingPattern = false
    @Published var score = 0
    @Published var level = 1
    @Published var lives = 3
    @Published var gameState: GameState = .ready
    @Published var highScore = 0
    @Published var canGetExtraLife = true

    let gridSize = 4

    enum GameState {
        case ready
        case showing
        case playing
        case correct
        case wrong
        case gameOver
    }

    init() {
        highScore = UserDefaults.standard.integer(forKey: "PatternMatchHighScore")
        generatePattern()
    }

    func startGame() {
        score = 0
        level = 1
        lives = 3
        gameState = .showing
        canGetExtraLife = true
        generatePattern()
        showPattern()
    }

    func addExtraLife() {
        canGetExtraLife = false
        lives += 1
        gameState = .showing
        userPattern = Array(repeating: Array(repeating: false, count: gridSize), count: gridSize)
        showPattern()
    }

    func generatePattern() {
        pattern = Array(repeating: Array(repeating: false, count: gridSize), count: gridSize)
        userPattern = Array(repeating: Array(repeating: false, count: gridSize), count: gridSize)

        let cellsToLight = min(level + 2, gridSize * gridSize - 1)

        var positions: [(Int, Int)] = []
        for row in 0..<gridSize {
            for col in 0..<gridSize {
                positions.append((row, col))
            }
        }
        positions.shuffle()

        for i in 0..<cellsToLight {
            let pos = positions[i]
            pattern[pos.0][pos.1] = true
        }
    }

    func showPattern() {
        gameState = .showing
        showingPattern = true

        let displayTime = max(2.0, 3.0 - Double(level) * 0.1)

        DispatchQueue.main.asyncAfter(deadline: .now() + displayTime) {
            self.showingPattern = false
            self.gameState = .playing
        }
    }

    func toggleCell(row: Int, col: Int) {
        guard gameState == .playing else { return }
        userPattern[row][col].toggle()
    }

    func checkAnswer() {
        guard gameState == .playing else { return }

        if userPattern == pattern {
            // Correct!
            score += level * 10
            level += 1
            gameState = .correct

            if score > highScore {
                highScore = score
                UserDefaults.standard.set(highScore, forKey: "PatternMatchHighScore")
            }

            DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
                self.generatePattern()
                self.showPattern()
            }
        } else {
            // Wrong
            lives -= 1
            gameState = .wrong

            if lives <= 0 {
                DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
                    self.gameState = .gameOver
                    // Show interstitial ad
                    AdManager.shared.showInterstitialAd()
                }
            } else {
                DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
                    self.userPattern = Array(repeating: Array(repeating: false, count: self.gridSize), count: self.gridSize)
                    self.showPattern()
                }
            }
        }
    }
}

struct PatternMatchGame: View {
    @StateObject private var viewModel = PatternMatchViewModel()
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

                    Text("Pattern Match")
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
                    StatBox(title: "Score", value: "\(viewModel.score)", color: .purple)
                    StatBox(title: "Level", value: "\(viewModel.level)", color: .blue)
                    StatBox(title: "Lives", value: String(repeating: "❤️", count: viewModel.lives), color: .red)
                }

                // Status Text
                Text(statusText)
                    .font(.headline)
                    .foregroundColor(statusColor)
                    .padding()
                    .animation(.easeInOut, value: viewModel.gameState)

                // Game Grid
                VStack(spacing: 8) {
                    ForEach(0..<viewModel.gridSize, id: \.self) { row in
                        HStack(spacing: 8) {
                            ForEach(0..<viewModel.gridSize, id: \.self) { col in
                                PatternCell(
                                    isLit: viewModel.showingPattern ? viewModel.pattern[row][col] : viewModel.userPattern[row][col],
                                    isShowingPattern: viewModel.showingPattern,
                                    isCorrect: viewModel.gameState == .correct,
                                    isWrong: viewModel.gameState == .wrong
                                )
                                .onTapGesture {
                                    if viewModel.gameState == .playing {
                                        withAnimation(.easeInOut(duration: 0.1)) {
                                            viewModel.toggleCell(row: row, col: col)
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
                .padding(15)
                .background(
                    RoundedRectangle(cornerRadius: 15)
                        .fill(Color(.systemBackground))
                        .shadow(radius: 3)
                )

                // Buttons
                if viewModel.gameState == .ready {
                    Button(action: { viewModel.startGame() }) {
                        Text("Start Game")
                            .font(.headline)
                            .foregroundColor(.white)
                            .padding()
                            .frame(width: 200)
                            .background(Color.purple)
                            .cornerRadius(15)
                    }
                } else if viewModel.gameState == .playing {
                    Button(action: { viewModel.checkAnswer() }) {
                        Text("Check Answer")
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

                    Text("Level Reached: \(viewModel.level)")
                        .font(.title3)
                        .foregroundColor(.white.opacity(0.8))

                    if viewModel.score >= viewModel.highScore && viewModel.score > 0 {
                        Text("New High Score!")
                            .font(.headline)
                            .foregroundColor(.yellow)
                    }

                    // Rewarded Ad - Extra Life
                    if viewModel.canGetExtraLife {
                        Button(action: {
                            if adManager.rewardedAdLoaded {
                                AdManager.shared.showRewardedAd { success in
                                    if success {
                                        viewModel.addExtraLife()
                                    }
                                }
                            } else {
                                showAdNotReadyAlert = true
                            }
                        }) {
                            HStack {
                                Image(systemName: adManager.rewardedAdLoaded ? "heart.fill" : "hourglass")
                                Text(adManager.rewardedAdLoaded ? "Watch Ad for Extra Life" : "Ad Loading...")
                            }
                            .font(.headline)
                            .foregroundColor(.white)
                            .padding()
                            .frame(width: 260)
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
                            .background(Color.purple)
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
        case .ready:
            return "Press Start to begin"
        case .showing:
            return "Memorize the pattern!"
        case .playing:
            return "Recreate the pattern"
        case .correct:
            return "Correct! 🎉"
        case .wrong:
            return "Wrong! Try again"
        case .gameOver:
            return "Game Over"
        }
    }

    var statusColor: Color {
        switch viewModel.gameState {
        case .correct: return .green
        case .wrong, .gameOver: return .red
        default: return .secondary
        }
    }
}

struct StatBox: View {
    let title: String
    let value: String
    let color: Color

    var body: some View {
        VStack {
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
            Text(value)
                .font(.headline)
                .foregroundColor(color)
        }
        .frame(minWidth: 80)
        .padding(.vertical, 8)
        .padding(.horizontal, 12)
        .background(
            RoundedRectangle(cornerRadius: 10)
                .fill(Color(.systemBackground))
                .shadow(radius: 1)
        )
    }
}

struct PatternCell: View {
    let isLit: Bool
    let isShowingPattern: Bool
    let isCorrect: Bool
    let isWrong: Bool

    var cellColor: Color {
        if isCorrect && isLit {
            return .green
        } else if isWrong && isLit {
            return .red
        } else if isLit {
            return isShowingPattern ? .purple : .blue
        } else {
            return Color(.systemGray5)
        }
    }

    var body: some View {
        RoundedRectangle(cornerRadius: 8)
            .fill(cellColor)
            .frame(width: 70, height: 70)
            .shadow(color: isLit ? cellColor.opacity(0.5) : .clear, radius: 5)
    }
}

#Preview {
    PatternMatchGame()
}
