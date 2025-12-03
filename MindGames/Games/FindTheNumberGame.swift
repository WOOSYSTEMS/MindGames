import SwiftUI
import GoogleMobileAds

class FindTheNumberViewModel: ObservableObject {
    @Published var targetNumber = 0
    @Published var gridNumbers: [Int] = []
    @Published var gridSize = 4
    @Published var score = 0
    @Published var highScore = 0
    @Published var timeRemaining = 60.0
    @Published var gameState: GameState = .ready
    @Published var roundsCompleted = 0
    @Published var lastTapCorrect: Bool?
    @Published var foundIndex: Int?

    private var timer: Timer?

    enum GameState {
        case ready
        case playing
        case gameOver
    }

    init() {
        highScore = UserDefaults.standard.integer(forKey: "FindTheNumberHighScore")
    }

    func startGame() {
        score = 0
        roundsCompleted = 0
        timeRemaining = 60.0
        gridSize = 4
        gameState = .playing
        generateGrid()
        startTimer()
    }

    func generateGrid() {
        let totalCells = gridSize * gridSize
        var numbers = Set<Int>()

        // Generate unique random numbers
        while numbers.count < totalCells {
            numbers.insert(Int.random(in: 1...99))
        }

        gridNumbers = Array(numbers).shuffled()
        targetNumber = gridNumbers.randomElement() ?? 1
        foundIndex = nil
    }

    func tapNumber(at index: Int) {
        guard gameState == .playing else { return }

        if gridNumbers[index] == targetNumber {
            // Correct!
            foundIndex = index
            lastTapCorrect = true
            roundsCompleted += 1

            // Score based on speed and grid size
            let sizeBonus = (gridSize - 3) * 5
            score += 10 + sizeBonus

            if score > highScore {
                highScore = score
                UserDefaults.standard.set(highScore, forKey: "FindTheNumberHighScore")
            }

            // Increase difficulty every 5 rounds
            if roundsCompleted % 5 == 0 && gridSize < 7 {
                gridSize += 1
            }

            // Short delay then next round
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                self.lastTapCorrect = nil
                self.generateGrid()
            }
        } else {
            // Wrong!
            lastTapCorrect = false
            timeRemaining = max(0, timeRemaining - 2) // Penalty

            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                self.lastTapCorrect = nil
            }
        }
    }

    private func startTimer() {
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            guard let self = self else { return }

            if self.timeRemaining > 0 {
                self.timeRemaining -= 0.1
            } else {
                self.endGame()
            }
        }
    }

    func endGame() {
        timer?.invalidate()
        timer = nil
        gameState = .gameOver
        AdManager.shared.showInterstitialAd()
    }
}

struct FindTheNumberGame: View {
    @StateObject private var viewModel = FindTheNumberViewModel()
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack {
            backgroundColor
                .ignoresSafeArea()
                .animation(.easeInOut(duration: 0.15), value: viewModel.lastTapCorrect)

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

                    Text("Find the Number")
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
                        Text("Found")
                            .font(.caption)
                            .foregroundColor(.white.opacity(0.8))
                        Text("\(viewModel.roundsCompleted)")
                            .font(.title2.bold())
                            .foregroundColor(.white)
                    }
                }
                .padding()
                .background(
                    RoundedRectangle(cornerRadius: 15)
                        .fill(Color.white.opacity(0.2))
                )

                // Timer
                if viewModel.gameState == .playing {
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 5)
                            .fill(Color.white.opacity(0.3))
                            .frame(height: 8)

                        RoundedRectangle(cornerRadius: 5)
                            .fill(timerColor)
                            .frame(width: CGFloat(viewModel.timeRemaining / 60.0) * (UIScreen.main.bounds.width - 60), height: 8)
                    }
                    .padding(.horizontal, 30)
                }

                if viewModel.gameState == .ready {
                    Spacer()
                    // Start Screen
                    VStack(spacing: 20) {
                        Image(systemName: "magnifyingglass.circle.fill")
                            .font(.system(size: 80))
                            .foregroundColor(.white)

                        Text("Find the target number in the grid as fast as you can!")
                            .font(.subheadline)
                            .foregroundColor(.white.opacity(0.8))
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 40)

                        Button(action: { viewModel.startGame() }) {
                            Text("Start Game")
                                .font(.headline)
                                .foregroundColor(.orange)
                                .padding()
                                .frame(width: 200)
                                .background(Color.white)
                                .cornerRadius(15)
                        }
                    }
                    Spacer()
                } else if viewModel.gameState == .playing {
                    // Target number
                    VStack(spacing: 5) {
                        Text("Find")
                            .font(.headline)
                            .foregroundColor(.white.opacity(0.8))
                        Text("\(viewModel.targetNumber)")
                            .font(.system(size: 56, weight: .bold))
                            .foregroundColor(.white)
                    }
                    .padding()
                    .background(
                        RoundedRectangle(cornerRadius: 15)
                            .fill(Color.white.opacity(0.2))
                    )

                    // Grid
                    let columns = Array(repeating: GridItem(.flexible(), spacing: 8), count: viewModel.gridSize)

                    LazyVGrid(columns: columns, spacing: 8) {
                        ForEach(0..<viewModel.gridNumbers.count, id: \.self) { index in
                            Button(action: {
                                viewModel.tapNumber(at: index)
                            }) {
                                Text("\(viewModel.gridNumbers[index])")
                                    .font(.system(size: cellFontSize, weight: .semibold))
                                    .foregroundColor(viewModel.foundIndex == index ? .white : .orange)
                                    .frame(maxWidth: .infinity)
                                    .frame(height: cellSize)
                                    .background(
                                        RoundedRectangle(cornerRadius: 10)
                                            .fill(viewModel.foundIndex == index ? Color.green : Color.white)
                                    )
                            }
                        }
                    }
                    .padding(.horizontal, 15)

                    Spacer()
                }
            }

            // Game Over overlay
            if viewModel.gameState == .gameOver {
                Color.black.opacity(0.5)
                    .ignoresSafeArea()

                VStack(spacing: 20) {
                    Text("🔍")
                        .font(.system(size: 60))

                    Text("Time's Up!")
                        .font(.largeTitle.bold())
                        .foregroundColor(.white)

                    VStack(spacing: 10) {
                        Text("Score: \(viewModel.score)")
                            .font(.title2)
                            .foregroundColor(.white)

                        Text("Numbers Found: \(viewModel.roundsCompleted)")
                            .font(.headline)
                            .foregroundColor(.white.opacity(0.8))

                        Text("Max Grid: \(viewModel.gridSize)x\(viewModel.gridSize)")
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
                            .background(Color.orange)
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

    var cellSize: CGFloat {
        let screenWidth = UIScreen.main.bounds.width - 30
        let spacing = CGFloat(viewModel.gridSize - 1) * 8
        return (screenWidth - spacing) / CGFloat(viewModel.gridSize)
    }

    var cellFontSize: CGFloat {
        switch viewModel.gridSize {
        case 4: return 24
        case 5: return 20
        case 6: return 16
        default: return 14
        }
    }

    var backgroundColor: Color {
        if let correct = viewModel.lastTapCorrect {
            return correct ? Color.green : Color.red
        }
        return .orange
    }

    var timerColor: Color {
        if viewModel.timeRemaining > 30 {
            return .white
        } else if viewModel.timeRemaining > 10 {
            return .yellow
        } else {
            return .red
        }
    }
}

#Preview {
    FindTheNumberGame()
}
