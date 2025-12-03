import SwiftUI
import GoogleMobileAds

class WhackAMoleViewModel: ObservableObject {
    @Published var moles: [Bool] = Array(repeating: false, count: 9)
    @Published var score = 0
    @Published var highScore = 0
    @Published var timeRemaining = 30.0
    @Published var gameState: GameState = .ready
    @Published var misses = 0
    @Published var hits = 0
    @Published var lastHitIndex: Int?

    private var gameTimer: Timer?
    private var moleTimer: Timer?
    private var moleInterval: TimeInterval = 1.0

    enum GameState {
        case ready
        case playing
        case gameOver
    }

    init() {
        highScore = UserDefaults.standard.integer(forKey: "WhackAMoleHighScore")
    }

    func startGame() {
        score = 0
        misses = 0
        hits = 0
        timeRemaining = 30.0
        moleInterval = 1.0
        moles = Array(repeating: false, count: 9)
        gameState = .playing
        startTimers()
    }

    private func startTimers() {
        // Game timer
        gameTimer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            guard let self = self else { return }

            if self.timeRemaining > 0 {
                self.timeRemaining -= 0.1

                // Speed up as time goes on
                let elapsed = 30.0 - self.timeRemaining
                self.moleInterval = max(0.4, 1.0 - (elapsed * 0.02))
            } else {
                self.endGame()
            }
        }

        // Mole spawning
        spawnMole()
    }

    private func spawnMole() {
        guard gameState == .playing else { return }

        // Hide all moles first
        for i in 0..<moles.count {
            moles[i] = false
        }

        // Show 1-2 random moles
        let moleCount = Int.random(in: 1...2)
        var availableIndices = Array(0..<9)

        for _ in 0..<moleCount {
            if let index = availableIndices.randomElement() {
                moles[index] = true
                availableIndices.removeAll { $0 == index }
            }
        }

        // Schedule next spawn
        moleTimer = Timer.scheduledTimer(withTimeInterval: moleInterval, repeats: false) { [weak self] _ in
            // Count misses for moles not hit
            if let self = self {
                for i in 0..<self.moles.count {
                    if self.moles[i] {
                        self.misses += 1
                    }
                }
            }
            self?.spawnMole()
        }
    }

    func whackMole(at index: Int) {
        guard gameState == .playing else { return }

        if moles[index] {
            // Hit!
            moles[index] = false
            hits += 1
            score += 10
            lastHitIndex = index

            // Clear hit animation
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                self.lastHitIndex = nil
            }

            if score > highScore {
                highScore = score
                UserDefaults.standard.set(highScore, forKey: "WhackAMoleHighScore")
            }
        }
    }

    func endGame() {
        gameTimer?.invalidate()
        moleTimer?.invalidate()
        gameTimer = nil
        moleTimer = nil
        moles = Array(repeating: false, count: 9)
        gameState = .gameOver
        AdManager.shared.showInterstitialAd()
    }

    var accuracy: Int {
        let total = hits + misses
        guard total > 0 else { return 0 }
        return Int((Double(hits) / Double(total)) * 100)
    }
}

struct WhackAMoleGame: View {
    @StateObject private var viewModel = WhackAMoleViewModel()
    @Environment(\.dismiss) private var dismiss

    let columns = [
        GridItem(.flexible()),
        GridItem(.flexible()),
        GridItem(.flexible())
    ]

    var body: some View {
        ZStack {
            // Grass background
            LinearGradient(
                colors: [Color.green.opacity(0.7), Color.green.opacity(0.5)],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            VStack(spacing: 20) {
                // Header
                HStack {
                    Button(action: {
                        viewModel.endGame()
                        dismiss()
                    }) {
                        Image(systemName: "chevron.left")
                            .font(.title2)
                            .foregroundColor(.white)
                    }

                    Spacer()

                    Text("Whack-a-Mole")
                        .font(.title2.bold())
                        .foregroundColor(.white)

                    Spacer()

                    Button(action: { viewModel.startGame() }) {
                        Image(systemName: "arrow.clockwise")
                            .font(.title2)
                            .foregroundColor(.white)
                    }
                }
                .padding(.horizontal)

                // Stats
                HStack(spacing: 20) {
                    VStack {
                        Text("Score")
                            .font(.caption)
                            .foregroundColor(.white.opacity(0.8))
                        Text("\(viewModel.score)")
                            .font(.title2.bold())
                            .foregroundColor(.white)
                    }

                    VStack {
                        Text("Best")
                            .font(.caption)
                            .foregroundColor(.white.opacity(0.8))
                        Text("\(viewModel.highScore)")
                            .font(.title2.bold())
                            .foregroundColor(.yellow)
                    }

                    VStack {
                        Text("Hits")
                            .font(.caption)
                            .foregroundColor(.white.opacity(0.8))
                        Text("\(viewModel.hits)")
                            .font(.title2.bold())
                            .foregroundColor(.white)
                    }
                }
                .padding()
                .background(
                    RoundedRectangle(cornerRadius: 15)
                        .fill(Color.brown.opacity(0.7))
                )

                // Timer
                if viewModel.gameState == .playing {
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 5)
                            .fill(Color.white.opacity(0.3))
                            .frame(height: 10)

                        RoundedRectangle(cornerRadius: 5)
                            .fill(timerColor)
                            .frame(width: CGFloat(viewModel.timeRemaining / 30.0) * (UIScreen.main.bounds.width - 60), height: 10)
                    }
                    .padding(.horizontal, 30)
                }

                Spacer()

                if viewModel.gameState == .ready {
                    // Start Screen
                    VStack(spacing: 20) {
                        Text("🐹")
                            .font(.system(size: 80))

                        Text("Tap the moles as they appear!")
                            .font(.subheadline)
                            .foregroundColor(.white)
                            .multilineTextAlignment(.center)

                        Button(action: { viewModel.startGame() }) {
                            Text("Start Game")
                                .font(.headline)
                                .foregroundColor(.brown)
                                .padding()
                                .frame(width: 200)
                                .background(Color.white)
                                .cornerRadius(15)
                        }
                    }
                } else if viewModel.gameState == .playing {
                    // Game Grid
                    LazyVGrid(columns: columns, spacing: 15) {
                        ForEach(0..<9, id: \.self) { index in
                            MoleHole(
                                hasMole: viewModel.moles[index],
                                wasHit: viewModel.lastHitIndex == index
                            )
                            .onTapGesture {
                                viewModel.whackMole(at: index)
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                }

                Spacer()
            }

            // Game Over overlay
            if viewModel.gameState == .gameOver {
                Color.black.opacity(0.5)
                    .ignoresSafeArea()

                VStack(spacing: 20) {
                    Text("🐹")
                        .font(.system(size: 60))

                    Text("Game Over!")
                        .font(.largeTitle.bold())
                        .foregroundColor(.white)

                    VStack(spacing: 10) {
                        Text("Score: \(viewModel.score)")
                            .font(.title2)
                            .foregroundColor(.white)

                        Text("Hits: \(viewModel.hits) | Misses: \(viewModel.misses)")
                            .font(.headline)
                            .foregroundColor(.white.opacity(0.8))

                        Text("Accuracy: \(viewModel.accuracy)%")
                            .font(.headline)
                            .foregroundColor(.white.opacity(0.8))
                    }

                    if viewModel.score >= viewModel.highScore && viewModel.score > 0 {
                        Text("New High Score!")
                            .font(.headline)
                            .foregroundColor(.yellow)
                    }

                    Button(action: { viewModel.startGame() }) {
                        Text("Play Again")
                            .font(.headline)
                            .foregroundColor(.white)
                            .padding()
                            .frame(width: 200)
                            .background(Color.brown)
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
        .onDisappear {
            viewModel.endGame()
        }
    }

    var timerColor: Color {
        if viewModel.timeRemaining > 15 {
            return .white
        } else if viewModel.timeRemaining > 5 {
            return .yellow
        } else {
            return .red
        }
    }
}

struct MoleHole: View {
    let hasMole: Bool
    let wasHit: Bool

    var body: some View {
        ZStack {
            // Hole
            Ellipse()
                .fill(Color.brown.opacity(0.8))
                .frame(width: 100, height: 40)
                .offset(y: 35)

            // Mole
            if hasMole {
                VStack(spacing: 0) {
                    Text(wasHit ? "💫" : "🐹")
                        .font(.system(size: 50))
                        .scaleEffect(wasHit ? 1.3 : 1.0)
                }
                .animation(.spring(response: 0.3), value: hasMole)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .frame(width: 100, height: 100)
    }
}

#Preview {
    WhackAMoleGame()
}
